import 'package:flutter/material.dart';
import '../core/config/app_config.dart';

class AppTheme {
  // Primary Colors
  static const Color primaryGreen = Color(AppConfig.primaryGreen);
  static const Color black = Color(AppConfig.black);
  static const Color white = Color(AppConfig.white);
  static const Color accentYellow = Color(AppConfig.accentYellow);

  // Spacing System
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;

  // Typography
  static const String fontFamily = 'Roboto';

  // --------------------------
  // ⭐ LIGHT THEME
  // --------------------------
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.light(
      primary: primaryGreen,
      secondary: accentYellow,
      surface: white,
      background: Colors.grey.shade50,
      error: Colors.red,
      onPrimary: white,
      onSecondary: black,
      onSurface: black,
      onBackground: black,
      onError: white,
    ),
    scaffoldBackgroundColor: Colors.grey.shade50,

    appBarTheme: const AppBarTheme(
      backgroundColor: primaryGreen,
      foregroundColor: white,
      centerTitle: true,
      elevation: 0,
    ),

    // FIXED: CardThemeData
    cardTheme: CardThemeData(
      elevation: 2,
      color: white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryGreen,
        foregroundColor: white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      fillColor: white,
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),

    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, fontFamily: fontFamily),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, fontFamily: fontFamily),
      displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: fontFamily),

      headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, fontFamily: fontFamily),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, fontFamily: fontFamily),
      headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFamily: fontFamily),

      titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, fontFamily: fontFamily),
      titleMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, fontFamily: fontFamily),
      titleSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, fontFamily: fontFamily),

      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.normal, fontFamily: fontFamily),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.normal, fontFamily: fontFamily),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, fontFamily: fontFamily),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primaryGreen,
      foregroundColor: white,
    ),
  );

  // --------------------------
  // 🌙 DARK THEME
  // --------------------------
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.dark(
      primary: primaryGreen,
      secondary: accentYellow,
      surface: Colors.grey.shade900,
      background: Colors.black,
      error: Colors.red,
      onPrimary: white,
      onSecondary: black,
      onSurface: white,
      onBackground: white,
      onError: black,
    ),
    scaffoldBackgroundColor: Colors.black,

    appBarTheme: const AppBarTheme(
      backgroundColor: primaryGreen,
      foregroundColor: white,
      centerTitle: true,
      elevation: 0,
    ),

    cardTheme: CardThemeData(
      elevation: 2,
      color: Colors.grey.shade900,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryGreen,
        foregroundColor: white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      fillColor: Colors.grey.shade900,
      filled: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    ),

    textTheme: const TextTheme(
      displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, fontFamily: fontFamily, color: white),
      displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, fontFamily: fontFamily, color: white),
      displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: fontFamily, color: white),

      headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, fontFamily: fontFamily, color: white),
      headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, fontFamily: fontFamily, color: white),
      headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFamily: fontFamily, color: white),

      titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, fontFamily: fontFamily, color: white),
      titleMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, fontFamily: fontFamily, color: white),
      titleSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, fontFamily: fontFamily, color: white),

      bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.normal, fontFamily: fontFamily, color: white),
      bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.normal, fontFamily: fontFamily, color: white),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, fontFamily: fontFamily, color: white),
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primaryGreen,
      foregroundColor: white,
    ),
  );
}
