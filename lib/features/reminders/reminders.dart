import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_storage/get_storage.dart';
import 'package:logger/logger.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

final Logger _logger = Logger();

/// The daily check-in reminder: off until the person turns it on, then one
/// quiet notification a day at the time they choose. Nothing leaves the
/// phone; there is no server and no account involved.
class ReminderSettings {
  const ReminderSettings({this.enabled = false, this.minutes = defaultMinutes});

  final bool enabled;

  /// Minutes after midnight.
  final int minutes;

  static const defaultMinutes = 20 * 60;

  TimeOfDay get time => TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  ReminderSettings copyWith({bool? enabled, int? minutes}) => ReminderSettings(
    enabled: enabled ?? this.enabled,
    minutes: minutes ?? this.minutes,
  );

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(enabled, minutes);
}

/// "8:00 pm".
String reminderTimeLabel(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  final hour = h % 12 == 0 ? 12 : h % 12;
  return '$hour:${m.toString().padLeft(2, '0')} ${h < 12 ? 'am' : 'pm'}';
}

/// What the notification says. Kept gentle and free of anything private: it
/// shows on the lock screen, so it never mentions mood, Irene's chats or a
/// diagnosis. The line changes with the weekday each time the app is opened.
String reminderBody(DateTime day) {
  const lines = [
    'A quiet minute for today\'s check-in?',
    'How was today? Two taps is enough.',
    'Your check-in is waiting, whenever you are ready.',
    'Take a breath. Then a check-in, if you like.',
    'No pressure. A small check-in helps your pattern.',
    'Before the day ends: how are you, really?',
    'A moment for you. Check in when it suits.',
  ];
  return lines[day.weekday - 1];
}

/// Where the choice is kept on the phone.
abstract interface class ReminderStore {
  ReminderSettings read();
  void write(ReminderSettings settings);
}

class DeviceReminderStore implements ReminderStore {
  final _box = GetStorage();

  @override
  ReminderSettings read() {
    try {
      return ReminderSettings(
        enabled: _box.read<bool>('mm_reminder_on') ?? false,
        minutes:
            _box.read<int>('mm_reminder_minutes') ??
            ReminderSettings.defaultMinutes,
      );
    } catch (_) {
      return const ReminderSettings();
    }
  }

  @override
  void write(ReminderSettings s) {
    try {
      _box.write('mm_reminder_on', s.enabled);
      _box.write('mm_reminder_minutes', s.minutes);
    } catch (e) {
      _logger.w('Saving the reminder choice failed', error: e);
    }
  }
}

/// What the phone does for reminders. A seam, so tests need no plugin.
abstract interface class ReminderScheduler {
  /// Asks for permission to show notifications. True when allowed.
  Future<bool> requestPermission();

  /// Shows [body] every day at [minutes] after midnight. With [skipToday] the
  /// first one is tomorrow's (the person already checked in today).
  Future<void> schedule(int minutes, String body, {bool skipToday = false});

  Future<void> cancel();
}

class DeviceReminderScheduler implements ReminderScheduler {
  static const _id = 7001;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  tz.Location _here() {
    final offset = DateTime.now().timeZoneOffset;
    // India (no daylight saving) is the common case; anywhere else gets a
    // fixed offset, corrected the next time the app opens.
    if (offset == const Duration(hours: 5, minutes: 30)) {
      return tz.getLocation('Asia/Kolkata');
    }
    return tz.Location(
      'device',
      [-8640000000000000],
      [0],
      [tz.TimeZone(offset.inMilliseconds, isDst: false, abbreviation: 'LOC')],
    );
  }

  @override
  Future<void> schedule(
    int minutes,
    String body, {
    bool skipToday = false,
  }) async {
    await _init();
    final here = _here();
    final now = tz.TZDateTime.now(here);
    var first = tz.TZDateTime(
      here,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );
    if (skipToday || !first.isAfter(now)) {
      first = first.add(const Duration(days: 1));
    }
    await _plugin.cancel(_id);
    await _plugin.zonedSchedule(
      _id,
      'MindMate',
      body,
      first,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_checkin',
          'Daily check-in',
          channelDescription: 'A gentle reminder to check in, once a day.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          // Private on the lock screen, like the words themselves.
          visibility: NotificationVisibility.private,
        ),
      ),
      // Inexact: no special alarm permission, and a few minutes either way
      // does not matter for a reminder.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(_id);
  }
}

final reminderStoreProvider = Provider<ReminderStore>(
  (ref) => DeviceReminderStore(),
);
final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => DeviceReminderScheduler(),
);

class ReminderNotifier extends Notifier<ReminderSettings> {
  @override
  ReminderSettings build() => ref.read(reminderStoreProvider).read();

  void _save(ReminderSettings s) {
    state = s;
    ref.read(reminderStoreProvider).write(s);
  }

  /// Turns the reminder on or off. Returns false when the person said no to
  /// notifications, so the switch can stay off and explain why.
  Future<bool> setEnabled(bool on) async {
    final scheduler = ref.read(reminderSchedulerProvider);
    if (!on) {
      _save(state.copyWith(enabled: false));
      try {
        await scheduler.cancel();
      } catch (e) {
        _logger.w('Cancelling the reminder failed', error: e);
      }
      return true;
    }
    try {
      if (!await scheduler.requestPermission()) return false;
    } catch (e) {
      _logger.w('Asking for notification permission failed', error: e);
      return false;
    }
    _save(state.copyWith(enabled: true));
    return true;
  }

  void setTime(int minutes) => _save(state.copyWith(minutes: minutes));
}

final reminderProvider = NotifierProvider<ReminderNotifier, ReminderSettings>(
  ReminderNotifier.new,
);

/// Keeps the phone's schedule in step with the settings and with whether the
/// person has already checked in today (then the next reminder is tomorrow's).
/// Watched once, by the main screen.
final reminderSyncProvider = Provider.family<void, bool>((ref, checkedInToday) {
  final settings = ref.watch(reminderProvider);
  final scheduler = ref.read(reminderSchedulerProvider);
  Future<void> run() async {
    try {
      if (!settings.enabled) return;
      await scheduler.schedule(
        settings.minutes,
        reminderBody(DateTime.now()),
        skipToday: checkedInToday,
      );
    } catch (e) {
      _logger.w('Scheduling the reminder failed', error: e);
    }
  }

  run();
});

/// Forgets the reminder. Called when someone signs out or deletes their
/// account, so the next person on this phone is not nudged.
Future<void> clearReminder() async {
  try {
    DeviceReminderStore().write(const ReminderSettings());
    await DeviceReminderScheduler().cancel();
  } catch (e) {
    _logger.w('Clearing the reminder failed', error: e);
  }
}
