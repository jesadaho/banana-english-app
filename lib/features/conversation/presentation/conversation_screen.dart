import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../live_talk/data/live_talk_repository.dart';
import '../../live_talk/domain/live_talk_room.dart';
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
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../../learn/presentation/widgets/free_talk_banner.dart';
import '../../daily_speak/presentation/widgets/daily_speak_banner.dart';
import '../../live_talk/presentation/live_talk_section.dart';
import '../../main_shell/presentation/main_tab_currency.dart';
import 'widgets/conversation_scenario_tile.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../subscription/subscription_access.dart';

class _ScenarioRow {
  const _ScenarioRow({
    required this.simulation,
    required this.categoryId,
    required this.isCompleted,
  });

  final SimulationConfig simulation;
  final String categoryId;
  final bool isCompleted;
}

class _CategoryOption {
  const _CategoryOption({required this.id, required this.label});

  final String id;
  final String label;
}

/// Main-shell Conversation tab (Mission V2): Free Talk + flat scenario list.
class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key});

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  static const _allCategory = 'all';
  static const _foundationCategory = 'foundation';
  static const _businessCategory = 'business';
  static const _gridSpacing = 12.0;

  String? _selectedCategoryId;

  List<_ScenarioRow> _flatten({
    required List<Series> seriesList,
    required List<SimulationConfig> simulations,
    FoundationPath? path,
  }) {
    final byId = {
      for (final sim in simulations) sim.simulationId: sim,
    };
    final seen = <String>{};
    final rows = <_ScenarioRow>[];

    void add(
      SimulationConfig simulation,
      String categoryId, {
      required bool isCompleted,
    }) {
      if (!seen.add(simulation.simulationId)) return;
      rows.add(
        _ScenarioRow(
          simulation: simulation,
          categoryId: categoryId,
          isCompleted: isCompleted,
        ),
      );
    }

    if (path != null) {
      for (final node in path.flatNodes) {
        if (node.type != FoundationNodeType.mission) continue;
        if (node.comingSoon) continue;
        final simulationId = node.simulationId;
        if (simulationId == null || simulationId.isEmpty) continue;
        final simulation =
            byId[simulationId] ?? _simulationFromFoundationNode(node);
        add(
          simulation,
          _foundationCategory,
          isCompleted: path.progress.doneNodeIds.contains(node.id),
        );
      }
    } else {
      for (final simulation in simulations) {
        if (simulation.simulationId.startsWith('foundation_')) {
          add(simulation, _foundationCategory, isCompleted: false);
        }
      }
    }

    for (final series in SeriesDisplay.normalizeCatalogOrder(seriesList)) {
      for (final mission in series.missions) {
        final simulation = byId[mission.simulationId];
        if (simulation == null) continue;
        add(
          simulation,
          series.seriesId,
          isCompleted: mission.isCompleted,
        );
      }
    }
    return rows;
  }

  SimulationConfig _simulationFromFoundationNode(FoundationPathNode node) {
    return SimulationConfig(
      simulationId: node.simulationId!,
      title: node.titleEn,
      missionNumber: 0,
      missionTitleTh: node.titleTh,
      scenarioTh: node.titleTh,
      goalsTh: const [],
      difficulty: 'easy',
      estimatedMinutes: node.estimatedMinutes ?? 3,
      bananaCost: 1,
      systemInstruction: '',
      successCriteria: const [],
      maxTurns: 8,
    );
  }

  Future<void> _onScenarioTap(
    BuildContext context,
    WidgetRef ref, {
    required SimulationConfig simulation,
  }) async {
    final profile = ref.read(homeProfileProvider);
    if (!canAffordBananas(ref, profile.bananaBalance, simulation.bananaCost)) {
      if (!context.mounted) return;
      unawaited(showOutOfBananasSheet(context, cost: simulation.bananaCost));
      return;
    }

    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.missionCardClicked,
      {
        AnalyticsParams.missionId: simulation.simulationId,
        AnalyticsParams.from: 'conversation_tab',
      },
    );

    final isFirstDailyOfDay = !profile.dailyUsedToday;
    if (!context.mounted) return;
    context.push(
      '/mission/${simulation.simulationId}?daily=${isFirstDailyOfDay ? 1 : 0}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final profile = ref.watch(homeProfileProvider);
    final seriesAsync = ref.watch(seriesProvider);
    final simulationsAsync = ref.watch(simulationsProvider);
    final pathAsync = ref.watch(foundationV2PathProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final showSpeakToday =
        (ref.watch(featureFlagsProvider).valueOrNull?.dailySpeakEnabled ??
                true) &&
            ref.watch(dailySpeakBannerVisibleProvider);

    return ColoredBox(
      color: AppColors.creamBackground,
      child: SafeArea(
        child: RefreshIndicator(
          color: AppColors.bananaYellow,
          onRefresh: () async {
            ref.invalidate(seriesProvider);
            ref.invalidate(simulationsProvider);
            ref.invalidate(foundationV2PathProvider);
            ref.invalidate(liveTalkRoomsProvider);
            await Future.wait([
              ref
                  .read(liveTalkRoomsProvider.future)
                  .catchError((_) => <LiveTalkRoom>[]),
              ref.read(seriesProvider.future).catchError((_) => <Series>[]),
              ref
                  .read(simulationsProvider.future)
                  .catchError((_) => <SimulationConfig>[]),
              ref.read(foundationV2PathProvider.future).catchError(
                    (_) => const FoundationPath(
                      pathId: 'foundation_v2',
                      version: 0,
                      chapters: [],
                      progress: FoundationPathProgress(
                        completedNodeIds: {},
                        currentNodeId: null,
                        completedCount: 0,
                        totalCount: 0,
                      ),
                    ),
                  ),
            ]);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: AppPageHeaderMetrics.pagePaddingOf(context)
                    .copyWith(bottom: 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppPageHeader.title(
                        locale: locale,
                        title: ContentLocaleResolver.navConversation(locale),
                        subtitle: ContentLocaleResolver.missionSubtitle(locale),
                        bananaBalance: profile.bananaBalance,
                        bananaSeedBalance: profile.bananaSeedBalance,
                        subscription: ref.watch(effectiveSubscriptionProvider),
                        onBananaTap: () => openMainTabBananaSheet(context),
                        onSeedTap: () => openMainTabSeedSheet(context),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      FreeTalkBanner(
                        locale: locale,
                        onStart: () {
                          ref.read(analyticsServiceProvider).log(
                            AnalyticsEvents.freeTalkCardClicked,
                            {AnalyticsParams.from: 'conversation'},
                          );
                          context.push('/learn/free-talk');
                        },
                      ),
                      if (showSpeakToday) ...[
                        const SizedBox(height: AppSpacing.lg),
                        SpeakTodayCard(
                          locale: locale,
                          onStart: () => context.push('/daily-speak'),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      const LiveTalkSection(),
                      Text(
                        ContentLocaleResolver.conversationScenariosSectionTitle(
                          locale,
                        ),
                        style: textStyle(
                          fontSize: 18,
                          fontWeight: AppTheme.sectionHeaderWeight,
                          color: AppTheme.h2Color,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),
              ..._scenarioSlivers(
                context,
                ref,
                locale: locale,
                textStyle: textStyle,
                seriesAsync: seriesAsync,
                simulationsAsync: simulationsAsync,
                path: pathAsync.valueOrNull,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _scenarioSlivers(
    BuildContext context,
    WidgetRef ref, {
    required ContentLocale locale,
    required TextStyle Function({
      double? fontSize,
      FontWeight? fontWeight,
      Color? color,
      double? height,
    }) textStyle,
    required AsyncValue<List<Series>> seriesAsync,
    required AsyncValue<List<SimulationConfig>> simulationsAsync,
    required FoundationPath? path,
  }) {
    final padding = EdgeInsets.fromLTRB(
      AppPageHeaderMetrics.horizontalPaddingOf(context),
      0,
      AppPageHeaderMetrics.horizontalPaddingOf(context),
      AppSpacing.xxl,
    );

    Widget box(Widget child) {
      return SliverPadding(
        padding: padding,
        sliver: SliverToBoxAdapter(child: child),
      );
    }

    return seriesAsync.when(
      loading: () => [
        box(
          const Column(
            children: [
              LoadingShimmer(height: 88),
              SizedBox(height: AppSpacing.md),
              LoadingShimmer(height: 88),
              SizedBox(height: AppSpacing.md),
              LoadingShimmer(height: 88),
            ],
          ),
        ),
      ],
      error: (error, _) => [
        box(
          FlatCard(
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
                    ref.invalidate(foundationV2PathProvider);
                  },
                  child: Text(ContentLocaleResolver.retryLabel(locale)),
                ),
              ],
            ),
          ),
        ),
      ],
      data: (seriesList) {
        return simulationsAsync.when(
          loading: () => [box(const LoadingShimmer(height: 88))],
          error: (error, _) => [
            box(
              FlatCard(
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
            ),
          ],
          data: (simulations) {
            final rows = _flatten(
              seriesList: seriesList,
              simulations: simulations,
              path: path,
            );
            if (rows.isEmpty) {
              return [
                box(
                  Text(
                    ContentLocaleResolver.noMissionsInSeries(locale),
                    style: textStyle(
                      fontSize: 15,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ),
              ];
            }

            final categories = _categoriesFor(
              rows: rows,
              seriesList: seriesList,
              locale: locale,
            );
            final selectedId =
                categories.any((c) => c.id == _selectedCategoryId)
                    ? _selectedCategoryId!
                    : categories.first.id;
            final visible = selectedId == _allCategory
                ? rows
                    .where((row) => row.categoryId != _foundationCategory)
                    .toList()
                : rows.where((row) => row.categoryId == selectedId).toList();

            return [
              SliverPadding(
                padding: padding.copyWith(bottom: 12),
                sliver: SliverToBoxAdapter(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < categories.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _CategoryPill(
                            label: categories[i].label,
                            selected: categories[i].id == selectedId,
                            english: ContentLocaleResolver.isEnglish(locale),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _selectedCategoryId = categories[i].id,
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              if (selectedId == _businessCategory)
                _practiceEmptySliver(
                  context,
                  locale: locale,
                  textStyle: textStyle,
                )
              else if (visible.isEmpty)
                box(
                  Text(
                    ContentLocaleResolver.noMissionsInSeries(locale),
                    style: textStyle(
                      fontSize: 15,
                      color: AppColors.mutedGray,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: padding,
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _scenarioColumns(padding, context),
                      mainAxisSpacing: _gridSpacing,
                      crossAxisSpacing: _gridSpacing,
                      mainAxisExtent: _scenarioTileExtent(padding, context),
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final row = visible[index];
                        return ConversationScenarioTile(
                          simulation: row.simulation,
                          locale: locale,
                          isCompleted: row.isCompleted,
                          onTap: () => _onScenarioTap(
                            context,
                            ref,
                            simulation: row.simulation,
                          ),
                        );
                      },
                      childCount: visible.length,
                    ),
                  ),
                ),
            ];
          },
        );
      },
    );
  }

  Widget _practiceEmptySliver(
    BuildContext context, {
    required ContentLocale locale,
    required TextStyle Function({
      double? fontSize,
      FontWeight? fontWeight,
      Color? color,
      double? height,
    }) textStyle,
  }) {
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppPageHeaderMetrics.horizontalPaddingOf(context),
        0,
        AppPageHeaderMetrics.horizontalPaddingOf(context),
        AppSpacing.xxl,
      ),
      sliver: SliverToBoxAdapter(
        child: FlatCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.creamBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.forum_outlined,
                  size: 30,
                  color: AppColors.mutedGray,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                ContentLocaleResolver.conversationPracticeEmptyTitle(locale),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                ContentLocaleResolver.conversationPracticeEmptyBody(locale),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 14,
                  color: AppColors.mutedGray,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_CategoryOption> _categoriesFor({
    required List<_ScenarioRow> rows,
    required List<Series> seriesList,
    required ContentLocale locale,
  }) {
    final present = {for (final row in rows) row.categoryId};
    return [
      if (present.contains(_foundationCategory))
        _CategoryOption(
          id: _foundationCategory,
          label: ContentLocaleResolver.conversationCategoryFoundation(locale),
        ),
      _CategoryOption(
        id: _allCategory,
        label: ContentLocaleResolver.conversationCategoryAll(locale),
      ),
      for (final series in SeriesDisplay.normalizeCatalogOrder(seriesList))
        if (present.contains(series.seriesId))
          _CategoryOption(
            id: series.seriesId,
            label: SeriesDisplay.titleFor(series, locale),
          ),
      _CategoryOption(
        id: _businessCategory,
        label: ContentLocaleResolver.learnCourseTabLabel(
          'business_english',
          locale,
        ),
      ),
    ];
  }

  int _scenarioColumns(EdgeInsets padding, BuildContext context) {
    final available = MediaQuery.sizeOf(context).width - padding.horizontal;
    return available >= 520 ? 3 : 2;
  }

  double _scenarioTileExtent(EdgeInsets padding, BuildContext context) {
    final columns = _scenarioColumns(padding, context);
    final available = MediaQuery.sizeOf(context).width - padding.horizontal;
    final cellWidth = (available - _gridSpacing * (columns - 1)) / columns;
    final imageHeight = cellWidth / ConversationScenarioTile.imageAspectRatio;
    return imageHeight + ConversationScenarioTile.titleBlockHeightOf(context);
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.english,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool english;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Material(
      color: selected ? AppColors.landingBrown : AppColors.white,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected ? AppColors.landingBrown : AppColors.cardBorder,
            ),
          ),
          child: Text(
            label,
            style: textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.white : AppColors.headingBrown,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}
