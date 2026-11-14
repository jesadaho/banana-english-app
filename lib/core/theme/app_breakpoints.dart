import 'package:flutter/widgets.dart';

/// Shared width breakpoints for mobile layouts.
///
/// - Compact: Android small / SE (~360–389)
/// - Default: iPhone 14/15, Pixel (~390–430)
/// - Spacious: Plus / Max / tablet (> 430)
abstract final class AppBreakpoints {
  static const compactMax = 390.0;
  static const spaciousMin = 430.0;

  /// Text scale on compact widths (< [compactMax]). 0.92 ≈ 8% smaller.
  static const compactFontScale = 0.92;

  static double widthOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static bool isCompact(BuildContext context) => widthOf(context) < compactMax;

  static bool isSpacious(BuildContext context) =>
      widthOf(context) > spaciousMin;

  /// iPad / Android tablet in either orientation.
  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide >= 600;
}

/// Shared page gutters for main tabs (Home / Learn / Journey / Settings).
///
/// Middle values: compact 16 · default/spacious 24.
class AppPageLayout {
  const AppPageLayout._(this.isCompact);

  factory AppPageLayout.of(BuildContext context) =>
      AppPageLayout._(AppBreakpoints.isCompact(context));

  final bool isCompact;

  double get pagePadding => isCompact ? 16 : 24;

  double get sectionGap => isCompact ? 12 : 16;
}

/// Settings-screen spacing tuned for compact vs default phones.
class SettingsLayout {
  const SettingsLayout._(this.isCompact);

  factory SettingsLayout.of(BuildContext context) =>
      SettingsLayout._(AppBreakpoints.isCompact(context));

  final bool isCompact;

  double get pagePadding => AppPageLayout._(isCompact).pagePadding;

  double get cardPadding => isCompact ? 16 : 24;

  double get sectionGap => AppPageLayout._(isCompact).sectionGap;

  double get iconSize => isCompact ? 44 : 48;

  double get iconTextGap => isCompact ? 14 : 20;

  double get rowHeight => isCompact ? 72 : 80;

  double get valueChevronGap => 8;

  /// Character width as a fraction of the card's content width.
  double get profileCharacterFraction => isCompact ? 0.37 : 0.40;

  double get profileNameSize => isCompact ? 24 : 26;

  double get profileButtonHeight => isCompact ? 48 : 52;

  double get profileBadgeFontSize => isCompact ? 12 : 13;

  double get profileBadgeHorizontalPadding => isCompact ? 8 : 10;
}
