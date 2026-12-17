import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF101512);
  static const surface = Color(0xFF1B241F);
  static const surfaceAlt = Color(0xFF25312A);
  static const emerald = Color(0xFF19D783);
  static const moss = Color(0xFF314638);
  static const amber = Color(0xFFFFB547);
  static const danger = Color(0xFFFF6464);
  static const muted = Color(0xFF9BAAA0);
  static const text = Color(0xFFF2F7F3);
}

abstract final class AppTheme {
  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.emerald,
          secondary: AppColors.amber,
          surface: AppColors.surface,
          error: AppColors.danger,
        ),
        cardTheme: CardTheme(
          color: AppColors.surface,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: EdgeInsets.zero,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.text,
          elevation: 0,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.moss,
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surfaceAlt,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
        useMaterial3: true,
      );
}
