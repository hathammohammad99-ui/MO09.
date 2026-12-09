import 'package:flutter/material.dart';

/// ألوان التطبيق: خلفية كحلية داكنة وألوان نيون ساطعة مع توهج.
/// `ink` غامق للنص فوق الأسطح النيون، و`text` فاتح للنص فوق الخلفية الداكنة.
class AppColors {
  static const Color primary = Color(0xFFA25CFF);
  static const Color primaryDark = Color(0xFF5B2BC9);
  static const Color teal = Color(0xFF00E5FF);
  static const Color tealDark = Color(0xFF0097B2);
  static const Color yellow = Color(0xFFFFE94D);
  static const Color yellowDark = Color(0xFFC9A800);
  static const Color pink = Color(0xFFFF3DCB);
  static const Color orange = Color(0xFFFF8A1F);
  static const Color green = Color(0xFF39FF88);
  static const Color greenDark = Color(0xFF18B85A);
  static const Color red = Color(0xFFFF4D6D);
  static const Color redDark = Color(0xFFC21F45);
  static const Color ink = Color(0xFF050816);
  static const Color text = Color(0xFFEAF0FF);
  static const Color muted = Color(0xFF93A0D6);
  static const Color line = Color(0xFF27325E);
  static const Color bg = Color(0xFF060A1E);
  static const Color card = Color(0xFF0F1633);
  static const Color cardAlt = Color(0xFF172050);
  static const Color night = Color(0xFF030615);
}

/// توهج نيون حول عنصر بلون معين.
List<BoxShadow> neonGlow(Color c, {double blur = 18, double alpha = 0.45}) => [
  BoxShadow(color: c.withValues(alpha: alpha), blurRadius: blur, spreadRadius: 0),
];

FontVariation _w(int w) => FontVariation('wght', w.toDouble());

TextStyle tx(
  double size, {
  int weight = 500,
  Color color = AppColors.text,
  double height = 1.5,
}) => TextStyle(
  fontFamily: 'Cairo',
  fontSize: size,
  color: color,
  height: height,
  fontWeight: FontWeight.values[((weight ~/ 100) - 1).clamp(0, 8)],
  fontVariations: [_w(weight)],
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    brightness: Brightness.dark,
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: AppColors.ink,
    secondary: AppColors.teal,
    onSecondary: AppColors.ink,
    surface: AppColors.card,
    onSurface: AppColors.text,
    error: AppColors.red,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.teal,
      selectionColor: Color(0x5500E5FF),
      selectionHandleColor: AppColors.teal,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.teal,
      linearTrackColor: AppColors.line,
    ),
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
      foregroundColor: AppColors.text,
      titleTextStyle: tx(20, weight: 800),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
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
        borderSide: const BorderSide(color: AppColors.teal, width: 2.5),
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
      backgroundColor: AppColors.cardAlt,
      contentTextStyle: tx(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.teal, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      titleTextStyle: tx(22, weight: 800),
      contentTextStyle: tx(17),
    ),
  );
}
