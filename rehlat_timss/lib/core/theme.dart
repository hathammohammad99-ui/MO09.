import 'package:flutter/material.dart';

/// ألوان التطبيق: فضاء مرح بألوان صافية للأطفال.
class AppColors {
  static const Color primary = Color(0xFF6C4DF6);
  static const Color primaryDark = Color(0xFF4B33C4);
  static const Color teal = Color(0xFF00BFA6);
  static const Color tealDark = Color(0xFF008F7C);
  static const Color yellow = Color(0xFFFFC53D);
  static const Color yellowDark = Color(0xFFD99A00);
  static const Color pink = Color(0xFFFF6B9A);
  static const Color orange = Color(0xFFFF8A3D);
  static const Color green = Color(0xFF2FBF71);
  static const Color greenDark = Color(0xFF1F9955);
  static const Color red = Color(0xFFF0544F);
  static const Color redDark = Color(0xFFC13732);
  static const Color ink = Color(0xFF1E1B3A);
  static const Color muted = Color(0xFF6B6890);
  static const Color line = Color(0xFFE3E0F5);
  static const Color bg = Color(0xFFF5F3FF);
  static const Color card = Colors.white;
  static const Color night = Color(0xFF14123A);
}

FontVariation _w(int w) => FontVariation('wght', w.toDouble());

TextStyle tx(double size, {int weight = 500, Color color = AppColors.ink, double height = 1.5}) => TextStyle(
      fontFamily: 'Cairo',
      fontSize: size,
      color: color,
      height: height,
      fontWeight: FontWeight.values[((weight ~/ 100) - 1).clamp(0, 8)],
      fontVariations: [_w(weight)],
    );

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    secondary: AppColors.teal,
    surface: AppColors.card,
    error: AppColors.red,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Cairo',
    scaffoldBackgroundColor: AppColors.bg,
    textTheme: TextTheme(
      displayLarge: tx(40, weight: 800),
      headlineMedium: tx(28, weight: 800),
      titleLarge: tx(22, weight: 700),
      titleMedium: tx(18, weight: 700),
      bodyLarge: tx(18),
      bodyMedium: tx(16),
      bodySmall: tx(14, color: AppColors.muted),
      labelLarge: tx(18, weight: 700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: AppColors.ink,
      titleTextStyle: tx(20, weight: 800),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      labelStyle: tx(16, color: AppColors.muted),
      hintStyle: tx(16, color: AppColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.line, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.line, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.red, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.red, width: 2.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: tx(16, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: tx(22, weight: 800),
      contentTextStyle: tx(17),
    ),
  );
}
