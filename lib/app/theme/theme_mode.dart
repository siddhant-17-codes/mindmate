import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_storage/get_storage.dart';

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

/// Night is the default; the person can pick Day or follow the phone.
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
