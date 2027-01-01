import 'package:flutter/material.dart';

class AppColors {
  // Light Theme Colors — مستوحاة من شعار تموينات غنيمة
  static const Color primary = Color(0xFFC2185B); // ماجنتا عميق (لون الهوية)
  static const Color primaryDark = Color(0xFF8E1043); // للتدرجات
  static const Color secondary = Color(0xFFD97706); // كهرماني للشارات
  static const Color background = Color(0xFFFDF6F8); // وردي فاتح جدًا هادئ
  static const Color surface = Color(0xFFFFFFFF); // أبيض نقي
  static const Color textPrimary = Color(0xFF1A1A1A); // نص أساسي
  static const Color textSecondary = Color(0xFF6B7280); // نص ثانوي
  static const Color divider = Color(0xFFE5E7EB); // فواصل
}

class AppTextStyles {
  static const String fontFamily = 'IBM Plex Sans Arabic';

  // Headings
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.textPrimary,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.textPrimary,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: AppColors.textPrimary,
  );

  // Body
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  // Buttons
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );
}

class AppTheme {
  /// ثيم بلون الفرع: كل عنصر يقرأ من الثيم (أزرار، شرائح، مؤشرات، شريط علوي)
  /// يتلوّن تلقائياً بلون المحل المختار. الألوان الثابتة القديمة تبقى كما هي.
  static ThemeData lightThemeFor(int branchId) {
    final primary = branchId == 2 ? const Color(0xFF0B6B3A) : AppColors.primary;
    final primaryDark = branchId == 2 ? const Color(0xFF064A28) : AppColors.primaryDark;
    final background = branchId == 2 ? const Color(0xFFF6F1DE) : AppColors.background;
    final base = lightTheme;
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(primary: primary, secondary: primaryDark),
      scaffoldBackgroundColor: background,
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        displayLarge: AppTextStyles.h1,
        displayMedium: AppTextStyles.h2,
        displaySmall: AppTextStyles.h3,
        bodyLarge: AppTextStyles.bodyLarge,
        bodyMedium: AppTextStyles.bodyMedium,
        labelLarge: AppTextStyles.button,
      ),
      fontFamily: AppTextStyles.fontFamily,
    );
  }
}