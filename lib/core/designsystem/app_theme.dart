import 'package:flutter/material.dart';

/// Semantic color tokens exposed via `Theme.of(context).extension<AppColors>()`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brandPrimary,
    required this.surface,
    required this.surfaceVariant,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.error,
    required this.success,
  });

  final Color brandPrimary;
  final Color surface;
  final Color surfaceVariant;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color error;
  final Color success;

  static const light = AppColors(
    brandPrimary: Color(0xFF1B8A4B),
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFF5F7F6),
    textPrimary: Color(0xFF141816),
    textSecondary: Color(0xFF5C6660),
    border: Color(0xFFDDE3DF),
    error: Color(0xFFD32F2F),
    success: Color(0xFF1B8A4B),
  );

  static const dark = AppColors(
    brandPrimary: Color(0xFF39C172),
    surface: Color(0xFF121614),
    surfaceVariant: Color(0xFF1C2320),
    textPrimary: Color(0xFFF1F5F3),
    textSecondary: Color(0xFFA2B0A8),
    border: Color(0xFF2D3833),
    error: Color(0xFFEF5350),
    success: Color(0xFF39C172),
  );

  @override
  AppColors copyWith({
    Color? brandPrimary,
    Color? surface,
    Color? surfaceVariant,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? error,
    Color? success,
  }) {
    return AppColors(
      brandPrimary: brandPrimary ?? this.brandPrimary,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      error: error ?? this.error,
      success: success ?? this.success,
    );
  }

  @override
  AppColors lerp(covariant ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      error: Color.lerp(error, other.error, t)!,
      success: Color.lerp(success, other.success, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light, AppColors.light);
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors colors) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: colors.brandPrimary,
        brightness: brightness,
      ),
      scaffoldBackgroundColor: colors.surface,
      extensions: [colors],
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
