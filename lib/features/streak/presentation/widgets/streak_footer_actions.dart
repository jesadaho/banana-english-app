import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import 'streak_commit_button.dart';

class StreakFooterActions extends StatelessWidget {
  const StreakFooterActions({
    super.key,
    required this.onViewStats,
    required this.onContinue,
  });

  final VoidCallback onViewStats;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _StatsButton(onPressed: onViewStats),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StreakCommitButton(onPressed: onContinue),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatsButton extends StatelessWidget {
  const _StatsButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 72,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: AppColors.charcoal,
                size: 22,
              ),
              const SizedBox(height: 2),
              Text(
                'ดูสถิติ',
                style: AppTheme.thai(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
