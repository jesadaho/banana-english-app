import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/simulation_display.dart';
import '../../streak/domain/streak_motivation.dart';
import '../../mission_result/presentation/widgets/session_result_celebration_background.dart';
import '../../mission_result/presentation/widgets/session_result_confetti_header.dart';
import '../domain/basics_lessons.dart';
import '../domain/everyday_english_course.dart';
import '../domain/foundation_path.dart';
import '../domain/learn_chapters.dart';
import '../domain/lesson_briefings.dart';
import '../domain/pronunciation_course.dart';
import '../data/foundation_path_providers.dart';
import '../learn_navigation.dart';
import '../../ui_v2/domain/ui_v2_lesson_stats.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_celebration.dart';
import '../../ui_v2/presentation/ui_v2_lesson_result.dart';
import '../../ui_v2/presentation/ui_v2_rewards_screen.dart';
import '../../ui_v2/presentation/ui_v2_transitions.dart';
import 'widgets/foundation_map/path_tutorial.dart';
import 'widgets/basics_lesson_icon.dart';
import 'widgets/chapter_emoji_badge.dart';

class LearnLessonResultScreen extends ConsumerStatefulWidget {
  const LearnLessonResultScreen({
    super.key,
    required this.lessonId,
  });

  final String lessonId;

  @override
  ConsumerState<LearnLessonResultScreen> createState() =>
      _LearnLessonResultScreenState();
}

class _LearnLessonResultScreenState
    extends ConsumerState<LearnLessonResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _didEnsureSaved = false;
  Future<void>? _saveInFlight;
  bool _leaving = false;
  bool _celebrationDone = false;
  /// endSession finished (or failed), so the celebration stops waiting for rewards.
  bool _saveSettled = false;
  ProviderContainer? _container;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _container ??= ProviderScope.containerOf(context);
  }

  @override
  void initState() {
    super.initState();
    // Read before the first frame so "I already know this" never flashes the film.
    _celebrationDone = ref.read(pendingSkipLessonCelebrationProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_ensureLessonSaved());
      final skipCelebration = ref.read(pendingSkipLessonCelebrationProvider);
      if (skipCelebration) {
        ref.read(pendingSkipLessonCelebrationProvider.notifier).state = false;
      }
      final useV2 = uiV2LessonApplies(
        version: ref.read(uiVersionProvider),
        lessonId: widget.lessonId,
        path: uiV2OwningPath(
          widget.lessonId,
          foundation: ref.read(foundationV2PathProvider).valueOrNull,
          adventure: ref.read(adventureA2PathProvider).valueOrNull,
        ),
      );
      // The v2 celebration film already has its own sound.
      if (skipCelebration && useV2) {
        unawaited(_playResultDingOnce());
      } else if (!useV2) {
        unawaited(_playBgmOnce());
      }
    });
  }

  Future<void> _playBgmOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;

    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(
        AssetSource('audio/intro_result_bgm.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('Lesson result BGM failed: $e');
    }
  }

  /// v2 stats page: a 1 s two-note ding as the score lands.
  Future<void> _playResultDingOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(AssetSource('audio/lesson_result_ding.wav'));
    } catch (e) {
      debugPrint('Lesson result ding failed: $e');
    }
  }

  @override
  void dispose() {
    unawaited(_bgmPlayer.dispose());
    super.dispose();
  }

  ProviderContainer get _providers =>
      _container ?? ProviderScope.containerOf(context);

  void _clearPendingLessonSession() {
    final container = _container;
    if (container == null) return;
    container.read(pendingLessonRewardsProvider.notifier).state = null;
    container.read(pendingLessonSessionIdProvider.notifier).state = null;
    container.read(pendingSkipLessonCelebrationProvider.notifier).state = false;
  }

  /// Shares the save started in [initState] instead of starting a second one:
  /// a CTA tapped while that save is still running sees no rewards yet, and
  /// used to fire another endSession (which re-syncs achievements server-side)
  /// before the screen would move.
  Future<void> _ensureLessonSaved() {
    if (!mounted) return Future<void>.value();

    final container = _providers;
    if (_didEnsureSaved &&
        container.read(pendingLessonRewardsProvider) != null) {
      return Future<void>.value();
    }
    return _saveInFlight ??= _saveLesson(container);
  }

  Future<void> _saveLesson(ProviderContainer container) async {
    _didEnsureSaved = true;

    final sessionId = container.read(pendingLessonSessionIdProvider);
    if (sessionId == null) {
      container.invalidate(lessonProgressProvider);
      container.invalidate(lessonQuoteProvider);
      return;
    }

    // Badges from an earlier lesson must not show on this one's rewards page.
    container.read(pendingLessonBadgesProvider.notifier).state = const [];
    // Always hit end once on result entry so completion is persisted even if
    // chat-room endSession timed out or never applied rewards.
    try {
      final result = await container
          .read(sessionRepositoryProvider)
          .endSession(sessionId)
          .timeout(const Duration(seconds: 15));
      // After we have navigated away these rewards belong to no screen.
      if (result.lessonRewards != null && mounted) {
        container.read(pendingLessonRewardsProvider.notifier).state =
            result.lessonRewards;
      }
      if (mounted) {
        container.read(pendingLessonBadgesProvider.notifier).state =
            result.newAchievements;
      }
    } catch (_) {
      // Still refresh progress below.
    }
    if (mounted && !_saveSettled) setState(() => _saveSettled = true);

    container.invalidate(userProfileProvider);
    container.invalidate(streakProvider);
    container.invalidate(lessonProgressProvider);
    container.invalidate(lessonQuoteProvider);
    container.invalidate(achievementsProvider);
    container.invalidate(learningStatsProvider);
    await refreshLearnPathsIn(container);
    // Warm the next screen's data without holding the CTA behind it.
    unawaited(
      container
          .read(lessonProgressProvider.future)
          .then<void>((_) {}, onError: (_) {}),
    );
  }

  /// Never let a slow save hold the screen: the work keeps running in the
  /// background and the learner moves on.
  Future<void> _awaitSaveBeforeLeaving() async {
    if (!mounted) return;
    setState(() => _leaving = true);
    await _ensureLessonSaved().timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
    if (mounted) setState(() => _leaving = false);
  }

  Future<void> _goToLearn() async {
    if (_leaving) return;
    await _awaitSaveBeforeLeaving();
    if (!mounted) return;

    final rewards = ref.read(pendingLessonRewardsProvider);
    final sessionId = ref.read(pendingLessonSessionIdProvider);
    if (rewards != null) markLearnPathNodeCompleted(widget.lessonId);
    if (activeLearnPathFor(widget.lessonId) != null) {
      await persistPathTutorialFinished(ref.read(sharedPreferencesProvider));
      if (!mounted) return;
      ref.read(pathTutorialShouldShowProvider.notifier).state = false;
    }

    // Same streak gate as "continue" — otherwise completion/streak feels unsaved.
    if (shouldShowStreakScreen(rewards) && sessionId != null) {
      ref.read(pendingStreakRewardsProvider.notifier).state = rewards;
      ref.read(pendingStreakReturnRouteProvider.notifier).state =
          _viaRewards('/train');
      _clearPendingLessonSession();
      context.go('/streak/$sessionId');
      return;
    }

    _clearPendingLessonSession();
    if (_viaRewards('/train') == lessonRewardsRoute) {
      context.go(lessonRewardsRoute);
      return;
    }
    returnToTrainTab(context);
  }

  /// v2 lessons that unlocked badges stop at the rewards page first (after
  /// Streak when that shows), then go on to [returnRoute].
  String _viaRewards(String returnRoute) {
    final useV2 = uiV2LessonApplies(
      version: ref.read(uiVersionProvider),
      lessonId: widget.lessonId,
      path: uiV2OwningPath(
        widget.lessonId,
        foundation: ref.read(foundationV2PathProvider).valueOrNull,
        adventure: ref.read(adventureA2PathProvider).valueOrNull,
      ),
    );
    if (!useV2 || ref.read(pendingLessonBadgesProvider).isEmpty) {
      return returnRoute;
    }
    ref.read(pendingRewardsReturnRouteProvider.notifier).state = returnRoute;
    return lessonRewardsRoute;
  }

  Future<void> _continueLearning(BasicsLesson? next) async {
    if (_leaving) return;
    await _awaitSaveBeforeLeaving();
    if (!mounted) return;

    final rewards = ref.read(pendingLessonRewardsProvider);
    final sessionId = ref.read(pendingLessonSessionIdProvider);
    // Finished (incl. "I already know this"): the map must not wait for the
    // path cache, or Back from the next intro resumes on a Section 1 leftover.
    if (rewards != null) markLearnPathNodeCompleted(widget.lessonId);
    final onFoundation =
        activeLearnPathFor(widget.lessonId)?.nodeByContentId(widget.lessonId) !=
            null;
    final chapterRoute = onFoundation
        ? '/train'
        : LearnChapters.chapterRoute(
            LearnChapters.chapterIdForLesson(widget.lessonId),
          );
    final nextRoute = next != null ? learnPathRouteForId(next.id) : null;
    final returnRoute = nextRoute ?? chapterRoute;

    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.continueLearningClicked,
      {
        AnalyticsParams.from: widget.lessonId,
        AnalyticsParams.to: next?.id ?? '',
      },
    );
    if (next != null) {
      ref.read(lessonSessionTrackerProvider).setPendingFrom(widget.lessonId);
    }
    if (onFoundation) {
      await persistPathTutorialFinished(ref.read(sharedPreferencesProvider));
      ref.read(pathTutorialShouldShowProvider.notifier).state = false;
    }

    final afterResult = _viaRewards(returnRoute);
    if (shouldShowStreakScreen(rewards) && sessionId != null) {
      ref.read(pendingStreakRewardsProvider.notifier).state = rewards;
      ref.read(pendingStreakReturnRouteProvider.notifier).state = afterResult;
      _clearPendingLessonSession();
      context.go('/streak/$sessionId');
      return;
    }

    _clearPendingLessonSession();
    if (afterResult == lessonRewardsRoute) {
      context.go(lessonRewardsRoute);
      return;
    }
    if (nextRoute != null) {
      goLearnPathRoute(context, nextRoute);
      return;
    }
    if (onFoundation) {
      returnToTrainTab(context);
      return;
    }
    goLearnChapterForLesson(context, widget.lessonId);
  }

  Future<void> _startRelatedMission(String simulationId) async {
    if (_leaving) return;
    await _awaitSaveBeforeLeaving();
    if (!mounted) return;

    final rewards = ref.read(pendingLessonRewardsProvider);
    final sessionId = ref.read(pendingLessonSessionIdProvider);
    final returnRoute = '/mission/$simulationId';

    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.missionStarted,
      {
        AnalyticsParams.from: widget.lessonId,
        AnalyticsParams.missionId: simulationId,
      },
    );

    final afterResult = _viaRewards(returnRoute);
    if (shouldShowStreakScreen(rewards) && sessionId != null) {
      ref.read(pendingStreakRewardsProvider.notifier).state = rewards;
      ref.read(pendingStreakReturnRouteProvider.notifier).state = afterResult;
      _clearPendingLessonSession();
      context.go('/streak/$sessionId');
      return;
    }

    _clearPendingLessonSession();
    context.go(afterResult);
  }

  Future<void> _learnAgain() async {
    if (_leaving) return;
    await _awaitSaveBeforeLeaving();
    if (!mounted) return;

    // Same as mission/emoji retry: go straight back into the lesson.
    // Streak (if any) still surfaces the next time they leave via continue.
    _clearPendingLessonSession();
    context.go('/learn/lesson/${widget.lessonId}');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    // Keep the session-wide path pointer fresh so Continue opens the next
    // Section 2 node instead of a stale Section 1 leftover.
    ref.watch(foundationV2PathProvider);
    ref.watch(adventureA2PathProvider);
    final briefing = LessonBriefings.byId(widget.lessonId);
    final progress = ref.watch(lessonProgressProvider).valueOrNull;
    final current =
        LearnChapters.lessonById(widget.lessonId, progress: progress);
    final next =
        LearnChapters.nextInChapter(widget.lessonId, progress: progress);
    final rewards = ref.watch(pendingLessonRewardsProvider);
    final hasRewards =
        rewards != null && (rewards.xpEarned > 0 || rewards.seedsEarned > 0);

    if (briefing == null && current == null) {
      return Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    ContentLocaleResolver.learnComingSoonLabel(locale),
                    textAlign: TextAlign.center,
                    style: (ContentLocaleResolver.isEnglish(locale)
                        ? AppTheme.latin
                        : AppTheme.thai)(
                      fontSize: 16,
                      color: AppColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: _goToLearn,
                      child: Text(
                        ContentLocaleResolver.learnBackToLearnLabel(
                          locale,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // final phrases = briefing?.targetPhrases ?? const <String>[];
    final emoji = briefing?.emoji ?? current?.emoji ?? '👋';
    final relatedMissionId =
        EverydayEnglishCourse.itemById(widget.lessonId)?.relatedMissionId;
    final path = uiV2OwningPath(
      widget.lessonId,
      foundation: ref.watch(foundationV2PathProvider).valueOrNull,
      adventure: ref.watch(adventureA2PathProvider).valueOrNull,
    );
    final useV2 = uiV2LessonApplies(
      version: ref.watch(uiVersionProvider),
      lessonId: widget.lessonId,
      path: path,
    );

    if (useV2) {
      final stats = ref.watch(uiV2LessonStatsProvider);
      final node = path?.nodeByContentId(widget.lessonId);
      final chapter = node == null ? null : path?.chapterForNode(node.id);
      final chapterLessons = chapter?.items
              .where((item) => item.type == FoundationNodeType.lesson)
              .toList() ??
          const [];
      final milestone = chapterLessons.isNotEmpty &&
          node != null &&
          chapterLessons.last.id == node.id;
      final castTurn = chapter == null || node == null
          ? 0
          : chapter.items.indexWhere((item) => item.id == node.id);
      final Widget v2Page;
      if (!_celebrationDone) {
        v2Page = Scaffold(
          key: const ValueKey('ui_v2_celebration_page'),
          backgroundColor: const Color(0xFF1A2740),
          body: UiV2Celebration(
            locale: locale,
            level: uiV2CelebrationLevel(
              chapterLessonMilestone: milestone,
              accuracyPercent: stats?.accuracyPercent,
            ),
            rewards: rewards,
            rewardsSettled: _saveSettled,
            castTurn: castTurn < 0 ? 0 : castTurn,
            onContinue: () {
              setState(() => _celebrationDone = true);
              // The film already had music; the stats page gets one short ding.
              unawaited(_playResultDingOnce());
            },
          ),
        );
      } else {
        v2Page = Scaffold(
        key: const ValueKey('ui_v2_result_page'),
        backgroundColor: const Color(0xFFFFFCF8),
        body: UiV2LessonResultBody(
          locale: locale,
          lessonTitle:
              LearnChapters.lessonTitleFor(widget.lessonId, ContentLocale.en),
          stats: stats?.lessonId == widget.lessonId ? stats : null,
          hasNext: next != null,
          leaving: _leaving,
          onReplay: _learnAgain,
          onContinue: () => _continueLearning(next),
          onHome: _goToLearn,
        ),
      );
      }
      // Celebration fades through into the result page.
      return AnimatedSwitcher(
        duration: UiV2Motion.pageIn,
        transitionBuilder: (child, animation) =>
            uiV2FadeThrough(context, animation, child),
        child: v2Page,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SessionResultCelebrationBackground(),
          Positioned.fill(
            child: _LessonResultEntrance(
              header: SessionResultConfettiHeader(
                title: ContentLocaleResolver.learnLessonCompleteRibbon(locale),
                sessionLabel: LearnChapters.lessonTitleFor(
                  widget.lessonId,
                  locale,
                ),
                sessionEmoji: emoji,
                locale: locale,
              ),
              card: (rewardT) => _LessonResultMainCard(
                child: Column(
                  children: [
                    if (hasRewards)
                      ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: rewardT,
                          child: Opacity(
                            opacity: rewardT,
                            child: Column(
                              children: [
                                _LessonRewardsCard(
                                  locale: locale,
                                  rewards: rewards,
                                  reveal: rewardT,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    _PraiseCard(locale: locale),
                    if (relatedMissionId != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _RecommendedMissionSection(
                        missionId: relatedMissionId,
                        locale: locale,
                        leaving: _leaving,
                        onTap: () => _startRelatedMission(relatedMissionId),
                      ),
                    ],
                    if (next != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _NextLessonSection(
                        lesson: next,
                        locale: locale,
                        onTap: _leaving ? () {} : () => _continueLearning(next),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    _LearnAgainButton(
                      locale: locale,
                      leaving: _leaving,
                      onPressed: _learnAgain,
                    ),
                  ],
                ),
              ),
              bottom: _LessonResultBottomSheet(
                locale: locale,
                leaving: _leaving,
                next: next,
                onContinue: () => _continueLearning(next),
                onBackToLearn: _goToLearn,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Same entrance as the minigame result: spotlight, header pop, gold flash,
/// card slide, reward count-up, then the bottom actions.
class _LessonResultEntrance extends StatefulWidget {
  const _LessonResultEntrance({
    required this.header,
    required this.card,
    required this.bottom,
  });

  final Widget header;
  final Widget Function(double rewardT) card;
  final Widget bottom;

  @override
  State<_LessonResultEntrance> createState() => _LessonResultEntranceState();
}

class _LessonSpark {
  const _LessonSpark(this.alignment, this.size, this.degrees, this.color);

  final Alignment alignment;
  final double size;
  final double degrees;
  final Color color;
}

class _LessonResultEntranceState extends State<_LessonResultEntrance>
    with SingleTickerProviderStateMixin {
  static const _totalMs = 1150.0;
  static const _sparks = [
    _LessonSpark(Alignment(-0.86, -0.15), 16, 12, Color(0xFFFFC107)),
    _LessonSpark(Alignment(0.84, -0.55), 12, -14, Color(0xFFFFF4C4)),
    _LessonSpark(Alignment(-0.68, 0.72), 11, 10, Color(0xFFFFE082)),
    _LessonSpark(Alignment(0.78, 0.58), 14, -12, Color(0xFFFFC107)),
    _LessonSpark(Alignment(0.02, -0.92), 10, 15, Color(0xFFFFF8E1)),
  ];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );
  var _started = false;
  var _impacted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      AppHaptics.success();
    } else {
      _controller.addListener(_maybeImpact);
      _controller.forward();
    }
  }

  void _maybeImpact() {
    if (!mounted || _impacted || _window(200, 580) < 0.62) return;
    _impacted = true;
    AppHaptics.success();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _headerScale() {
    final t = _window(200, 580);
    if (t < 0.58) {
      return _lerp(
          0.7, 1.08, Curves.easeOut.transform((t / 0.58).clamp(0.0, 1.0)));
    }
    return _lerp(
      1.08,
      1,
      Curves.easeInOut.transform(((t - 0.58) / 0.42).clamp(0.0, 1.0)),
    );
  }

  /// Short white/gold flash as the page appears, same as a Perfect minigame.
  double _flash() {
    final t = _window(40, 150);
    if (t <= 0 || t >= 1) return 0;
    return t < 0.4 ? t / 0.4 : (1 - t) / 0.6;
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// 0–1 progress of the [startMs]–[endMs] window.
  double _window(double startMs, double endMs) {
    final t = _controller.value;
    final start = startMs / _totalMs;
    final end = endMs / _totalMs;
    if (t <= start) return 0;
    if (t >= end) return 1;
    return (t - start) / (end - start);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final spotlight = Curves.easeOut.transform(_window(0, 200));
        final headerFade = Curves.easeOut.transform(_window(200, 420));
        final cardT = Curves.easeOut.transform(_window(520, 820));
        final rewardT = Curves.easeOut.transform(_window(880, 1150));
        final actions = Curves.easeOut.transform(_window(980, 1150));
        final flash = _flash();
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -1.05),
                      radius: 1.15,
                      colors: [
                        Colors.white.withValues(alpha: 0.62 * spotlight),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          _header(headerFade),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.sm,
                              AppSpacing.md,
                              AppSpacing.md,
                            ),
                            child: Opacity(
                              opacity: cardT,
                              child: Transform.translate(
                                offset: Offset(0, (1 - cardT) * 26),
                                child: widget.card(rewardT),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                      ),
                    ),
                  ),
                ),
                IgnorePointer(
                  ignoring: actions < 0.6,
                  child: Opacity(
                    opacity: actions,
                    child: widget.bottom,
                  ),
                ),
              ],
            ),
            if (flash > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color:
                        const Color(0xFFFFF4CC).withValues(alpha: 0.8 * flash),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _header(double fade) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Opacity(
          opacity: fade,
          child: Transform.scale(
            scale: _headerScale(),
            child: widget.header,
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              children: [
                for (var i = 0; i < _sparks.length; i++) _sparkle(i),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sparkle(int index) {
    final start = 340.0 + index * 55;
    final t = _window(start, start + 170);
    if (t <= 0) return const SizedBox.shrink();
    final spark = _sparks[index];
    final scale = t < 0.55
        ? _lerp(0, 1.14, Curves.easeOut.transform((t / 0.55).clamp(0.0, 1.0)))
        : _lerp(1.14, 1,
            Curves.easeIn.transform(((t - 0.55) / 0.45).clamp(0.0, 1.0)));
    final degrees = t < 0.5
        ? _lerp(0, spark.degrees, t / 0.5)
        : _lerp(spark.degrees, 0, (t - 0.5) / 0.5);
    return Align(
      alignment: spark.alignment,
      child: Opacity(
        opacity: (t / 0.25).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: degrees * math.pi / 180,
          child: Transform.scale(
            scale: scale,
            child: Icon(
              index.isEven ? Icons.star_rounded : Icons.auto_awesome,
              size: spark.size,
              color: spark.color,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sticky bottom CTAs — primary next / home (mission + preview live in content).
class _LessonResultBottomSheet extends StatelessWidget {
  const _LessonResultBottomSheet({
    required this.locale,
    required this.leaving,
    required this.next,
    required this.onContinue,
    required this.onBackToLearn,
  });

  final ContentLocale locale;
  final bool leaving;
  final BasicsLesson? next;
  final VoidCallback onContinue;
  final VoidCallback onBackToLearn;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm + bottomInset,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: next != null
                ? ContentLocaleResolver.learnContinueLearningCta(locale)
                : ContentLocaleResolver.learnContinueAnywayCta(locale),
            enabled: !leaving,
            onPressed: onContinue,
          ),
          const SizedBox(height: AppSpacing.xs),
          _BackToLearnButton(
            locale: locale,
            leaving: leaving,
            onPressed: onBackToLearn,
          ),
        ],
      ),
    );
  }
}

class _BackToLearnButton extends StatelessWidget {
  const _BackToLearnButton({
    required this.locale,
    required this.leaving,
    required this.onPressed,
  });

  final ContentLocale locale;
  final bool leaving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return SizedBox(
      width: double.infinity,
      height: 44,
      child: TextButton(
        onPressed: leaving ? null : onPressed,
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          ContentLocaleResolver.learnBackToLearnLabel(locale),
          style: textStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal.withValues(alpha: leaving ? 0.4 : 0.85),
          ),
        ),
      ),
    );
  }
}

class _LearnAgainButton extends StatelessWidget {
  const _LearnAgainButton({
    required this.locale,
    required this.leaving,
    required this.onPressed,
  });

  final ContentLocale locale;
  final bool leaving;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        onPressed: leaving ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.charcoal,
          backgroundColor: AppColors.white,
          side: const BorderSide(color: AppColors.cardBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: leaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.charcoal,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.refresh_rounded, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    ContentLocaleResolver.learnAgainCta(locale),
                    style: textStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _LessonResultMainCard extends StatelessWidget {
  const _LessonResultMainCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _LessonRewardsCard extends StatelessWidget {
  const _LessonRewardsCard({
    required this.locale,
    required this.rewards,
    this.reveal = 1,
  });

  final ContentLocale locale;
  final SessionRewardSummary rewards;

  /// 0–1 count-up, same as the minigame rewards row.
  final double reveal;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final seedLabel = 'Gems';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            if (rewards.xpEarned > 0)
              Expanded(
                child: _LessonRewardMetric(
                  icon: Image.asset(
                    'assets/images/home/xp_icon.webp',
                    width: 34,
                    height: 34,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.star_rounded,
                      color: AppColors.landingYellow,
                      size: 34,
                    ),
                  ),
                  amount: '+${(rewards.xpEarned * reveal).round()}',
                  label: 'XP',
                ),
              ),
            if (rewards.xpEarned > 0 && rewards.seedsEarned > 0)
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppColors.cardBorder,
              ),
            if (rewards.seedsEarned > 0)
              Expanded(
                child: _LessonRewardMetric(
                  icon: Image.asset(
                    'assets/images/home/gem_icon.webp',
                    width: 34,
                    height: 34,
                    errorBuilder: (_, __, ___) => const Text(
                      '💎',
                      style: TextStyle(fontSize: 30),
                    ),
                  ),
                  amount: '+${(rewards.seedsEarned * reveal).round()}',
                  label: seedLabel,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LessonRewardMetric extends StatelessWidget {
  const _LessonRewardMetric({
    required this.icon,
    required this.amount,
    required this.label,
  });

  final Widget icon;
  final String amount;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        icon,
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              amount,
              style: AppTheme.latin(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.landingBrown,
                height: 1.1,
              ),
            ),
            Text(
              label,
              style: AppTheme.latin(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
                height: 1.2,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LessonSummarySection extends StatelessWidget {
  const _LessonSummarySection({
    required this.locale,
    required this.phrases,
  });

  final ContentLocale locale;
  final List<String> phrases;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Hidden for now — keep phrase list only.
        // Row with learnTodayYouLearnedLabel ("วันนี้คุณเรียนรู้") was here.
        _PhraseNotebookList(phrases: phrases),
      ],
    );
  }
}

class _PhraseNotebookList extends StatelessWidget {
  const _PhraseNotebookList({required this.phrases});

  final List<String> phrases;

  static const _notebookBg = Color(0xFFFFF6DC);
  static const _lineColor = Color(0xFFE8DDB8);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _notebookBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _lineColor.withValues(alpha: 0.65)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _NotebookLinesPainter(
                color: _lineColor.withValues(alpha: 0.55),
                lineSpacing: 44,
              ),
            ),
          ),
          Column(
            children: [
              for (var i = 0; i < phrases.length; i++)
                _PhraseResultRow(
                  phrase: phrases[i],
                  showDivider: i < phrases.length - 1,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotebookLinesPainter extends CustomPainter {
  const _NotebookLinesPainter({
    required this.color,
    required this.lineSpacing,
  });

  final Color color;
  final double lineSpacing;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    const dashWidth = 6.0;
    const dashSpace = 5.0;

    for (var y = lineSpacing; y < size.height; y += lineSpacing) {
      var startX = 0.0;
      while (startX < size.width) {
        final endX = (startX + dashWidth).clamp(0.0, size.width);
        canvas.drawLine(Offset(startX, y), Offset(endX, y), paint);
        startX += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NotebookLinesPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.lineSpacing != lineSpacing;
}

class _PhraseResultRow extends StatelessWidget {
  const _PhraseResultRow({
    required this.phrase,
    this.showDivider = false,
  });

  final String phrase;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: const Color(0xFFE8DDB8).withValues(alpha: 0.45),
                ),
              ),
            )
          : null,
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: AppColors.accentGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 14,
              color: AppColors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              phrase,
              style: AppTheme.latin(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.charcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PraiseCard extends StatelessWidget {
  const _PraiseCard({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.unlockedChapterBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.unlockedChapterBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.star_rounded,
            size: 22,
            color: AppColors.scoreYellow,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ContentLocaleResolver.learnLessonPraiseTitle(locale),
                  style: textStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  ContentLocaleResolver.learnLessonPraiseBody(locale),
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                    color: AppColors.mutedGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendedMissionSection extends StatelessWidget {
  const _RecommendedMissionSection({
    required this.missionId,
    required this.locale,
    required this.leaving,
    required this.onTap,
  });

  final String missionId;
  final ContentLocale locale;
  final bool leaving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final simulation = SimulationBriefings.simulationFor(missionId);
    final briefing = simulation?.withBriefing;
    final title = briefing?.missionTitleFor(locale) ?? missionId;
    final minutes = briefing != null
        ? ContentLocaleResolver.learnMinutes(
            briefing.estimatedMinutes,
            locale,
          )
        : null;
    final bannerAsset = briefing?.bannerAsset;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ContentLocaleResolver.learnRecommendedMissionLabel(locale),
          style: textStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedGray,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: leaving ? null : onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  if (bannerAsset != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        bannerAsset,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _MissionThumbFallback(
                          emoji: briefing?.bannerEmoji ?? '🎯',
                        ),
                      ),
                    )
                  else
                    _MissionThumbFallback(
                      emoji: briefing?.bannerEmoji ?? '🎯',
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.charcoal,
                          ),
                        ),
                        if (minutes != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: AppColors.mutedGray,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                minutes,
                                style: textStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.mutedGray,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.mutedGray,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MissionThumbFallback extends StatelessWidget {
  const _MissionThumbFallback({required this.emoji});

  final String emoji;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFFFFECBA),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: AppTheme.emoji(32)),
    );
  }
}

class _NextLessonSection extends StatelessWidget {
  const _NextLessonSection({
    required this.lesson,
    required this.locale,
    required this.onTap,
  });

  final BasicsLesson lesson;
  final ContentLocale locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final titleEn = LearnChapters.lessonTitleFor(lesson.id, ContentLocale.en);
    final titleTh = LearnChapters.lessonTitleFor(lesson.id, ContentLocale.th);
    // Avoid flashing raw node ids when catalog lookup misses.
    final safeTitleEn = titleEn == lesson.id && lesson.title.isNotEmpty
        ? lesson.title
        : titleEn;
    final safeTitleTh = titleTh == lesson.id && lesson.title.isNotEmpty
        ? lesson.title
        : titleTh;
    final minutes = ContentLocaleResolver.learnMinutes(
      lesson.estimatedMinutes,
      locale,
    );
    final pronChapter = PronunciationCourse.chapterForLesson(lesson.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ContentLocaleResolver.learnNextLessonLabel(locale),
          style: textStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedGray,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  if (pronChapter != null)
                    ChapterIconBadge(
                      style: ChapterIcons.forPronunciation(pronChapter.id),
                      size: 56,
                    )
                  else
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFECBA),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: BasicsLessonIcon(lesson: lesson, size: 40),
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          safeTitleEn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.latin(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.charcoal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          safeTitleTh,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.thai(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.mutedGray,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: AppColors.mutedGray,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              minutes,
                              style: textStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.mutedGray,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.mutedGray,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
