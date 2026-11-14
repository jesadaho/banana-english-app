import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/entities/entities.dart';
import '../../../home/domain/series_display.dart';

enum JourneyChapterStatus { completed, inProgress, locked }

class JourneyChapterCard extends StatelessWidget {
  const JourneyChapterCard({
    super.key,
    required this.series,
    required this.locale,
    required this.onTap,
  });

  final Series series;
  final ContentLocale locale;
  final VoidCallback onTap;

  JourneyChapterStatus get _status {
    if (series.isCompleted) return JourneyChapterStatus.completed;
    if (series.isUnlocked) return JourneyChapterStatus.inProgress;
    return JourneyChapterStatus.locked;
  }

  double get _progress {
    if (series.totalMissions <= 0) return 0;
    return (series.completedMissions / series.totalMissions).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final style = _ChapterStatusStyle.of(status, locale);
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    final title = SeriesDisplay.titleFor(series, locale);

    return FlatCard(
      onTap: onTap,
      child: Row(
        children: [
          _ChapterIcon(coverImage: series.coverImage),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TitleWithBadge(
                  title: title,
                  textStyle: textStyle,
                  badge: _StatusBadge(style: style),
                ),
                const SizedBox(height: 4),
                Text(
                  ContentLocaleResolver.missionsCompleted(
                    series.completedMissions,
                    series.totalMissions,
                    locale,
                  ),
                  style: AppTheme.thai(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedGray,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 8,
                    backgroundColor: AppColors.skillTrack,
                    valueColor: AlwaysStoppedAnimation(style.barColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.mutedGray.withValues(alpha: 0.7),
          ),
        ],
      ),
    );
  }
}

/// Puts the status badge beside the title when there is room; otherwise
/// stacks it under the title (compact / narrow content width).
class _TitleWithBadge extends StatelessWidget {
  const _TitleWithBadge({
    required this.title,
    required this.textStyle,
    required this.badge,
  });

  final String title;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final Widget badge;

  @override
  Widget build(BuildContext context) {
    final titleWidget = Text(
      title,
      style: textStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.landingBrown,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Reserve ~108px for badge + gap; stack when remaining title width
        // would be too narrow (or on compact phones).
        const badgeReserve = 108.0;
        final stack = AppBreakpoints.isCompact(context) ||
            constraints.maxWidth < 220 ||
            constraints.maxWidth - badgeReserve < 120;

        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleWidget,
              const SizedBox(height: 6),
              badge,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: titleWidget),
            const SizedBox(width: AppSpacing.sm),
            badge,
          ],
        );
      },
    );
  }
}

class _ChapterIcon extends StatelessWidget {
  const _ChapterIcon({required this.coverImage});

  final String coverImage;

  Color get _bgColor => SeriesDisplay.iconBackgroundFor(coverImage);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: _bgColor,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Image.asset(
          SeriesDisplay.iconAssetFor(coverImage),
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Icons.folder_rounded,
            color: AppColors.landingBrown.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.style});

  final _ChapterStatusStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: style.badgeBg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 12, color: style.badgeFg),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: AppTheme.thai(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: style.badgeFg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChapterStatusStyle {
  _ChapterStatusStyle({
    required this.label,
    required this.icon,
    required this.badgeBg,
    required this.badgeFg,
    required this.barColor,
  });

  final String label;
  final IconData icon;
  final Color badgeBg;
  final Color badgeFg;
  final Color barColor;

  static _ChapterStatusStyle of(
    JourneyChapterStatus status,
    ContentLocale locale,
  ) {
    return switch (status) {
      JourneyChapterStatus.completed => _ChapterStatusStyle(
          label: ContentLocaleResolver.chapterStatusCompleted(locale),
          icon: Icons.check_rounded,
          badgeBg: const Color(0xFFE8F5E9),
          badgeFg: AppColors.accentGreen,
          barColor: AppColors.accentGreen,
        ),
      JourneyChapterStatus.inProgress => _ChapterStatusStyle(
          label: ContentLocaleResolver.chapterStatusInProgress(locale),
          icon: Icons.schedule_rounded,
          badgeBg: const Color(0xFFFFF3C4),
          badgeFg: const Color(0xFFC79100),
          barColor: AppColors.journeyProgress,
        ),
      JourneyChapterStatus.locked => _ChapterStatusStyle(
          label: ContentLocaleResolver.chapterStatusLocked(locale),
          icon: Icons.lock_rounded,
          badgeBg: const Color(0xFFF0F0F0),
          badgeFg: AppColors.mutedGray,
          barColor: AppColors.skillTrack,
        ),
    };
  }
}
