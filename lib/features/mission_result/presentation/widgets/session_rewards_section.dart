import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';

class SessionRewardsSection extends StatelessWidget {
  const SessionRewardsSection({
    super.key,
    required this.missionResult,
    required this.locale,
    this.compact = false,
  });

  final MissionResult missionResult;
  final ContentLocale locale;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rewards = missionResult.rewards;
    final xp = rewards?.xpEarned ?? missionResult.goldBananasEarned;
    final seeds = rewards?.seedsEarned ?? 0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.md : AppSpacing.lg,
        vertical: compact ? AppSpacing.md : AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(compact ? 16 : 20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: compact
            ? null
            : [
                BoxShadow(
                  color: AppColors.charcoal.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _RewardMetric(
                icon: Image.asset(
                  'assets/images/home/xp_icon.webp',
                  width: 32,
                  height: 32,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.star_rounded,
                    color: AppColors.landingYellow,
                    size: 32,
                  ),
                ),
                amount: '+$xp',
                label: 'XP',
              ),
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.cardBorder,
            ),
            Expanded(
              child: _RewardMetric(
                icon: Image.asset(
                  'assets/images/home/gem_icon.webp',
                  width: 32,
                  height: 32,
                  errorBuilder: (_, __, ___) => const Text(
                    '💎',
                    style: TextStyle(fontSize: 28),
                  ),
                ),
                amount: '+$seeds',
                label: ContentLocaleResolver.bananaSeedsLabel(locale),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RewardMetric extends StatelessWidget {
  const _RewardMetric({
    required this.icon,
    required this.amount,
    required this.label,
  });

  final Widget icon;
  final String amount;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        icon,
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              amount,
              style: AppTheme.latin(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.landingBrown,
                height: 1.1,
              ),
            ),
            Text(
              label,
              style: AppTheme.latin(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
                height: 1.2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
