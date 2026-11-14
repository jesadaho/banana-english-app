import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'achievement_badge.dart';

/// Sizing for the compact badge tile shared by the Journey strip and the
/// Achievements grid.
///
/// The label sits in a fixed box under an icon-only badge, so the box is
/// measured from the live text scaler rather than a constant. A larger system
/// font then makes the tile taller and wider instead of clipping the name.
class AchievementTileMetrics {
  const AchievementTileMetrics._({
    required this.scale,
    required this.titleHeight,
    required this.footerHeight,
    required this.minTileWidth,
  });

  factory AchievementTileMetrics.of(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final scaledTitle = scaler.scale(titleFontSize);

    return AchievementTileMetrics._(
      scale: scaledTitle / titleFontSize,
      titleHeight: (scaledTitle * lineHeight * titleMaxLines).ceilToDouble(),
      footerHeight: math.max(
        _footerIconSize + 2,
        (scaler.scale(footerFontSize) * lineHeight).ceilToDouble(),
      ),
      minTileWidth: math.max(
        badgeSize,
        (_baseWidth * scaledTitle / titleFontSize).ceilToDouble(),
      ),
    );
  }

  /// The hexagon draws at the size it always has; the box around it is larger
  /// because the badge reserves its own room for the drop shadow and glow.
  static const badgeShapeSize = 57.0;
  static const badgeSize = badgeShapeSize / AchievementBadge.shapeFraction;
  static const titleFontSize = 11.0;
  static const footerFontSize = 12.0;
  static const titleMaxLines = 2;

  /// LINE Seed has tall vertical metrics, so every line in the tile pins its
  /// height explicitly — an unconstrained 12px line renders 34px high.
  static const lineHeight = 1.25;
  static const gap = 2.0;

  static const _footerIconSize = 14.0;

  /// Width the longest unbreakable word in a badge name ("Conversation") needs
  /// at the default font size. Below this a name loses characters rather than
  /// wrapping, so it sets the floor that the column count is derived from.
  static const _baseWidth = 76.0;

  /// A phone fits four badges across at the default font size, and that is the
  /// look to preserve; the range only opens up for tablets and for the wider
  /// tiles a large font needs.
  static const _minColumns = 2;
  static const _maxColumns = 5;

  /// Effective text scale after the app-wide cap, as a plain multiplier.
  final double scale;
  final double titleHeight;
  final double footerHeight;

  /// Narrowest tile that still holds a two-line name at the current font size.
  final double minTileWidth;

  /// No gap after the badge: its box already carries the margin it reserved for
  /// the shadow, which reads as the space between the hexagon and the label.
  double get height => badgeSize + titleHeight + gap + footerHeight;

  /// How many tiles fit across [availableWidth] without squeezing a name below
  /// the width it needs. Shared by the Journey pages and the Achievements grid
  /// so both stay on the same rhythm.
  int columnsFor(double availableWidth, {required double spacing}) {
    final fits = (availableWidth + spacing) ~/ (minTileWidth + spacing);
    return fits.clamp(_minColumns, _maxColumns);
  }

  double tileWidthFor(
    double availableWidth, {
    required int columns,
    required double spacing,
  }) {
    return (availableWidth - spacing * (columns - 1)) / columns;
  }
}
