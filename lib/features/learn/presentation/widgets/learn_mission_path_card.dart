import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/simulation_display.dart';
import 'lesson_timeline_row.dart';

/// Series-style mission card used on Everyday English + Foundation paths.
class LearnMissionPathCard extends StatelessWidget {
  const LearnMissionPathCard({
    super.key,
    required this.simulationId,
    required this.locale,
    required this.isLocked,
    required this.isCompleted,
    this.fallbackTitleEn,
    this.fallbackTitleTh,
    this.onTap,
  });

  final String simulationId;
  final ContentLocale locale;
  final bool isLocked;
  final bool isCompleted;
  final String? fallbackTitleEn;
  final String? fallbackTitleTh;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sim = SimulationBriefings.simulationFor(simulationId);
    final briefing = sim?.withBriefing;
    final en = ContentLocaleResolver.isEnglish(locale);

    final titleEn = SimulationBriefings.englishTitleFor(simulationId)
        .replaceAll(RegExp(r'[()]'), '')
        .trim();
    final title = titleEn.isNotEmpty
        ? titleEn
        : (fallbackTitleEn ?? fallbackTitleTh ?? simulationId);
    final subtitle = briefing?.displayMissionTitle ??
        (en
            ? (fallbackTitleEn ?? fallbackTitleTh ?? simulationId)
            : (fallbackTitleTh ?? fallbackTitleEn ?? simulationId));
    final bannerAsset = briefing?.bannerAsset;
    final bannerEmoji = briefing?.bannerEmoji ?? '🎙️';

    return LessonPathPressable(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.charcoal.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Opacity(
              opacity: isLocked ? 0.55 : 1,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.landingCream,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: bannerAsset != null
                    ? Image.asset(
                        bannerAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            bannerEmoji,
                            style: AppTheme.emoji(20),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          bannerEmoji,
                          style: AppTheme.emoji(20),
                        ),
                      ),
              ),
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
                    style: AppTheme.latin(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: isLocked
                          ? AppColors.mutedGray
                          : AppColors.landingBrown,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.thai(
                      fontSize: 12,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isLocked
                  ? Icons.lock_rounded
                  : isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,
              color: AppColors.mutedGray.withValues(alpha: 0.7),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
