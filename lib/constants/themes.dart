import 'package:mindmate/services/custom_colors.dart';
import 'package:flutter/material.dart';

class AppThemes {
  AppThemes._();

  // Light theme
  static final ThemeData lightTheme = ThemeData(
    colorScheme: ColorScheme.fromSwatch().copyWith(
      primary: CustomColors.appGreen, // Update with Mindmate's color
    ),
    brightness: Brightness.light,
    fontFamily: 'JekoThin', // Use your custom font if available
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: CustomColors.appGreen,
    ),
    // Add more theme customizations as required
  );

  // Dark theme (if needed for Mindmate)
  static final ThemeData darkTheme = ThemeData(
    colorScheme: ColorScheme.fromSwatch().copyWith(
      primary: CustomColors.appDark, // Update with Mindmate's dark color
    ),
    brightness: Brightness.dark,
    fontFamily: 'JekoRegular', // Use a darker theme font
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: CustomColors.appDark,
    ),
  );
}
