import 'package:flutter/material.dart';

import 'mm_colors.dart';

/// Builds the app's Night and Day themes.
abstract final class MmTheme {
  static const sans = 'PlusJakartaSans';
  static const serif = 'Fraunces';

  static ThemeData night() => _build(MmColors.night, Brightness.dark);

  static ThemeData day() => _build(MmColors.day, Brightness.light);

  static ThemeData _build(MmColors c, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
    ).copyWith(
      primary: c.button,
      onPrimary: c.onButton,
      secondary: c.accent,
      surface: c.surface,
      onSurface: c.text,
      outline: c.line,
      error: const Color(0xFFE5484D),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: sans,
      scaffoldBackgroundColor: c.ground,
      extensions: [c],
    );

    TextStyle serifStyle(double size) => TextStyle(
      fontFamily: serif,
      fontSize: size,
      height: 1.15,
      color: c.text,
    );

    final text = base.textTheme
        .apply(bodyColor: c.text, displayColor: c.text)
        .copyWith(
          displaySmall: serifStyle(34),
          headlineMedium: serifStyle(28),
          headlineSmall: serifStyle(24),
          titleLarge: TextStyle(
            fontFamily: sans,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: c.text,
          ),
          bodyMedium: TextStyle(
            fontFamily: sans,
            fontSize: 15,
            height: 1.45,
            color: c.text,
          ),
          bodySmall: TextStyle(
            fontFamily: sans,
            fontSize: 13,
            height: 1.4,
            color: c.muted,
          ),
          labelLarge: const TextStyle(
            fontFamily: sans,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        );

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: c.faint,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface2,
        hintStyle: TextStyle(color: c.faint),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: c.line),
        ),
        titleTextStyle: serifStyle(24),
        contentTextStyle: TextStyle(
          fontFamily: sans,
          fontSize: 15,
          height: 1.45,
          color: c.muted,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        circularTrackColor: c.line,
      ),
      checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: c.muted, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : null,
        ),
        checkColor: WidgetStatePropertyAll(c.ground),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: const TextStyle(
            fontFamily: sans,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surface2,
        contentTextStyle: TextStyle(color: c.text),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
