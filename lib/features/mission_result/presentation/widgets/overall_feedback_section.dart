import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class OverallFeedbackSection extends StatelessWidget {
  const OverallFeedbackSection({
    super.key,
    required this.locale,
    required this.feedbackEn,
    required this.feedbackTh,
    this.compact = false,
  });

  final ContentLocale locale;
  final String feedbackEn;
  final String feedbackTh;
  final bool compact;

  String get _feedback =>
      ContentLocaleResolver.isEnglish(locale) ? feedbackEn : feedbackTh;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF6DE),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.favorite_outline_rounded,
                color: Color(0xFFE6A817),
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ContentLocaleResolver.overallFeedbackLabel(locale),
                    style: AppTheme.latin(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.landingBrown,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _feedback,
                    style: AppTheme.thai(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.charcoal,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          ContentLocaleResolver.overallFeedbackLabel(locale),
          style: AppTheme.thai(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.landingBrown,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.journeyProfileCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                'assets/images/mission_result/teacher_banana_smile.webp',
                width: 48,
                height: 48,
                errorBuilder: (_, __, ___) => const SizedBox(
                  width: 48,
                  height: 48,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  _feedback,
                  style: AppTheme.thai(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.charcoal,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
