import 'package:flutter/material.dart';

abstract final class AppTypography {
  static const String primaryFont = 'Inter';
  static const List<String> fontFallbacks = [
    'NotoSansDevanagari',
    'NotoSansGujarati',
  ];

  static TextTheme buildTextTheme({
    required Color mainText,
    required Color secondaryText,
  }) {
    const base = TextStyle(
      fontFamily: primaryFont,
      fontFamilyFallback: fontFallbacks,
    );

    return TextTheme(
      displaySmall: base.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: mainText,
        letterSpacing: -0.5,
      ),
      headlineMedium: base.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: mainText,
        letterSpacing: -0.3,
      ),
      titleLarge: base.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: mainText,
      ),
      titleMedium: base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: mainText,
      ),
      bodyLarge: base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: mainText,
      ),
      bodyMedium: base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: mainText,
      ),
      bodySmall: base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondaryText,
      ),
      labelLarge: base.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: mainText,
      ),
      labelMedium: base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: secondaryText,
      ),
    );
  }
}
