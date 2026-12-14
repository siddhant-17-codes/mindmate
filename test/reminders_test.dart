import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindmate/app/theme/mm_theme.dart';
import 'package:mindmate/app/theme/theme_mode.dart';
import 'package:mindmate/features/reminders/reminder_sheet.dart';
import 'package:mindmate/features/reminders/reminders.dart';

class _Store implements ReminderStore {
  ReminderSettings saved = const ReminderSettings();
  @override
  ReminderSettings read() => saved;
  @override
  void write(ReminderSettings s) => saved = s;
}

class _Theme implements ThemeModeStore {
  @override
  String? read() => null;
  @override
  void write(String v) {}
}

class _Scheduler implements ReminderScheduler {
  bool allow = true;
  final scheduled = <(int, String, bool)>[];
  int cancelled = 0;

  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<void> schedule(int minutes, String body, {bool skipToday = false}) async {
    scheduled.add((minutes, body, skipToday));
  }

  @override
  Future<void> cancel() async => cancelled++;
}

void main() {
  test('times read like a clock', () {
    expect(reminderTimeLabel(20 * 60), '8:00 pm');
    expect(reminderTimeLabel(0), '12:00 am');
    expect(reminderTimeLabel(12 * 60 + 5), '12:05 pm');
    expect(reminderTimeLabel(9 * 60 + 30), '9:30 am');
  });

  test('the words never mention mood, chats or anything private', () {
    for (var d = 1; d <= 7; d++) {
      final body = reminderBody(DateTime(2026, 12, 13 + d));
      expect(body, isNotEmpty);
      expect(body.toLowerCase(), isNot(contains('irene')));
      expect(body.toLowerCase(), isNot(contains('low')));
      expect(body.toLowerCase(), isNot(contains('anxi')));
    }
  });

  group('settings', () {
    late _Store store;
    late _Scheduler scheduler;
    late ProviderContainer container;

    setUp(() {
      store = _Store();
      scheduler = _Scheduler();
      container = ProviderContainer(
        overrides: [
          reminderStoreProvider.overrideWithValue(store),
          reminderSchedulerProvider.overrideWithValue(scheduler),
        ],
      );
      addTearDown(container.dispose);
    });

    test('off until the person turns it on', () {
      expect(container.read(reminderProvider).enabled, isFalse);
      container.read(reminderSyncProvider(false));
      expect(scheduler.scheduled, isEmpty);
    });

    test('turning on asks permission first and schedules the next one', () async {
      expect(await container.read(reminderProvider.notifier).setEnabled(true), isTrue);
      expect(store.saved.enabled, isTrue);
      container.read(reminderSyncProvider(false));
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.scheduled.single.$1, 20 * 60);
      expect(scheduler.scheduled.single.$3, isFalse);
    });

    test('a refusal leaves it off', () async {
      scheduler.allow = false;
      expect(await container.read(reminderProvider.notifier).setEnabled(true), isFalse);
      expect(store.saved.enabled, isFalse);
      expect(container.read(reminderProvider).enabled, isFalse);
    });

    test('having checked in today moves the first reminder to tomorrow', () async {
      await container.read(reminderProvider.notifier).setEnabled(true);
      container.read(reminderSyncProvider(true));
      await Future<void>.delayed(Duration.zero);
      expect(scheduler.scheduled.last.$3, isTrue);
    });

    test('turning off cancels, and a new time is kept', () async {
      await container.read(reminderProvider.notifier).setEnabled(true);
      container.read(reminderProvider.notifier).setTime(7 * 60 + 30);
      expect(store.saved.minutes, 450);
      await container.read(reminderProvider.notifier).setEnabled(false);
      expect(scheduler.cancelled, 1);
      expect(store.saved.enabled, isFalse);
    });
  });

  testWidgets('the sheet shows the time and switches on', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = _Store();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderStoreProvider.overrideWithValue(store),
          reminderSchedulerProvider.overrideWithValue(_Scheduler()),
          themeModeStoreProvider.overrideWithValue(_Theme()),
        ],
        child: MaterialApp(
          theme: MmTheme.night(),
          home: const Scaffold(body: ReminderSheet()),
        ),
      ),
    );
    expect(find.text('Daily reminder'), findsOneWidget);
    expect(find.text('8:00 pm'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reminder-switch')));
    await tester.pumpAndSettle();
    expect(store.saved.enabled, isTrue);
  });
}
