import 'package:flutter/material.dart';

/// Centralized color tokens for Kaksha.
/// Never hardcode hex colors inside individual screens.
abstract final class AppColors {
  // Brand & Semantic Palette
  static const Color deepTeal = Color(0xFF00796B);
  static const Color warmAmber = Color(0xFFFFA000);
  static const Color softMint = Color(0xFFE0F2F1);
  static const Color darkSlate = Color(0xFF263238);
  static const Color successGreen = Color(0xFF2E7D32);
  static const Color warningOrange = Color(0xFFED9B16);
  static const Color errorRed = Color(0xFFD64545);
  static const Color infoBlue = Color(0xFF1976D2);

  // Light Theme
  static const Color lightBackground = Color(0xFFF6F8F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF00796B);
  static const Color lightSecondary = Color(0xFFFFA000);
  static const Color lightMainText = Color(0xFF172B28);
  static const Color lightSecondaryText = Color(0xFF71817D);
  static const Color lightBorder = Color(0xFFE4EBE8);

  // Dark Theme (Never pure black)
  static const Color darkBackground = Color(0xFF101817);
  static const Color darkSurface = Color(0xFF192522);
  static const Color darkElevatedSurface = Color(0xFF22332F);
  static const Color darkPrimary = Color(0xFF4DB6AC);
  static const Color darkSecondary = Color(0xFFFFCA64);
  static const Color darkMainText = Color(0xFFF1F5F3);
  static const Color darkSecondaryText = Color(0xFFA2B3AD);
  static const Color darkBorder = Color(0xFF30433D);

  // Subject Color Presets
  static const List<Color> subjectPalette = [
    Color(0xFF00796B), // Deep Teal
    Color(0xFF1976D2), // Info Blue
    Color(0xFF6A1B9A), // Purple
    Color(0xFF2E7D32), // Emerald
    Color(0xFFED9B16), // Warm Amber
    Color(0xFFD64545), // Coral Red
    Color(0xFF00838F), // Cyan
    Color(0xFF455A64), // Blue Grey
  ];
}

enum KakshaAccent {
  teal('Teal', Color(0xFF00796B), Color(0xFF4DB6AC)),
  blue('Blue', Color(0xFF1565C0), Color(0xFF64B5F6)),
  purple('Purple', Color(0xFF6A1B9A), Color(0xFFBA68C8)),
  emerald('Emerald', Color(0xFF2E7D32), Color(0xFF81C784));

  const KakshaAccent(this.label, this.lightColor, this.darkColor);
  final String label;
  final Color lightColor;
  final Color darkColor;

  static KakshaAccent fromKey(String? key) {
    return KakshaAccent.values.firstWhere(
      (e) => e.name == key,
      orElse: () => KakshaAccent.teal,
    );
  }
}

@immutable
class KakshaColors extends ThemeExtension<KakshaColors> {
  const KakshaColors({
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.mainText,
    required this.secondaryText,
    required this.border,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.selectedBg,
  });

  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color mainText;
  final Color secondaryText;
  final Color border;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color selectedBg;

  static const light = KakshaColors(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    elevatedSurface: AppColors.lightSurface,
    mainText: AppColors.lightMainText,
    secondaryText: AppColors.lightSecondaryText,
    border: AppColors.lightBorder,
    success: AppColors.successGreen,
    warning: AppColors.warningOrange,
    error: AppColors.errorRed,
    info: AppColors.infoBlue,
    selectedBg: AppColors.softMint,
  );

  static const dark = KakshaColors(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    elevatedSurface: AppColors.darkElevatedSurface,
    mainText: AppColors.darkMainText,
    secondaryText: AppColors.darkSecondaryText,
    border: AppColors.darkBorder,
    success: Color(0xFF66BB6A),
    warning: Color(0xFFFFB74D),
    error: Color(0xFFE57373),
    info: Color(0xFF64B5F6),
    selectedBg: Color(0xFF1D3530),
  );

  @override
  KakshaColors copyWith({
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? mainText,
    Color? secondaryText,
    Color? border,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? selectedBg,
  }) {
    return KakshaColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      mainText: mainText ?? this.mainText,
      secondaryText: secondaryText ?? this.secondaryText,
      border: border ?? this.border,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
      selectedBg: selectedBg ?? this.selectedBg,
    );
  }

  @override
  KakshaColors lerp(ThemeExtension<KakshaColors>? other, double t) {
    if (other is! KakshaColors) return this;
    return KakshaColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      mainText: Color.lerp(mainText, other.mainText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
      selectedBg: Color.lerp(selectedBg, other.selectedBg, t)!,
    );
  }
}
