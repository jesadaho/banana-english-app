import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

enum SessionResultTierBand {
  excellent,
  great,
  good,
  keepGoing,
  tryAgain,
}

class SessionResultTier {
  const SessionResultTier({
    required this.band,
    required this.ringColor,
    required this.label,
    required this.backgroundAsset,
    required this.targetCharacterAsset,
    required this.placeholderCharacterAsset,
    this.glowColor,
  });

  final SessionResultTierBand band;
  final Color ringColor;
  final Color? glowColor;
  final String label;
  final String backgroundAsset;
  final String targetCharacterAsset;
  final String placeholderCharacterAsset;

  static const _basePath = 'assets/images/mission_result';

  /// Shared celebration header BG for Mission + Free Talk result screens.
  static const celebrationBg = '$_basePath/result_bg_celebration.jpg';

  static const excellentBg = '$_basePath/result_bg_excellent.webp';
  static const greatBg = '$_basePath/result_bg_great.webp';
  static const goodBg = '$_basePath/result_bg_good.webp';
  static const keepGoingBg = '$_basePath/result_bg_keep_going.webp';
  static const tryAgainBg = '$_basePath/result_bg_try_again.webp';

  static const excellentTarget = '$_basePath/teacher_banana_excellent.png';
  static const greatTarget = '$_basePath/teacher_banana_great.png';
  static const goodTarget = '$_basePath/teacher_banana_good.png';
  static const keepGoingTarget = '$_basePath/teacher_banana_keep_going.png';
  static const tryAgainTarget = '$_basePath/teacher_banana_try_again.png';

  static const thumbsUpPlaceholder = '$_basePath/teacher_banana_thumbs_up.webp';
  static const smilePlaceholder = '$_basePath/teacher_banana_smile.webp';

  static SessionResultTier forScore(int score) {
    final clamped = score.clamp(0, 100);
    final band = _bandForScore(clamped);

    return switch (band) {
      SessionResultTierBand.excellent => SessionResultTier(
          band: band,
          ringColor: AppColors.accentGreen,
          glowColor: AppColors.accentGreen.withValues(alpha: 0.35),
          label: _labelForScore(clamped),
          backgroundAsset: excellentBg,
          targetCharacterAsset: excellentTarget,
          placeholderCharacterAsset: thumbsUpPlaceholder,
        ),
      SessionResultTierBand.great => SessionResultTier(
          band: band,
          ringColor: AppColors.scoreLime,
          label: _labelForScore(clamped),
          backgroundAsset: greatBg,
          targetCharacterAsset: greatTarget,
          placeholderCharacterAsset: thumbsUpPlaceholder,
        ),
      SessionResultTierBand.good => SessionResultTier(
          band: band,
          ringColor: AppColors.scoreYellow,
          label: _labelForScore(clamped),
          backgroundAsset: goodBg,
          targetCharacterAsset: goodTarget,
          placeholderCharacterAsset: smilePlaceholder,
        ),
      SessionResultTierBand.keepGoing => SessionResultTier(
          band: band,
          ringColor: AppColors.scoreOrange,
          label: _labelForScore(clamped),
          backgroundAsset: keepGoingBg,
          targetCharacterAsset: keepGoingTarget,
          placeholderCharacterAsset: smilePlaceholder,
        ),
      SessionResultTierBand.tryAgain => SessionResultTier(
          band: band,
          ringColor: AppColors.scoreCoral,
          label: _labelForScore(clamped),
          backgroundAsset: tryAgainBg,
          targetCharacterAsset: tryAgainTarget,
          placeholderCharacterAsset: smilePlaceholder,
        ),
    };
  }

  static SessionResultTierBand _bandForScore(int score) {
    if (score >= 90) return SessionResultTierBand.excellent;
    if (score >= 70) return SessionResultTierBand.great;
    if (score >= 50) return SessionResultTierBand.good;
    return SessionResultTierBand.tryAgain;
  }

  static String _labelForScore(int score) {
    if (score == 100) return 'Perfect ⭐';
    if (score >= 90) return 'Excellent';
    if (score >= 70) return 'Great Job';
    if (score >= 50) return 'Keep Going';
    return "Don't Give Up";
  }
}
