import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import 'widgets/activity_list_tile.dart';
import 'widgets/learning_stats_section.dart';
import 'widgets/me_sub_page_header.dart';

/// "สถิติและประวัติการเรียน" — opens from Me. The same two sections that
/// used to sit at the bottom of the Growth page, moved here unchanged.
class MeStatsScreen extends ConsumerWidget {
  const MeStatsScreen({super.key});

  static const route = '/me/stats';

  static String title(ContentLocale locale) =>
      ContentLocaleResolver.isEnglish(locale)
          ? 'Stats & history'
          : 'สถิติและประวัติการเรียน';

  static Future<void> _settle(Future<Object?> f) async {
    try {
      await f;
    } catch (_) {
      // The section shows its own retry.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: Column(
          children: [
            MeSubPageHeader(title: title(locale)),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.bananaYellow,
                onRefresh: () async {
                  ref.invalidate(learningStatsProvider);
                  ref.invalidate(recentActivityProvider);
                  await Future.wait([
                    _settle(ref.read(learningStatsProvider.future)),
                    _settle(ref.read(recentActivityProvider.future)),
                  ]);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  children: [
                    LearningStatsSection(locale: locale),
                    RecentActivitySection(locale: locale),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RecentActivitySection extends ConsumerWidget {
  const RecentActivitySection({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync = ref.watch(recentActivityProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return activityAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(context, textStyle),
          const SizedBox(height: AppSpacing.md),
          const LoadingShimmer(height: 80),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      error: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(context, textStyle),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: () => ref.invalidate(recentActivityProvider),
            child: Text(ContentLocaleResolver.retryLabel(locale)),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionHeader(context, textStyle),
            const SizedBox(height: AppSpacing.xs),
            for (final item in items.take(3))
              _ActivityRow(
                item: item,
                locale: locale,
                onTap: item.hasDetails
                    ? () => context.push(
                          '/journey/mission-details/${item.sessionId}',
                        )
                    : null,
              ),
            const SizedBox(height: AppSpacing.xl),
          ],
        );
      },
    );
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
            ContentLocaleResolver.recentActivityTitle(locale),
            style: textStyle(
              fontSize: 18,
              fontWeight: AppTheme.sectionHeaderWeight,
              color: AppTheme.h2Color,
            ),
          ),
        ),
        InkWell(
          onTap: () => context.push('/journey/activity'),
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

/// Design 02: plain row — yellow icon tile, title, "วันนี้ · series",
/// "+30 XP" on the right, hairline divider under each row.
class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item, required this.locale, this.onTap});

  final ActivityItem item;
  final ContentLocale locale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final category = activityCategoryFor(item, locale);
    final sub = [
      activityRelativeDayLabel(item.completedAt, locale),
      if (category.isNotEmpty) category,
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFEEE7DE))),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3C4),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 21,
                color: Color(0xFF9F8537),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activityTitleFor(item, locale),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.landingBrown,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.thai(
                      fontSize: 12,
                      color: const Color(0xFFA49889),
                    ),
                  ),
                ],
              ),
            ),
            if (item.xpEarned > 0) ...[
              const SizedBox(width: 8),
              Text(
                '+${item.xpEarned} XP',
                style: AppTheme.latin(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF67A368),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
