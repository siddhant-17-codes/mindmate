import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/theme/mm_theme.dart';
import '../app/theme/theme_mode.dart';

final _night = MmTheme.night();
final _day = MmTheme.day();

/// Applies the person's Night or Day theme to a redesigned screen.
///
/// Screens that are not redesigned yet keep the old theme from the app root.
class MmThemed extends ConsumerWidget {
  const MmThemed({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final dark = switch (mode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Theme(data: dark ? _night : _day, child: child),
    );
  }
}

/// A small button that switches between Night and Day.
class ThemeSwitch extends ConsumerWidget {
  const ThemeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: dark ? 'Switch to Day' : 'Switch to Night',
      icon: Icon(dark ? Icons.wb_sunny_outlined : Icons.nightlight_outlined),
      onPressed: () => ref
          .read(themeModeProvider.notifier)
          .set(dark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}
