import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF101318);
  static const Color surface = Color(0xFF202630);
  static const Color primary = Color(0xFFFF914D);
  static const Color text = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color cover = Color(0xFF303640);
  static const Color surfaceHigh = Color(0xFF2A313C); // Fields, chips, placeholders.
  static const Color outline = Color(0xFF343B47); // Dividers, borders.
  static const Color error = Color(0xFFFF5A5F); // Form errors, delete actions.
}

class AppTheme {
  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,

    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: Colors.black,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.outline,
      outlineVariant: AppColors.outline,
      error: AppColors.error,
    ),

    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: Color(0xFF523626),
      elevation: 0,
      height: 72,
    ),

    // Filled, borderless text fields (search box, comment box).
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceHigh,
      hintStyle: const TextStyle(color: AppColors.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),

    dividerTheme: const DividerThemeData(color: AppColors.outline),

    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
  );
}