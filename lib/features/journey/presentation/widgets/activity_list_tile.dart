import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';
import 'star_rating.dart';

String activityRelativeDayLabel(DateTime completedAt, ContentLocale locale) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(completedAt.year, completedAt.month, completedAt.day);
  final diff = today.difference(day).inDays;
  if (diff <= 0) return ContentLocaleResolver.todayLabel(locale);
  if (diff == 1) return ContentLocaleResolver.yesterdayLabel(locale);
  return ContentLocaleResolver.daysAgoLabel(diff, locale);
}

String activityTimeLabel(DateTime completedAt) {
  final hour = completedAt.hour;
  final minute = completedAt.minute.toString().padLeft(2, '0');
  final isPm = hour >= 12;
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$h12:$minute ${isPm ? 'PM' : 'AM'}';
}

String activityTitleFor(ActivityItem item, ContentLocale locale) {
  return ContentLocaleResolver.isEnglish(locale)
      ? (item.titleEn.isNotEmpty ? item.titleEn : item.titleTh)
      : (item.titleTh.isNotEmpty ? item.titleTh : item.titleEn);
}

String activityCategoryFor(ActivityItem item, ContentLocale locale) {
  return ContentLocaleResolver.isEnglish(locale)
      ? (item.seriesTitleEn.isNotEmpty
          ? item.seriesTitleEn
          : item.seriesTitleTh)
      : (item.seriesTitleTh.isNotEmpty
          ? item.seriesTitleTh
          : item.seriesTitleEn);
}

class ActivityListTile extends StatelessWidget {
  const ActivityListTile({
    super.key,
    required this.item,
    required this.locale,
    this.onTap,
    this.compact = false,
  });

  final ActivityItem item;
  final ContentLocale locale;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final title = activityTitleFor(item, locale);
    final category = activityCategoryFor(item, locale);
    final dayLabel = activityRelativeDayLabel(item.completedAt, locale);
    final time = activityTimeLabel(item.completedAt);
    final canOpen = item.hasDetails && onTap != null;

    return Opacity(
      opacity: item.hasDetails ? 1 : 0.72,
      child: FlatCard(
        onTap: canOpen ? onTap : null,
        child: Row(
          children: [
            _MissionThumb(
              simulationId: item.simulationId,
              emoji: SimulationBriefings.bannerEmojiFor(item.simulationId),
              assetPath: SimulationBriefings.bannerAssetFor(item.simulationId),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (ContentLocaleResolver.isEnglish(locale)
                        ? AppTheme.latin
                        : AppTheme.thai)(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.landingBrown,
                    ),
                  ),
                  if (category.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.thai(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  StarRating(rating: item.starRating, size: 13),
                  if (!compact) ...[
                    const SizedBox(height: 4),
                    Text(
                      '$dayLabel · $time',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.thai(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (item.hasDetails) ...[
              const SizedBox(width: AppSpacing.sm),
              _ScoreBadge(score: item.overallScore),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedGray.withValues(alpha: 0.7),
                size: 22,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ActivityTimelineCard extends StatelessWidget {
  const ActivityTimelineCard({
    super.key,
    required this.item,
    required this.locale,
    this.onTap,
  });

  final ActivityItem item;
  final ContentLocale locale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final title = activityTitleFor(item, locale);
    final category = activityCategoryFor(item, locale);
    final dayLabel = activityRelativeDayLabel(item.completedAt, locale);
    final time = activityTimeLabel(item.completedAt);
    final canOpen = item.hasDetails && onTap != null;

    return Opacity(
      opacity: item.hasDetails ? 1 : 0.72,
      child: FlatCard(
        onTap: canOpen ? onTap : null,
        child: Row(
          children: [
            _MissionThumb(
              simulationId: item.simulationId,
              emoji: SimulationBriefings.bannerEmojiFor(item.simulationId),
              assetPath: SimulationBriefings.bannerAssetFor(item.simulationId),
              size: 56,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (ContentLocaleResolver.isEnglish(locale)
                        ? AppTheme.latin
                        : AppTheme.thai)(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.landingBrown,
                    ),
                  ),
                  if (category.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.thai(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedGray,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  StarRating(rating: item.starRating, size: 13),
                  const SizedBox(height: 4),
                  Text(
                    '$dayLabel · $time',
                    style: AppTheme.thai(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
              ),
            ),
            if (item.hasDetails) ...[
              const SizedBox(width: AppSpacing.sm),
              _ScoreBadge(score: item.overallScore),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedGray.withValues(alpha: 0.7),
                size: 22,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MissionThumb extends StatelessWidget {
  const _MissionThumb({
    required this.simulationId,
    required this.emoji,
    this.assetPath,
    this.size = 48,
  });

  final String simulationId;
  final String emoji;
  final String? assetPath;
  final double size;

  /// Soften mission art in history rows.
  /// Saturation 65%, brightness −5%, contrast −5%.
  static final _thumbFilter = ColorFilter.matrix(_historyThumbMatrix());

  static List<double> _historyThumbMatrix({
    double saturation = 0.65,
    double brightness = -0.05,
    double contrast = 0.95,
  }) {
    final inv = 1.0 - saturation;
    final rW = 0.2126 * inv;
    final gW = 0.7152 * inv;
    final bW = 0.0722 * inv;
    final c = contrast;
    // Contrast around mid-gray, then brightness offset (0–255 space).
    final t = 128.0 * (1.0 - c) + brightness * 255.0;

    return <double>[
      (rW + saturation) * c,
      gW * c,
      bW * c,
      0,
      t,
      rW * c,
      (gW + saturation) * c,
      bW * c,
      0,
      t,
      rW * c,
      gW * c,
      (bW + saturation) * c,
      0,
      t,
      0,
      0,
      0,
      1,
      0,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(emoji, style: AppTheme.emoji(size * 0.4)),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.landingCream,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: assetPath != null
          ? ColorFiltered(
              colorFilter: _thumbFilter,
              child: Image.asset(
                assetPath!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
              ),
            )
          : fallback,
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.levelCardYellow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$score%',
        style: AppTheme.latin(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppColors.landingBrown,
        ),
      ),
    );
  }
}
