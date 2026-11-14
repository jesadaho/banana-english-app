import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/simulation_display.dart';
import '../../home/domain/series_display.dart';
import '../../journey/presentation/widgets/activity_list_tile.dart';
import '../../journey/presentation/widgets/star_rating.dart';

final seriesMissionsProvider = FutureProvider.family<
    ({Series series, List<SimulationConfig> simulations}),
    String>((ref, seriesId) async {
  final series = await ref.watch(seriesByIdProvider(seriesId).future);
  final allSimulations = await ref.watch(simulationsProvider.future);

  final simulations = <SimulationConfig>[
    for (final mission in series.missions)
      if (allSimulations.any((s) => s.simulationId == mission.simulationId))
        allSimulations.firstWhere(
          (s) => s.simulationId == mission.simulationId,
        ),
  ];

  return (series: series, simulations: simulations);
});

final seriesActivityTotalsProvider =
    FutureProvider.family<({int xp, int seeds}), String>((ref, seriesId) async {
  final series = await ref.watch(seriesByIdProvider(seriesId).future);
  final repo = ref.watch(activityRepositoryProvider);
  var xp = 0;
  var seeds = 0;
  for (final mission in series.missions) {
    if (!mission.isCompleted) continue;
    final page = await repo.getActivity(
      limit: 1,
      simulationId: mission.simulationId,
    );
    if (page.items.isNotEmpty) {
      xp += page.items.first.xpEarned;
      seeds += page.items.first.seedsEarned;
    } else {
      xp += 50;
      seeds += 25;
    }
  }
  if (xp == 0 && series.isCompleted) {
    return (xp: 150, seeds: 75);
  }
  return (xp: xp, seeds: seeds);
});

class SeriesMissionListScreen extends ConsumerWidget {
  const SeriesMissionListScreen({super.key, required this.seriesId});

  final String seriesId;

  SeriesMissionState _missionState(
      Series series, SeriesMissionProgress mission) {
    if (mission.isCompleted) return SeriesMissionState.completed;
    if (!series.isUnlocked) return SeriesMissionState.locked;
    return SeriesMissionState.current;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(seriesMissionsProvider(seriesId));
    final locale = ref.watch(contentLocaleProvider);
    final seriesListAsync = ref.watch(seriesProvider);

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: dataAsync.when(
          data: (data) {
            final series = data.series;
            final nextSeries = seriesListAsync.valueOrNull
                ?.where((s) => s.order == series.order + 1)
                .firstOrNull;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ChapterAppBar(
                  title: SeriesDisplay.titleFor(series, locale),
                  onBack: () => context.pop(),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    children: [
                      _ChapterHeaderCard(
                        series: series,
                        locale: locale,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        ContentLocaleResolver.missionsInChapter(locale),
                        style: (ContentLocaleResolver.isEnglish(locale)
                            ? AppTheme.latin
                            : AppTheme.thai)(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.landingBrown,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (var i = 0; i < data.simulations.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        _ChapterMissionCard(
                          simulation: data.simulations[i],
                          mission: series.missions[i],
                          state: _missionState(series, series.missions[i]),
                          stepNumber: series.missions[i].order,
                          locale: locale,
                          onTap: () => _onMissionTap(
                            context,
                            ref,
                            series: series,
                            simulation: data.simulations[i],
                            mission: series.missions[i],
                          ),
                        ),
                      ],
                      if (series.isCompleted) ...[
                        const SizedBox(height: AppSpacing.xl),
                        _ChapterCompleteFooter(
                          series: series,
                          nextSeries: nextSeries,
                          locale: locale,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                LoadingShimmer(height: 48),
                SizedBox(height: AppSpacing.lg),
                LoadingShimmer(height: 200),
                SizedBox(height: AppSpacing.md),
                LoadingShimmer(height: 100),
              ],
            ),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'โหลดซีรีส์ไม่สำเร็จ: $error',
                    textAlign: TextAlign.center,
                    style: AppTheme.thai(
                      fontSize: 15,
                      color: AppColors.mutedGray,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    label: 'กลับหน้าแรก',
                    onPressed: () => context.go('/missions'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onMissionTap(
    BuildContext context,
    WidgetRef ref, {
    required Series series,
    required SimulationConfig simulation,
    required SeriesMissionProgress mission,
  }) async {
    final state = _missionState(series, mission);
    if (state == SeriesMissionState.locked) return;

    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.categorySelected,
      {
        AnalyticsParams.missionId: simulation.simulationId,
        AnalyticsParams.category: series.seriesId,
      },
    );
    // Completed missions can be replayed from chapter details.
    context.push('/mission/${simulation.simulationId}');
  }
}

enum SeriesMissionState { completed, current, locked }

class _ChapterAppBar extends StatelessWidget {
  const _ChapterAppBar({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.charcoal,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.thai(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.landingBrown,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _ChapterHeaderCard extends ConsumerWidget {
  const _ChapterHeaderCard({
    required this.series,
    required this.locale,
  });

  final Series series;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewardsAsync =
        ref.watch(seriesActivityTotalsProvider(series.seriesId));
    final progress = series.totalMissions <= 0
        ? 0.0
        : (series.completedMissions / series.totalMissions).clamp(0.0, 1.0);
    final isCompleted = series.isCompleted;
    final isEnglish = ContentLocaleResolver.isEnglish(locale);
    final primaryTitle = SeriesDisplay.titleFor(series, locale);
    final secondaryTitle = isEnglish ? series.titleTh : series.titleEn;
    final showSecondaryTitle = secondaryTitle.trim().isNotEmpty &&
        secondaryTitle.trim() != primaryTitle.trim();
    final primaryTitleStyle = isEnglish ? AppTheme.latin : AppTheme.thai;
    final secondaryTitleStyle = isEnglish ? AppTheme.thai : AppTheme.latin;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.journeyProfileCard,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        ContentLocaleResolver.chapterTag(
                          series.order + 1,
                          locale,
                        ),
                        style: (isEnglish ? AppTheme.latin : AppTheme.thai)(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.landingBrown,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      primaryTitle,
                      style: primaryTitleStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                      ),
                    ),
                    if (showSecondaryTitle) ...[
                      const SizedBox(height: 4),
                      Text(
                        secondaryTitle,
                        style: secondaryTitleStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedGray,
                        ),
                      ),
                    ],
                    if (series.subtitleTh.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        series.subtitleTh,
                        style: AppTheme.thai(
                          fontSize: 13,
                          color: AppColors.mutedGray,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: SeriesDisplay.iconBackgroundFor(series.coverImage),
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.all(10),
                child: Image.asset(
                  SeriesDisplay.coverAssetFor(series.coverImage),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      Text('📚', style: AppTheme.emoji(28)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.missionsCompleted(
                    series.completedMissions,
                    series.totalMissions,
                    locale,
                  ),
                  style: (isEnglish ? AppTheme.latin : AppTheme.thai)(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFFF3C4),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_rounded
                          : Icons.schedule_rounded,
                      size: 12,
                      color: isCompleted
                          ? AppColors.accentGreen
                          : const Color(0xFFC79100),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isCompleted
                          ? ContentLocaleResolver.chapterStatusCompleted(locale)
                          : ContentLocaleResolver.chapterStatusInProgress(
                              locale),
                      style: (isEnglish ? AppTheme.latin : AppTheme.thai)(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isCompleted
                            ? AppColors.accentGreen
                            : const Color(0xFFC79100),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.skillTrack,
              valueColor: AlwaysStoppedAnimation(
                isCompleted ? AppColors.accentGreen : AppColors.journeyProgress,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            ContentLocaleResolver.chapterRewardLabel(locale),
            style: (isEnglish ? AppTheme.latin : AppTheme.thai)(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          rewardsAsync.when(
            data: (r) => Row(
              children: [
                _RewardPill(label: '+${r.xp} XP'),
                const SizedBox(width: AppSpacing.sm),
                _RewardPill(
                  label: '+${r.seeds}',
                  iconAsset: 'assets/images/home/gem_icon.webp',
                ),
              ],
            ),
            loading: () => const LoadingShimmer(height: 32, width: 200),
            error: (_, __) => const Row(
              children: [
                _RewardPill(label: '+150 XP'),
                SizedBox(width: AppSpacing.sm),
                _RewardPill(
                  label: '+75',
                  iconAsset: 'assets/images/home/gem_icon.webp',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardPill extends StatelessWidget {
  const _RewardPill({required this.label, this.iconAsset});

  final String label;
  final String? iconAsset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTheme.latin(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.accentGreen,
            ),
          ),
          if (iconAsset != null) ...[
            const SizedBox(width: 4),
            Image.asset(
              iconAsset!,
              width: 14,
              height: 14,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChapterMissionCard extends ConsumerWidget {
  const _ChapterMissionCard({
    required this.simulation,
    required this.mission,
    required this.state,
    required this.stepNumber,
    required this.locale,
    required this.onTap,
  });

  final SimulationConfig simulation;
  final SeriesMissionProgress mission;
  final SeriesMissionState state;
  final int stepNumber;
  final ContentLocale locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync =
        ref.watch(latestActivityBySimulationProvider(simulation.simulationId));
    final isLocked = state == SeriesMissionState.locked;
    final isCompleted = state == SeriesMissionState.completed;
    final briefing = simulation.withBriefing;
    final isEnglish = ContentLocaleResolver.isEnglish(locale);
    final primaryTitle = simulation.missionTitleFor(locale);
    final secondaryTitle = isEnglish
        ? briefing.displayMissionTitle
        : briefing.displayEnglishMissionTitle;
    final showSecondaryTitle = secondaryTitle.trim().isNotEmpty &&
        secondaryTitle.trim() != primaryTitle.trim();
    final primaryTitleStyle = isEnglish ? AppTheme.latin : AppTheme.thai;
    final secondaryTitleStyle = isEnglish ? AppTheme.thai : AppTheme.latin;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: isLocked ? null : onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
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
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.accentGreen
                      : AppColors.journeyProgress,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$stepNumber',
                  style: AppTheme.latin(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.landingCream,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: briefing.bannerAsset != null
                    ? Image.asset(
                        briefing.bannerAsset!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            briefing.bannerEmoji,
                            style: AppTheme.emoji(20),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          briefing.bannerEmoji,
                          style: AppTheme.emoji(20),
                        ),
                      ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      primaryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: primaryTitleStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.landingBrown,
                      ),
                    ),
                    if (showSecondaryTitle) ...[
                      const SizedBox(height: 2),
                      Text(
                        secondaryTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: secondaryTitleStyle(
                          fontSize: 12,
                          color: AppColors.mutedGray,
                        ),
                      ),
                    ],
                    if (isCompleted)
                      activityAsync.when(
                        data: (activity) {
                          if (activity == null || !activity.hasDetails) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    StarRating(
                                      rating: activity.starRating,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${activity.overallScore}%',
                                      style: AppTheme.latin(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.landingBrown,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${ContentLocaleResolver.activityCompletedLabel(locale)}  •  ${activityRelativeDayLabel(activity.completedAt, locale)}  •  +${activity.xpEarned} XP',
                                  style: AppTheme.thai(
                                    fontSize: 11,
                                    color: AppColors.mutedGray,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedGray.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterCompleteFooter extends StatelessWidget {
  const _ChapterCompleteFooter({
    required this.series,
    required this.nextSeries,
    required this.locale,
  });

  final Series series;
  final Series? nextSeries;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: const LinearProgressIndicator(
                  value: 1,
                  minHeight: 8,
                  backgroundColor: AppColors.skillTrack,
                  valueColor: AlwaysStoppedAnimation(AppColors.accentGreen),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                ContentLocaleResolver.chapterCompleteMessage(locale),
                textAlign: TextAlign.center,
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accentGreen,
                ),
              ),
            ],
          ),
        ),
        if (nextSeries != null) ...[
          const SizedBox(height: AppSpacing.md),
          Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => context.push('/series/${nextSeries!.seriesId}'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ContentLocaleResolver.tryNextChapter(locale),
                            style: AppTheme.thai(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mutedGray,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            SeriesDisplay.titleFor(nextSeries!, locale),
                            style: AppTheme.thai(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.landingBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: AppColors.bananaYellow,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.landingBrown,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
