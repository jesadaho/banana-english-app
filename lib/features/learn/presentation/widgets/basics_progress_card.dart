import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../domain/basics_lessons.dart';

class BasicsProgressCard extends StatelessWidget {
  const BasicsProgressCard({
    super.key,
    required this.locale,
    this.progress,
    this.completedCount,
    this.totalCount,
    this.progressFraction,
    this.progressColor = AppColors.journeyProgress,
  });

  final ContentLocale locale;
  final LessonProgress? progress;
  final int? completedCount;
  final int? totalCount;
  final double? progressFraction;
  final Color progressColor;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final resolvedCompleted =
        completedCount ?? BasicsLessons.completedCount(progress);
    final resolvedTotal = totalCount ?? BasicsLessons.totalCount;
    final resolvedFraction = progressFraction ??
        (resolvedTotal == 0 ? 0.0 : resolvedCompleted / resolvedTotal);
    final progressPercent = (resolvedFraction * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ContentLocaleResolver.learnProgressLabel(locale),
                style: textStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.mutedGray,
                ),
              ),
              Text(
                '$progressPercent%',
                style: textStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                  height: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: resolvedFraction,
                minHeight: 10,
                backgroundColor: AppColors.skillTrack,
                valueColor: AlwaysStoppedAnimation(progressColor),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$resolvedCompleted / $resolvedTotal',
                style: textStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.mutedGray,
                  height: 1.1,
                ),
              ),
              Text(
                ContentLocaleResolver.learnLessonsCompletedLabel(locale),
                style: textStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.mutedGray,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
