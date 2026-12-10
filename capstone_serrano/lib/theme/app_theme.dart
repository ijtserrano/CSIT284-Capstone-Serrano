import 'package:material_ui/material_ui.dart';

class AppColors {
  static const navy = Color(0xFF14146B);
  static const indigo = Color(0xFF4F5BD5);
  static const indigoDark = Color(0xFF2B2F9E);
  static const background = Color(0xFFF2F3FC);
  static const present = Color(0xFF2E9E6B);
  static const absent = Color(0xFFD64550);
}

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.indigo),
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.navy,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
      );
}