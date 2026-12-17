import 'package:flutter/material.dart';
abstract final class AppColors {
  static const background = Color(0xFF101512);
  static const surface = Color(0xFF1B241F);
  static const emerald = Color(0xFF19D783);
  static const moss = Color(0xFF314638);
  static const amber = Color(0xFFFFB547);
  static const danger = Color(0xFFFF6464);
  static const muted = Color(0xFF9BAAA0);
}
abstract final class AppTheme {
  static ThemeData get dark => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(primary: AppColors.emerald, secondary: AppColors.amber, surface: AppColors.surface, error: AppColors.danger),
    appBarTheme: const AppBarTheme(backgroundColor: AppColors.background, foregroundColor: Colors.white, elevation: 0),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: AppColors.surface, indicatorColor: AppColors.moss),
    useMaterial3: true,
  );
}
