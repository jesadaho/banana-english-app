import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/session_result_tier.dart';

class SessionScoreRing extends StatelessWidget {
  const SessionScoreRing({
    super.key,
    required this.score,
    this.size = 148,
  });

  final int score;
  final double size;

  static const _trackColor = Color(0xFFF3DFC3);

  @override
  Widget build(BuildContext context) {
    final tier = SessionResultTier.forScore(score);
    final progress = (score.clamp(0, 100)) / 100;
    final innerSize = size - 24;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 8,
            right: -2,
            child: Icon(
              Icons.star_rounded,
              size: 16,
              color: tier.ringColor.withValues(alpha: 0.85),
            ),
          ),
          Positioned(
            bottom: 12,
            left: -4,
            child: Icon(
              Icons.star_rounded,
              size: 12,
              color: AppColors.landingYellow.withValues(alpha: 0.9),
            ),
          ),
          if (tier.glowColor != null)
            Container(
              width: size + 12,
              height: size + 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: tier.glowColor!,
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              boxShadow: [
                BoxShadow(
                  color: AppColors.charcoal.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 12,
              backgroundColor: _trackColor,
              color: tier.ringColor,
              strokeCap: StrokeCap.round,
            ),
          ),
          Container(
            width: innerSize,
            height: innerSize,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$score%',
                style: AppTheme.latin(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: tier.ringColor,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tier.label,
                style: AppTheme.latin(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.landingBrown,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Half the ring height — use as overlap offset for the white card.
  static double overlapExtent(double size) => size / 2;
}
