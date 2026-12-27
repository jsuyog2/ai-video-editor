import 'package:material_ui/material_ui.dart';

/// Strict 8-point grid spacing system.
class AppSpacing {
  AppSpacing._();

  static const double unit = 8.0;
  static const double x05 = 4.0; // Micro spacing for hairlines & tight chips
  static const double x1 = 8.0;
  static const double x2 = 16.0;
  static const double x3 = 24.0;
  static const double x4 = 32.0;
  static const double x5 = 40.0;
  static const double x6 = 48.0;
  static const double x7 = 56.0;
  static const double x8 = 64.0;
}

class AppRadii {
  AppRadii._();

  static const BorderRadius r8 = BorderRadius.all(Radius.circular(8));
  static const BorderRadius r16 = BorderRadius.all(Radius.circular(16));
  static const BorderRadius r24 = BorderRadius.all(Radius.circular(24));
  static const BorderRadius r32 = BorderRadius.all(Radius.circular(32));
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));
}

class AppColors {
  AppColors._();

  // Deep obsidian base for strong visual hierarchy & ambient light contrast
  static const Color canvas = Color(0xFF06070D);
  static const Color surfaceBase = Color(0xFF0C0F1A);
  static const Color surfaceElevated = Color(0xFF141828);

  // Accent palette
  static const Color violet = Color(0xFF8B5CF6);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color coral = Color(0xFFFB7185);
  static const Color amber = Color(0xFFFBBF24);
  static const Color emerald = Color(0xFF34D399);

  // Layered glass tokens
  static const Color glassFillLow = Color(0x14FFFFFF); // 8%
  static const Color glassFillMid = Color(0x1FFFFFFF); // 12%
  static const Color glassFillHigh = Color(0x2BFFFFFF); // 17%
  static const Color glassBorder = Color(0x29FFFFFF); // 16%
  static const Color glassBorderStrong = Color(0x42FFFFFF); // 26%

  // Text hierarchy
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFB6C2D9);
  static const Color textTertiary = Color(0xFF7C8AA5);
}

/// Disciplined typographic scale for clear visual hierarchy.
class AppTypography {
  AppTypography._();

  static const TextStyle displayLarge = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w800,
    height: 1.08,
    letterSpacing: -1.1,
    color: AppColors.textPrimary,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.14,
    letterSpacing: -0.7,
    color: AppColors.textPrimary,
  );

  static const TextStyle headlineLarge = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.1,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  static const TextStyle labelLarge = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.2,
    color: AppColors.textPrimary,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.6,
    color: AppColors.textTertiary,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.canvas,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.violet,
      secondary: AppColors.cyan,
      tertiary: AppColors.coral,
      surface: AppColors.surfaceBase,
      onSurface: AppColors.textPrimary,
    ),
    textTheme: const TextTheme(
      displayLarge: AppTypography.displayLarge,
      displayMedium: AppTypography.displayMedium,
      headlineLarge: AppTypography.headlineLarge,
      titleLarge: AppTypography.titleLarge,
      titleMedium: AppTypography.titleMedium,
      bodyLarge: AppTypography.bodyLarge,
      bodyMedium: AppTypography.bodyMedium,
      labelLarge: AppTypography.labelLarge,
      labelSmall: AppTypography.labelSmall,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.cyan,
      inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
      thumbColor: Colors.white,
      overlayColor: AppColors.cyan.withValues(alpha: 0.18),
      trackHeight: 4,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.white;
        return AppColors.textTertiary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.violet;
        return Colors.white.withValues(alpha: 0.12);
      }),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
  );
}
