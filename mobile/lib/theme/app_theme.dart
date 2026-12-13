import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF101426);
  static const surface = Color(0xFF19203B);
  static const surfaceLight = Color(0xFF242C4F);
  static const mint = Color(0xFF83E8D5);
  static const lavender = Color(0xFFA58AFF);
  static const coral = Color(0xFFFF758F);
  static const white = Color(0xFFFFFFFF);
  static const muted = Color(0xFFAAB1CC);
}

class AppTheme {
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.mint,
      brightness: Brightness.dark,
      surface: AppColors.surface,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.white,
      elevation: 0,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: AppColors.white,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        color: AppColors.muted,
      ),
    ),
  );
}
