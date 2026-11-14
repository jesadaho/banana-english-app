import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../home/domain/series_display.dart';
import '../../home/presentation/widgets/continue_learning_card.dart';
import '../../home/presentation/widgets/locked_next_series_card.dart';
import '../../home/presentation/widgets/series_chapter_header_badge.dart';
import '../../journey/presentation/widgets/journey_chapter_card.dart';
import '../../learn/presentation/widgets/free_talk_banner.dart';
import '../../main_shell/presentation/main_tab_currency.dart';
import '../../subscription/subscription_access.dart';

/// Legacy Mission tab (V1). Kept for comparison at `/missions-v1`.
class MissionScreenV1 extends ConsumerStatefulWidget {
  const MissionScreenV1({super.key});

  @override
  ConsumerState<MissionScreenV1> createState() => _MissionScreenV1State();
}

class _MissionScreenV1State extends ConsumerState<MissionScreenV1> {
  Future<void> _startMission(SimulationConfig simulation) async {
    final profile = ref.read(homeProfileProvider);
    if (!canAffordBananas(ref, profile.bananaBalance, simulation.bananaCost)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ContentLocaleResolver.notEnoughBananasSnack(
              ref.read(contentLocaleProvider),
            ),
          ),
        ),
      );
      return;
    }

    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.missionCardClicked,
      {
        AnalyticsParams.missionId: simulation.simulationId,
        AnalyticsParams.from: 'mission_tab',
      },
    );

    final isFirstDailyOfDay = !profile.dailyUsedToday;
    if (!mounted) return;
    context.push(
      '/mission/${simulation.simulationId}?daily=${isFirstDailyOfDay ? 1 : 0}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final seriesAsync = ref.watch(seriesProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return ColoredBox(
      color: AppColors.creamBackground,
      child: SafeArea(
        child: RefreshIndicator(
          color: AppColors.bananaYellow,
          onRefresh: () async {
            ref.invalidate(seriesProvider);
            ref.invalidate(simulationsProvider);
            await Future.wait([
              ref.read(seriesProvider.future).catchError((_) => <Series>[]),
              ref
                  .read(simulationsProvider.future)
                  .catchError((_) => <SimulationConfig>[]),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppPageHeaderMetrics.pagePaddingWithBottomExtraOf(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPageHeader.title(
                  locale: locale,
                  title: ContentLocaleResolver.navMission(locale),
                  bananaBalance: profile.bananaBalance,
                  bananaSeedBalance: profile.bananaSeedBalance,
                  subscription: ref.watch(effectiveSubscriptionProvider),
                  onBananaTap: () => openMainTabBananaSheet(context),
                  onSeedTap: () => openMainTabSeedSheet(context),
                ),
                const SizedBox(height: AppSpacing.lg),
                seriesAsync.when(
                  loading: () => const Column(
                    children: [
                      LoadingShimmer(height: 330),
                      SizedBox(height: AppSpacing.md),
                      LoadingShimmer(height: 100),
                      SizedBox(height: AppSpacing.md),
                      LoadingShimmer(height: 100),
                    ],
                  ),
                  error: (error, _) => FlatCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ContentLocaleResolver.seriesLoadFailed(error, locale),
                          textAlign: TextAlign.center,
                          style: textStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.charcoal,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: () {
                            ref.invalidate(seriesProvider);
                            ref.invalidate(simulationsProvider);
                          },
                          child: Text(
                            ContentLocaleResolver.retryLabel(locale),
                          ),
                        ),
                      ],
                    ),
                  ),
                  data: (seriesList) {
                    if (seriesList.isEmpty) {
                      return Text(
                        ContentLocaleResolver.noSeriesAvailable(locale),
                        style: textStyle(
                          fontSize: 15,
                          color: AppColors.mutedGray,
                        ),
                      );
                    }

                    final recommended = SeriesDisplay.activeSeries(seriesList);
                    if (recommended == null) {
                      return Text(
                        SeriesDisplay.allSeriesCompleted(seriesList)
                            ? ContentLocaleResolver.allSeriesCompleted(locale)
                            : ContentLocaleResolver.seriesProgressLoadFailed(
                                locale,
                              ),
                        style: textStyle(
                          fontSize: 15,
                          color: AppColors.mutedGray,
                        ),
                      );
                    }

                    final selectedId = ref.watch(homeFeaturedSeriesIdProvider);
                    final selectedSeries = selectedId == null
                        ? null
                        : seriesList
                            .where(
                              (s) => s.seriesId == selectedId && s.isUnlocked,
                            )
                            .firstOrNull;
                    final featuredSeries = selectedSeries ?? recommended;
                    final nextChapter = SeriesDisplay.nextChapterAfter(
                      seriesList,
                      featuredSeries,
                    );
                    final previousSeries = nextChapter != null
                        ? SeriesDisplay.previousSeries(
                            seriesList,
                            nextChapter,
                          )
                        : null;

                    return _MissionBody(
                      seriesList: seriesList,
                      featuredSeries: featuredSeries,
                      nextChapter: nextChapter,
                      previousSeriesTitle: previousSeries == null
                          ? ''
                          : SeriesDisplay.titleFor(previousSeries, locale),
                      bananaBalance: profile.bananaBalance,
                      onStartMission: _startMission,
                      midSection: FreeTalkBanner(
                        locale: locale,
                        onStart: () {
                          ref.read(analyticsServiceProvider).log(
                            AnalyticsEvents.freeTalkCardClicked,
                            {AnalyticsParams.from: 'mission'},
                          );
                          context.push('/learn/free-talk');
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissionBody extends ConsumerStatefulWidget {
  const _MissionBody({
    required this.seriesList,
    required this.featuredSeries,
    required this.nextChapter,
    required this.previousSeriesTitle,
    required this.bananaBalance,
    required this.onStartMission,
    this.midSection,
  });

  final List<Series> seriesList;
  final Series featuredSeries;
  final Series? nextChapter;
  final String previousSeriesTitle;
  final int bananaBalance;
  final void Function(SimulationConfig simulation) onStartMission;
  final Widget? midSection;

  @override
  ConsumerState<_MissionBody> createState() => _MissionBodyState();
}

class _MissionBodyState extends ConsumerState<_MissionBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _switch;
  final AudioPlayer _sfxPlayer = AudioPlayer();
  Series? _outgoing;
  Series? _incoming;
  bool _isSwitching = false;

  @override
  void initState() {
    super.initState();
    _switch = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _switch.addStatusListener((status) {
      if (status == AnimationStatus.completed && _incoming != null) {
        if (!mounted) return;
        final id = _incoming!.seriesId;
        ref.read(homeFeaturedSeriesIdProvider.notifier).select(id);
        setState(() {
          _isSwitching = false;
          _outgoing = null;
          _incoming = null;
        });
        _switch.value = 0;
      }
    });
  }

  @override
  void dispose() {
    unawaited(_sfxPlayer.dispose());
    _switch.dispose();
    super.dispose();
  }

  Future<void> _playChapterSwitchSfx() async {
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.setReleaseMode(ReleaseMode.release);
      await _sfxPlayer.play(
        AssetSource('audio/chapter_switch.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('Chapter switch SFX failed: $e');
    }
  }

  Future<void> _startChapterSwitch(Series toSeries) async {
    if (_isSwitching) return;
    unawaited(_playChapterSwitchSfx());
    setState(() {
      _isSwitching = true;
      _outgoing = widget.featuredSeries;
      _incoming = toSeries;
    });
    await _switch.forward(from: 0);
  }

  List<SimulationConfig> _missionsFor(
    Series series,
    List<SimulationConfig> all,
  ) {
    final result = <SimulationConfig>[];
    for (final mission in series.missions) {
      for (final sim in all) {
        if (sim.simulationId == mission.simulationId) {
          result.add(sim);
          break;
        }
      }
    }
    return result;
  }

  int _initialIndex(Series series, List<SimulationConfig> sims) {
    final missionId = SeriesDisplay.effectiveCurrentSimulationId(series);
    if (missionId == null) return 0;
    final index = sims.indexWhere((s) => s.simulationId == missionId);
    return index < 0 ? 0 : index;
  }

  double _map(double start, double end, double t) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    final simulationsAsync = ref.watch(simulationsProvider);
    final sortedChapters = List<Series>.from(widget.seriesList)
      ..sort((a, b) => a.order.compareTo(b.order));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        simulationsAsync.when(
          loading: () => const LoadingShimmer(height: 330),
          error: (error, _) => FlatCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ContentLocaleResolver.missionLoadFailed(error, locale),
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.charcoal,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () {
                    ref.invalidate(simulationsProvider);
                    ref.invalidate(seriesProvider);
                  },
                  child: Text(ContentLocaleResolver.retryLabel(locale)),
                ),
              ],
            ),
          ),
          data: (allSimulations) =>
              _buildHeroAndNext(context, allSimulations, textStyle),
        ),
        if (widget.midSection != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            ContentLocaleResolver.freeTalkCoverTitle(locale),
            style: textStyle(
              fontSize: 17,
              fontWeight: AppTheme.sectionHeaderWeight,
              color: AppTheme.h2Color,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          widget.midSection!,
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          ContentLocaleResolver.missionChaptersSectionTitle(locale),
          style: textStyle(
            fontSize: 18,
            fontWeight: AppTheme.sectionHeaderWeight,
            color: AppTheme.h2Color,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < sortedChapters.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          JourneyChapterCard(
            series: sortedChapters[i],
            locale: locale,
            onTap: () {
              ref.read(analyticsServiceProvider).log(
                AnalyticsEvents.categoryOpened,
                {
                  AnalyticsParams.chapterId: sortedChapters[i].seriesId,
                  AnalyticsParams.from: 'mission_tab',
                },
              );
              context.push('/series/${sortedChapters[i].seriesId}');
            },
          ),
        ],
      ],
    );
  }

  Widget _buildHeroAndNext(
    BuildContext context,
    List<SimulationConfig> allSimulations,
    TextStyle Function({
      double? fontSize,
      FontWeight? fontWeight,
      Color? color,
      double? height,
    }) textStyle,
  ) {
    final locale = ref.watch(contentLocaleProvider);
    final featured =
        _isSwitching && _outgoing != null ? _outgoing! : widget.featuredSeries;
    final featuredSims = _missionsFor(featured, allSimulations);
    final missionId = SeriesDisplay.effectiveCurrentSimulationId(
      widget.featuredSeries,
    );

    if (missionId == null && !_isSwitching) {
      return Text(
        ContentLocaleResolver.noNextMissionInSeries(locale),
        style: textStyle(fontSize: 15, color: AppColors.mutedGray),
      );
    }

    if (featuredSims.isEmpty && !_isSwitching) {
      return Text(
        ContentLocaleResolver.noMissionsInSeries(locale),
        style: textStyle(fontSize: 15, color: AppColors.mutedGray),
      );
    }

    final nextChapter = widget.nextChapter;
    final canSelectNext =
        nextChapter != null && nextChapter.isUnlocked && !_isSwitching;

    return AnimatedBuilder(
      animation: _switch,
      builder: (context, _) {
        final t = _switch.value;
        final focusT = _map(0.18, 0.40, t);
        final transformT = _map(0.40, 0.56, t);
        final bottomT = _map(0.78, 1.0, t);

        final outgoingOpacity = _isSwitching
            ? (1.0 - (focusT * 0.1)).clamp(0.0, 1.0) * (1.0 - transformT)
            : 1.0;
        final outgoingScale = _isSwitching ? (1.0 - focusT * 0.02) : 1.0;
        final incomingOpacity = _isSwitching ? transformT : 0.0;
        final lift = _isSwitching ? -8.0 * focusT : 0.0;
        final unlockedOpacity =
            _isSwitching ? (1.0 - bottomT).clamp(0.0, 1.0) : 1.0;

        final afterSeries = _incoming ?? widget.featuredSeries;
        final afterNext =
            SeriesDisplay.nextChapterAfter(widget.seriesList, afterSeries);
        final afterPrev = afterNext != null
            ? SeriesDisplay.previousSeries(widget.seriesList, afterNext)
            : null;

        final showNextChapter =
            (nextChapter != null && nextChapter.isUnlocked) ||
                (_isSwitching && afterNext != null && afterNext.isUnlocked);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    ContentLocaleResolver.homeTodaysMissionLabel(locale),
                    style: textStyle(
                      fontSize: 17,
                      fontWeight: AppTheme.sectionHeaderWeight,
                      color: AppTheme.h2Color,
                    ),
                  ),
                ),
                SeriesChapterHeaderBadge(
                  series: featured,
                  locale: locale,
                  onTap: () => context.push('/series/${featured.seriesId}'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 330,
              child: Stack(
                children: [
                  if (featuredSims.isNotEmpty)
                    Opacity(
                      opacity: outgoingOpacity.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: outgoingScale,
                        alignment: Alignment.center,
                        child: ContinueLearningCard(
                          key: ValueKey('hero-out-${featured.seriesId}'),
                          series: featured,
                          simulations: featuredSims,
                          bananaBalance: widget.bananaBalance,
                          initialIndex: _initialIndex(featured, featuredSims),
                          onStart: widget.onStartMission,
                        ),
                      ),
                    ),
                  if (_isSwitching && _incoming != null) ...[
                    Builder(
                      builder: (context) {
                        final incomingSims =
                            _missionsFor(_incoming!, allSimulations);
                        if (incomingSims.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Opacity(
                          opacity: incomingOpacity.clamp(0.0, 1.0),
                          child: ContinueLearningCard(
                            key: ValueKey('hero-in-${_incoming!.seriesId}'),
                            series: _incoming!,
                            simulations: incomingSims,
                            bananaBalance: widget.bananaBalance,
                            initialIndex:
                                _initialIndex(_incoming!, incomingSims),
                            onStart: widget.onStartMission,
                            switchProgress: _switch,
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (showNextChapter) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                ContentLocaleResolver.nextChapterLabel(locale),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.h2Color,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Stack(
                alignment: Alignment.topCenter,
                children: [
                  if (nextChapter != null && nextChapter.isUnlocked)
                    IgnorePointer(
                      ignoring: _isSwitching,
                      child: LockedNextSeriesCard(
                        series: nextChapter,
                        previousSeriesTitle: widget.previousSeriesTitle,
                        liftOffset: lift,
                        opacity: _isSwitching ? unlockedOpacity : 1,
                        onSelectChapter: canSelectNext
                            ? () => _startChapterSwitch(nextChapter)
                            : null,
                      ),
                    ),
                  if (_isSwitching && afterNext != null && afterNext.isUnlocked)
                    Opacity(
                      opacity: bottomT,
                      child: LockedNextSeriesCard(
                        series: afterNext,
                        previousSeriesTitle: afterPrev == null
                            ? ''
                            : SeriesDisplay.titleFor(afterPrev, locale),
                      ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
