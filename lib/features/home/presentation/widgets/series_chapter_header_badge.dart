import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../domain/series_display.dart';

/// Series icon + chapter pill beside section headers (e.g. ภารกิจวันนี้).
class SeriesChapterHeaderBadge extends StatelessWidget {
  const SeriesChapterHeaderBadge({
    super.key,
    required this.series,
    required this.locale,
    this.onTap,
  });

  final Series series;
  final ContentLocale locale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    final badge = Container(
      height: 34,
      padding: const EdgeInsets.only(left: 4, right: 2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: SeriesDisplay.iconBackgroundFor(series.coverImage),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.bananaYellow.withValues(alpha: 0.45),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Image.asset(
                SeriesDisplay.iconAssetFor(series.coverImage),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    Text('🌍', style: AppTheme.emoji(13)),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            ContentLocaleResolver.chapterLabel(series.order + 1, locale),
            style: textStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.headingBrown,
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.mutedGray.withValues(alpha: 0.9),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: badge,
      ),
    );
  }
}
