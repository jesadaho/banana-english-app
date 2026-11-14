import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class StreakSummaryCard extends StatelessWidget {
  const StreakSummaryCard({
    super.key,
    required this.streakDays,
    required this.longestStreakDays,
    required this.subtitle,
  });

  final int streakDays;
  final int longestStreakDays;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D6),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.landingYellow.withValues(alpha: 0.5),
              ),
            ),
            child: Center(
              child: Image.asset(
                'assets/images/home/streak_icon.webp',
                width: 30,
                height: 30,
                errorBuilder: (_, __, ___) =>
                    Text('🔥', style: AppTheme.emoji(24)),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$streakDays',
                        style: AppTheme.latin(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.streakOrange,
                        ),
                      ),
                      TextSpan(
                        text: ' วันต่อเนื่อง',
                        style: AppTheme.thai(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.landingBrown,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTheme.thai(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: AppColors.landingYellow,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'สถิติยาวที่สุด',
                      style: AppTheme.thai(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$longestStreakDays',
                        style: AppTheme.latin(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.streakOrange,
                        ),
                      ),
                      TextSpan(
                        text: ' วัน',
                        style: AppTheme.thai(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.streakOrange,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
