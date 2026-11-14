import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Speak Card's game colour is leaf green (every game has its own colour).
abstract final class SpeakCardColors {
  static const navy = Color(0xFF1E3A5F);
  static const primary = Color(0xFF3FA34D);
  static const primaryDark = Color(0xFF2E7D3A);
  static const heroTop = Color(0xFF6BCB5B);
  static const heroBottom = Color(0xFF2E8B3E);
  static const previewBg = Color(0xFFEEF8E6);
  static const previewChip = Color(0xFFD6F0C9);
  static const correct = Color(0xFF43A047);
  static const wrong = Color(0xFFE53935);
}

/// Background / chip / progress per phase, like New Words
/// (learn = tinted, recall = cream).
class SpeakCardLook {
  const SpeakCardLook({
    required this.background,
    required this.chip,
    required this.progress,
    required this.progressTrack,
  });

  final Color background;
  final Color chip;
  final Color progress;
  final Color progressTrack;

  static const learn = SpeakCardLook(
    background: SpeakCardColors.previewBg,
    chip: SpeakCardColors.previewChip,
    progress: Color(0xFF4CBF4F),
    progressTrack: Color(0xFFD7EBCF),
  );

  static const recall = SpeakCardLook(
    background: AppColors.creamBackground,
    chip: Color(0xFFFFF3C4),
    progress: AppColors.bananaYellow,
    progressTrack: Color(0xFFE8E0D4),
  );
}
