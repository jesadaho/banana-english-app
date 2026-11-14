import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/entities/entities.dart';
import '../achievements_screen.dart';
import 'achievement_badge.dart';
import 'achievement_tile_metrics.dart';

class AchievementsSection extends ConsumerWidget {
  const AchievementsSection({super.key, required this.locale});

  static const _tileSpacing = AppSpacing.sm;

  final ContentLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(achievementsProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return async.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(context, textStyle),
          const SizedBox(height: AppSpacing.md),
          const LoadingShimmer(height: 120),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      error: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(context, textStyle),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: () => ref.invalidate(achievementsProvider),
            child: Text(ContentLocaleResolver.retryLabel(locale)),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      data: (summary) {
        final ordered = _orderedItems(summary.items);
        if (ordered.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(context, textStyle),
            const SizedBox(height: AppSpacing.md),
            _badgeStrip(context, ordered),
            const SizedBox(height: AppSpacing.xl),
          ],
        );
      },
    );
  }

  /// Badges slide a page at a time so a tile is never left half-cut at the edge.
  /// How many share a page comes from the width their names need, so a wide
  /// screen shows more and a large system font shows fewer.
  Widget _badgeStrip(BuildContext context, List<Achievement> ordered) {
    final metrics = AchievementTileMetrics.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final perPage = metrics.columnsFor(
          constraints.maxWidth,
          spacing: _tileSpacing,
        );
        final tileWidth = metrics.tileWidthFor(
          constraints.maxWidth,
          columns: perPage,
          spacing: _tileSpacing,
        );
        final pages = [
          for (var start = 0; start < ordered.length; start += perPage)
            ordered.sublist(
              start,
              math.min(start + perPage, ordered.length),
            ),
        ];

        return SizedBox(
          height: metrics.height,
          child: PageView.builder(
            itemCount: pages.length,
            itemBuilder: (context, index) => _badgePage(
              context,
              pages[index],
              tileWidth: tileWidth,
            ),
          ),
        );
      },
    );
  }

  /// A short last page keeps the tiles on the same column positions as a full
  /// one rather than spreading them out.
  Widget _badgePage(
    BuildContext context,
    List<Achievement> page, {
    required double tileWidth,
  }) {
    return Row(
      children: [
        for (var i = 0; i < page.length; i++) ...[
          if (i > 0) const SizedBox(width: _tileSpacing),
          SizedBox(
            width: tileWidth,
            child: _JourneyAchievementTile(
              achievement: page[i],
              locale: locale,
              onTap: () => showAchievementDetailSheet(
                context,
                page[i],
                locale,
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Every badge, in the order the strip pages through them: rewards waiting to
  /// be claimed, then what is underway, then what is already banked, then what
  /// has not been started. Within each group, claimable and claimed go newest
  /// first, in-progress goes closest-to-done first, and locked goes by smallest
  /// target since those are the next within reach.
  List<Achievement> _orderedItems(List<Achievement> items) {
    int newestFirst(Achievement a, Achievement b) {
      final aAt = a.unlockedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bAt = b.unlockedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bAt.compareTo(aAt);
    }

    // The four groups partition the list, so no badge can fall through the
    // gaps: unlocked splits on whether the reward is still waiting, and the
    // rest splits on whether there is any progress at all.
    final unclaimed = items.where((a) => a.isClaimable).toList()
      ..sort(newestFirst);
    final started = items
        .where((a) => !a.isUnlocked && a.progressFraction > 0)
        .toList()
      ..sort((a, b) => b.progressFraction.compareTo(a.progressFraction));
    final claimed = items.where((a) => a.isUnlocked && !a.isClaimable).toList()
      ..sort(newestFirst);
    final locked = items
        .where((a) => !a.isUnlocked && a.progressFraction <= 0)
        .toList()
      ..sort((a, b) => a.target.compareTo(b.target));

    return [...unclaimed, ...started, ...claimed, ...locked];
  }

  Widget _sectionHeader(
    BuildContext context,
    TextStyle Function({
      double? fontSize,
      FontWeight? fontWeight,
      Color? color,
      double? height,
    }) textStyle,
  ) {
    return Row(
      children: [
        Expanded(
          child: Text(
            ContentLocaleResolver.journeyProgressTitle(locale),
            style: textStyle(
              fontSize: 18,
              fontWeight: AppTheme.sectionHeaderWeight,
              color: AppTheme.h2Color,
            ),
          ),
        ),
        InkWell(
          onTap: () => context.push('/journey/achievements'),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ContentLocaleResolver.viewAllLabel(locale),
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.mutedGray,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _JourneyAchievementTile extends StatelessWidget {
  const _JourneyAchievementTile({
    required this.achievement,
    required this.locale,
    required this.onTap,
  });

  final Achievement achievement;
  final ContentLocale locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final title = en ? achievement.titleEn : achievement.titleTh;
    final metrics = AchievementTileMetrics.of(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AchievementBadge(
            achievement: achievement,
            size: AchievementTileMetrics.badgeSize,
            showRewardDot: true,
          ),
          SizedBox(
            height: metrics.titleHeight,
            child: Center(
              child: Text(
                title,
                maxLines: AchievementTileMetrics.titleMaxLines,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: AchievementTileMetrics.titleFontSize,
                  fontWeight: FontWeight.w600,
                  color: achievement.isUnlocked || achievement.progress > 0
                      ? AppColors.charcoal
                      : AppColors.mutedGray,
                  height: AchievementTileMetrics.lineHeight,
                ),
              ),
            ),
          ),
          const SizedBox(height: AchievementTileMetrics.gap),
          SizedBox(
            height: metrics.footerHeight,
            child: Center(
              child: achievement.isUnlocked
                  ? const Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: AppColors.mutedGray,
                    )
                  : Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${achievement.progress}',
                            style: textStyle(
                              fontSize: AchievementTileMetrics.footerFontSize,
                              fontWeight: FontWeight.w800,
                              height: AchievementTileMetrics.lineHeight,
                              color: achievement.progress > 0
                                  ? AchievementBadge.colorForCategory(
                                      achievement.category,
                                    )
                                  : AppColors.mutedGray,
                            ),
                          ),
                          TextSpan(
                            text: ' / ${achievement.target}',
                            style: textStyle(
                              fontSize: AchievementTileMetrics.footerFontSize,
                              fontWeight: FontWeight.w600,
                              height: AchievementTileMetrics.lineHeight,
                              color: AppColors.mutedGray,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
