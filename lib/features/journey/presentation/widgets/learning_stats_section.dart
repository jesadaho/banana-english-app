import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../domain/entities/entities.dart';

class LearningStatsSection extends ConsumerWidget {
  const LearningStatsSection({super.key, required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(learningStatsProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return async.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(textStyle),
          const SizedBox(height: AppSpacing.md),
          const LoadingShimmer(height: 96),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      error: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(textStyle),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: () => ref.invalidate(learningStatsProvider),
            child: Text(ContentLocaleResolver.retryLabel(locale)),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      data: (stats) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(textStyle),
          const SizedBox(height: AppSpacing.md),
          _LearningStatsCard(stats: stats, locale: locale),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    TextStyle Function({
      double? fontSize,
      FontWeight? fontWeight,
      Color? color,
      double? height,
    }) textStyle,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            ContentLocaleResolver.learningStatsTitle(locale),
            style: textStyle(
              fontSize: 18,
              fontWeight: AppTheme.sectionHeaderWeight,
              color: AppTheme.h2Color,
            ),
          ),
        ),
        Text(
          ContentLocaleResolver.isEnglish(locale) ? 'All time' : 'สะสมทั้งหมด',
          style: textStyle(fontSize: 12, color: AppColors.mutedGray),
        ),
      ],
    );
  }
}

/// Design 02: 2 × 2 grid of small white cards — icon chip on the left,
/// big number with its label underneath.
class _LearningStatsCard extends StatelessWidget {
  const _LearningStatsCard({
    required this.stats,
    required this.locale,
  });

  final LearningStats stats;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final cells = [
      _StatCell(
        icon: Icons.menu_book_outlined,
        iconBackground: AppColors.statsLessonsIconBg,
        iconColor: AppColors.statsLessonsIconFg,
        label: en ? 'Lessons done' : 'บทที่เรียนจบ',
        value: '${stats.lessonsCompleted}',
        locale: locale,
      ),
      _StatCell(
        icon: Icons.mic_none_rounded,
        iconBackground: AppColors.statsSentencesIconBg,
        iconColor: AppColors.statsSentencesIconFg,
        label: en ? 'Sentences spoken' : 'ประโยคที่พูด',
        value: '${stats.sentencesSpoken}',
        locale: locale,
      ),
      _StatCell(
        icon: Icons.headphones_outlined,
        iconBackground: AppColors.statsMinutesIconBg,
        iconColor: AppColors.statsMinutesIconFg,
        label: en ? 'Minutes practised' : 'นาทีที่ฝึก',
        value: '${stats.minutesPracticed}',
        locale: locale,
      ),
      _StatCell(
        icon: Icons.local_fire_department_outlined,
        iconBackground: AppColors.statsStreakIconBg,
        iconColor: AppColors.statsStreakIconFg,
        label: en ? 'Best streak (days)' : 'วันต่อเนื่องสูงสุด',
        value: '${stats.longestStreakDays}',
        locale: locale,
      ),
    ];
    Widget row(int a) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cells[a]),
              const SizedBox(width: 12),
              Expanded(child: cells[a + 1]),
            ],
          ),
        );
    return Column(
      children: [row(0), const SizedBox(height: 12), row(2)],
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.locale,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String label;
  final String value;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Semantics(
      container: true,
      label: '$value $label',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      maxLines: 1,
                      style: AppTheme.latin(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF9A8E7E),
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
