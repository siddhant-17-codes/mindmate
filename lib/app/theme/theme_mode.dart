import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_storage/get_storage.dart';
import 'package:mindmate_core/mindmate_core.dart';

import '../clock.dart';

/// Where the chosen theme is kept on the phone.
abstract interface class ThemeModeStore {
  String? read();
  void write(String value);
}

class DeviceThemeModeStore implements ThemeModeStore {
  static const key = 'mm_theme_mode';
  final _box = GetStorage();

  @override
  String? read() => _box.read<String>(key);

  @override
  void write(String value) => _box.write(key, value);
}

final themeModeStoreProvider = Provider<ThemeModeStore>(
  (ref) => DeviceThemeModeStore(),
);

/// Night is the default; the person can pick Day, or Auto, which follows the
/// clock (stored as "system" for people who chose it before).
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => switch (ref.read(themeModeStoreProvider).read()) {
    'day' => ThemeMode.light,
    'system' => ThemeMode.system,
    _ => ThemeMode.dark,
  };

  void set(ThemeMode mode) {
    state = mode;
    ref.read(themeModeStoreProvider).write(switch (mode) {
      ThemeMode.light => 'day',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'night',
    });
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Whether the screens should be dark right now. Auto follows the clock:
/// Day from 6 am to 6 pm, Night the rest of the time.
final darkNowProvider = Provider<bool>((ref) {
  switch (ref.watch(themeModeProvider)) {
    case ThemeMode.dark:
      return true;
    case ThemeMode.light:
      return false;
    case ThemeMode.system:
      final now = ref.watch(clockProvider).valueOrNull ?? DateTime.now();
      return !isDaytime(now);
  }
});
