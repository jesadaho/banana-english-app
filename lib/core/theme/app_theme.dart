import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';

abstract final class AppTheme {
  // Type scale: hierarchy via color, not ExtraBold.
  // H1 700/headingBrown · H2 700/headingBrown · Body 400/#666666 · Caption 400/#8A8A8A
  static const h1Weight = FontWeight.w700;
  static const h2Weight = FontWeight.w700;
  static const bodyWeight = FontWeight.w400;
  static const captionWeight = FontWeight.w400;
  static const buttonWeight = FontWeight.w700;

  // Aliases used by Journey / page chrome.
  static const sectionHeaderWeight = h2Weight;
  static const heroHeaderWeight = h1Weight;
  static const levelTitleWeight = h1Weight;
  static const xpWeight = FontWeight.w700;
  static const collectionWeight = FontWeight.w700;

  static const h1Color = AppColors.headingBrown;
  static const h2Color = AppColors.headingBrown;
  static const bodyColor = AppColors.textBody;
  static const captionColor = AppColors.mutedGray;

  /// Map semantic weights onto bundled Mitr weights (400 / 700).
  static FontWeight? _matchAvailableWeight(FontWeight? weight) {
    if (weight == null) return null;
    return weight.value >= 600 ? FontWeight.w700 : FontWeight.w400;
  }

  /// Platform color emoji. Do not inherit theme fonts — those fall back to
  /// bundled NotoEmoji.ttf which is grayscale. With [inherit] false, the
  /// engine substitutes Apple/Google color emoji instead.
  static TextStyle emoji(double size) => TextStyle(
        inherit: false,
        color: AppColors.charcoal,
        fontSize: size,
        height: 1.1,
      );

  static TextStyle thai({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    FontStyle? fontStyle,
    TextDecoration? decoration,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: AppFonts.thai,
      fontSize: fontSize,
      fontWeight: _matchAvailableWeight(fontWeight),
      color: color,
      height: height,
      fontStyle: fontStyle,
      decoration: decoration,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle latin({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    FontStyle? fontStyle,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: AppFonts.latin,
      fontSize: fontSize,
      fontWeight: _matchAvailableWeight(fontWeight),
      color: color,
      height: height,
      fontStyle: fontStyle,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle h1({
    required bool english,
    double fontSize = 24,
    Color? color,
    double? height,
  }) {
    final base = english ? latin : thai;
    return base(
      fontSize: fontSize,
      fontWeight: h1Weight,
      color: color ?? h1Color,
      height: height ?? 1.25,
      letterSpacing: english ? -0.3 : -0.15,
    );
  }

  static TextStyle h2({
    required bool english,
    double fontSize = 18,
    Color? color,
    double? height,
  }) {
    final base = english ? latin : thai;
    return base(
      fontSize: fontSize,
      fontWeight: h2Weight,
      color: color ?? h2Color,
      height: height ?? 1.3,
      letterSpacing: english ? -0.2 : -0.1,
    );
  }

  static TextStyle body({
    required bool english,
    double fontSize = 15,
    Color? color,
    double? height,
  }) {
    final base = english ? latin : thai;
    return base(
      fontSize: fontSize,
      fontWeight: bodyWeight,
      color: color ?? bodyColor,
      height: height ?? 1.55,
      letterSpacing: 0.15,
    );
  }

  static TextStyle caption({
    required bool english,
    double fontSize = 13,
    Color? color,
    double? height,
  }) {
    final base = english ? latin : thai;
    return base(
      fontSize: fontSize,
      fontWeight: captionWeight,
      color: color ?? captionColor,
      height: height ?? 1.4,
      letterSpacing: 0.2,
    );
  }

  static bool containsThai(String text) {
    return text.runes
        .any((codePoint) => codePoint >= 0x0E00 && codePoint <= 0x0E7F);
  }

  /// Picks a primary font that matches the script to avoid per-character fallback gaps.
  static TextStyle content({
    required String text,
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    FontStyle? fontStyle,
  }) {
    final base = containsThai(text) ? thai : latin;
    return base(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    ).copyWith(fontStyle: fontStyle);
  }

  static ThemeData get light {
    const baseTextTheme = TextTheme(
      headlineMedium: TextStyle(
        fontFamily: AppFonts.primary,
        fontWeight: FontWeight.w700,
        color: h1Color,
        height: 1.3,
      ),
      titleLarge: TextStyle(
        fontFamily: AppFonts.primary,
        fontWeight: FontWeight.w700,
        color: h1Color,
      ),
      titleMedium: TextStyle(
        fontFamily: AppFonts.primary,
        fontWeight: FontWeight.w700,
        fontSize: 16,
        color: h2Color,
      ),
      bodyLarge: TextStyle(
        fontFamily: AppFonts.primary,
        fontWeight: FontWeight.w400,
        color: bodyColor,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontFamily: AppFonts.primary,
        fontWeight: FontWeight.w400,
        color: bodyColor,
        height: 1.5,
      ),
      bodySmall: TextStyle(
        fontFamily: AppFonts.primary,
        fontWeight: FontWeight.w400,
        color: captionColor,
        height: 1.4,
      ),
      labelLarge: TextStyle(
        fontFamily: AppFonts.primary,
        fontWeight: FontWeight.w700,
        color: h1Color,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppFonts.primary,
      scaffoldBackgroundColor: AppColors.creamBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.bananaYellow,
        surface: AppColors.creamBackground,
        onSurface: AppColors.charcoal,
      ),
      textTheme: baseTextTheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.bananaYellow,
          foregroundColor: AppColors.charcoal,
          elevation: 0,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: thai(
            fontWeight: buttonWeight,
            fontSize: 18,
          ),
        ),
      ),
    );
  }
}
