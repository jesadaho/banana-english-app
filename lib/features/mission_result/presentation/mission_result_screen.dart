import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/session_routing.dart';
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
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../../learn/learn_navigation.dart';
import 'widgets/conversation_review_section.dart';
import 'widgets/key_takeaways_card.dart';
import 'widgets/overall_feedback_section.dart';
import 'widgets/session_feedback_category_cards.dart';
import 'widgets/session_new_badges_section.dart';
import 'widgets/session_result_celebration_background.dart';
import 'widgets/session_result_confetti_header.dart';
import 'widgets/session_result_keep_going_button.dart';
import 'widgets/session_rewards_section.dart';
import 'widgets/session_score_ring.dart';
import 'widgets/speaking_skills_radar.dart';
import '../domain/practice_words.dart';
import 'widgets/view_conversation_tile.dart';

/// Final Interview (interactive scenario) results reuse this screen.
bool isInteractiveScenarioResult(MissionResult result) {
  final id = result.simulationId ?? result.topicId;
  if (id.isEmpty) return false;
  final path = activeLearnPathFor(id);
  if (path != null &&
      path.flatNodes.any(
        (n) =>
            n.type == FoundationNodeType.interactiveScenario &&
            (n.scenarioId == id || n.id == id),
      )) {
    return true;
  }
  return id.startsWith('final_interview');
}

final missionResultProvider =
    FutureProvider.family<MissionResult, String>((ref, sessionId) async {
  final repo = ref.watch(reportRepositoryProvider);
  return repo.getMissionResult(sessionId: sessionId);
});

class MissionResultScreen extends ConsumerStatefulWidget {
  const MissionResultScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<MissionResultScreen> createState() =>
      _MissionResultScreenState();
}

class _MissionResultScreenState extends ConsumerState<MissionResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _resultViewedLogged = false;

  void _logResultViewed(MissionResult missionResult) {
    if (_resultViewedLogged) return;
    _resultViewedLogged = true;

    final rewards = missionResult.rewards;
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.resultViewed,
      {
        AnalyticsParams.score: missionResult.overallScore,
        if (rewards != null) AnalyticsParams.xp: rewards.xpEarned,
        if (rewards != null) AnalyticsParams.seed: rewards.seedsEarned,
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final resultAsync = ref.read(missionResultProvider(widget.sessionId));
      if (resultAsync is AsyncData<MissionResult>) {
        unawaited(_playBgmOnce());
        unawaited(_handleMissionResultLoaded(resultAsync.value));
        _logResultViewed(resultAsync.value);
      }
    });
  }

  Future<void> _handleMissionResultLoaded(MissionResult missionResult) async {
    ref.invalidate(userProfileProvider);
    ref.invalidate(streakProvider);
    ref.invalidate(seriesProvider);
    ref.invalidate(nextMissionProvider);
    ref.invalidate(recentActivityProvider);
    ref.invalidate(activityListProvider);
    ref.invalidate(activityDaysProvider);
    ref.invalidate(latestActivityBySimulationProvider);
    ref.invalidate(achievementsProvider);
    ref.invalidate(learningStatsProvider);
    await refreshLearnPaths(ref);
  }

  Future<void> _playBgmOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    AppHaptics.success();

    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(
        AssetSource('audio/intro_result_bgm.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('Mission result BGM failed: $e');
    }
  }

  @override
  void dispose() {
    unawaited(_bgmPlayer.dispose());
    super.dispose();
  }

  bool _isFreeTalk(MissionResult result) =>
      result.topicId == AppConstants.freeTalkTopicId;

  bool _isScenario(MissionResult result) => isInteractiveScenarioResult(result);

  bool _isFoundationPathMission(MissionResult result) {
    final simId =
        result.simulationId ?? simulationIdFromChatKey(result.topicId);
    if (simId == null) return false;
    final path = activeLearnPathFor(simId);
    if (path == null) return false;
    return path.flatNodes.any(
      (n) => n.type == FoundationNodeType.mission && n.simulationId == simId,
    );
  }

  void _onContinue(MissionResult missionResult) {
    ref.read(selectedTopicIdProvider.notifier).state = null;
    if (!mounted) return;

    final simId = missionResult.simulationId ??
        scenarioIdFromChatKey(missionResult.topicId) ??
        simulationIdFromChatKey(missionResult.topicId) ??
        missionResult.topicId;
    final openA2 = opensAdventureA2AfterScenario(simId) &&
        ref.read(learnMapCourseIdForTabProvider('everyday_english')) != null;
    if (openA2) selectAdventureA2Map(ref);
    final returnRoute = openA2
        ? '/train'
        : _isFreeTalk(missionResult)
            ? '/learn/free-talk'
            : (_isFoundationPathMission(missionResult) ||
                    _isScenario(missionResult))
                ? (learnPathRouteAfter(simId) ?? '/train')
                : '/missions';

    if (shouldShowStreakScreen(missionResult.rewards)) {
      ref.read(pendingStreakRewardsProvider.notifier).state =
          missionResult.rewards;
      ref.read(pendingStreakReturnRouteProvider.notifier).state = returnRoute;
      context.go('/streak/${widget.sessionId}');
      return;
    }
    if (openA2) {
      openAdventureA2Map(ref, context);
      return;
    }
    goLearnPathRoute(context, returnRoute);
  }

  void _retrySession(MissionResult missionResult) {
    if (_isFreeTalk(missionResult)) {
      context.go('/learn/free-talk');
      return;
    }
    if (_isScenario(missionResult)) {
      final id = missionResult.simulationId ?? missionResult.topicId;
      context.go('/learn/scenario/$id');
      return;
    }
    final simulationId = simulationIdFromChatKey(missionResult.topicId) ??
        missionResult.simulationId;
    if (simulationId != null) {
      context.go('/mission/$simulationId');
    } else {
      context.go('/missions');
    }
  }

  @override
  Widget build(BuildContext context) {
    final resultAsync = ref.watch(missionResultProvider(widget.sessionId));

    ref.listen(
      missionResultProvider(widget.sessionId),
      (previous, next) {
        if (next is AsyncData<MissionResult>) {
          unawaited(_playBgmOnce());
          unawaited(_handleMissionResultLoaded(next.value));
          _logResultViewed(next.value);
        }
      },
    );

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: SafeArea(
        child: resultAsync.when(
          data: (missionResult) {
            return _SessionResultContent(
              missionResult: missionResult,
              onRetry: () => _retrySession(missionResult),
              onContinue: () => _onContinue(missionResult),
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                LoadingShimmer(height: 120),
                SizedBox(height: AppSpacing.lg),
                LoadingShimmer(height: 180),
                SizedBox(height: AppSpacing.lg),
                LoadingShimmer(height: 220),
              ],
            ),
          ),
          error: (error, _) {
            final locale = ref.watch(contentLocaleProvider);
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  ContentLocaleResolver.missionResultLoadFailed(error, locale),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SessionResultContent extends ConsumerWidget {
  const _SessionResultContent({
    required this.missionResult,
    required this.onRetry,
    required this.onContinue,
  });

  final MissionResult missionResult;
  final VoidCallback onRetry;
  final VoidCallback onContinue;

  bool get _isFreeTalk => missionResult.topicId == AppConstants.freeTalkTopicId;

  bool get _isScenario => isInteractiveScenarioResult(missionResult);

  String _sessionLabel(ContentLocale locale) {
    if (_isScenario) {
      return ContentLocaleResolver.isEnglish(locale)
          ? 'Final Interview with Teacher John'
          : missionResult.missionTitleTh;
    }
    if (_isFreeTalk) {
      return ContentLocaleResolver.isEnglish(locale)
          ? 'Free Talk'
          : missionResult.missionTitleTh;
    }
    if (ContentLocaleResolver.isEnglish(locale)) {
      final simId = missionResult.simulationId ?? missionResult.topicId;
      final en = SimulationBriefings.englishMissionTitleFor(simId);
      if (en.isNotEmpty) return en;
    }
    return missionResult.missionTitleTh;
  }

  String _sessionEmoji() {
    if (_isFreeTalk) return '💬';
    if (_isScenario) return '🎓';
    final simId = missionResult.simulationId ?? missionResult.topicId;
    return SimulationBriefings.bannerEmojiFor(simId);
  }

  String _scoreSummary(ContentLocale locale) {
    final feedback = ContentLocaleResolver.isEnglish(locale)
        ? missionResult.feedbackEn.trim()
        : missionResult.feedbackTh.trim();
    if (feedback.isEmpty) {
      return ContentLocaleResolver.sessionScoreSummaryFallback(locale);
    }
    final firstSentence = feedback.split(RegExp(r'[.!?]\s')).first.trim();
    if (firstSentence.length <= 90) return firstSentence;
    return ContentLocaleResolver.sessionScoreSummaryFallback(locale);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final issues = resolvePracticeWords(missionResult);
    final stats = TurnFeedbackStats.fromTurns(
      missionResult.turns,
      turnFeedback: missionResult.turnFeedback,
    );
    final userTurnCount =
        missionResult.turns.where((t) => t.speaker == ChatSpeaker.user).length;
    final showCategoryCards = _isFreeTalk
        ? userTurnCount > 0
        : stats.great > 0 ||
            stats.adjust > 0 ||
            stats.practice > 0 ||
            issues.isNotEmpty;
    final title = _isFreeTalk
        ? ContentLocaleResolver.freeTalkCompleteTitle(locale)
        : _isScenario
            ? (ContentLocaleResolver.isEnglish(locale)
                ? 'Final Challenge Complete!'
                : 'ผ่านบททดสอบสุดท้าย!')
            : ContentLocaleResolver.missionCompleteTitle(locale);
    final grammarTip = ContentLocaleResolver.isEnglish(locale)
        ? missionResult.grammarTip
        : (missionResult.grammarTipTh.isNotEmpty
            ? missionResult.grammarTipTh
            : missionResult.grammarTip);
    final hasTakeaways = missionResult.bestSentenceEn.isNotEmpty ||
        issues.isNotEmpty ||
        grammarTip.isNotEmpty;
    final simulationId = missionResult.simulationId ?? missionResult.topicId;

    return Stack(
      children: [
        const SessionResultCelebrationBackground(),
        Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SessionResultConfettiHeader(
                      title: title,
                      sessionLabel: _sessionLabel(locale),
                      sessionEmoji: _sessionEmoji(),
                      locale: locale,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          _isFreeTalk ? AppSpacing.md : AppSpacing.lg,
                          AppSpacing.lg,
                          AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.charcoal.withValues(alpha: 0.06),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            if (!_isFreeTalk) ...[
                              SessionScoreRing(
                                score: missionResult.overallScore,
                                size: 148,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _scoreSummary(locale),
                                textAlign: TextAlign.center,
                                style: AppTheme.latin(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.mutedGray,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                            if (showCategoryCards) ...[
                              SessionFeedbackCategoryCards(
                                stats: stats,
                                locale: locale,
                                pronunciationIssueCount: issues.length,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                            OverallFeedbackSection(
                              locale: locale,
                              feedbackEn: missionResult.feedbackEn,
                              feedbackTh: missionResult.feedbackTh,
                              compact: true,
                            ),
                            if (hasTakeaways) ...[
                              const SizedBox(height: AppSpacing.lg),
                              KeyTakeawaysCard(
                                locale: locale,
                                bestSentenceEn: missionResult.bestSentenceEn,
                                bestSentenceNoteTh:
                                    missionResult.bestSentenceNoteTh,
                                issueCount: issues.length,
                                grammarTip: grammarTip,
                              ),
                            ],
                            if (issues.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.lg),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  ContentLocaleResolver.wordsToImproveLabel(
                                    locale,
                                  ),
                                  style: AppTheme.thai(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.landingBrown,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              for (var i = 0; i < issues.length; i++) ...[
                                if (i > 0)
                                  const SizedBox(height: AppSpacing.sm),
                                WordImproveTile(
                                  issue: issues[i],
                                  locale: locale,
                                  onPractice: () {
                                    context.push(
                                      vocabDrillRouteForWord(
                                        simulationId: simulationId,
                                        word: issues[i].word,
                                        meaningTh: practiceWordMeaning(
                                          issues[i].word,
                                          missionResult,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                            if (missionResult.speakingSkills != null) ...[
                              const SizedBox(height: AppSpacing.lg),
                              SpeakingSkillsRadar(
                                skills: missionResult.speakingSkills!,
                                locale: locale,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.lg),
                            SessionRewardsSection(
                              missionResult: missionResult,
                              locale: locale,
                              compact: true,
                            ),
                            if (missionResult.newAchievements.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.lg),
                              SessionNewBadgesSection(
                                achievements: missionResult.newAchievements,
                                locale: locale,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.lg),
                            ViewConversationTile(
                              turns: missionResult.turns,
                              locale: locale,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                              onPressed: onRetry,
                              child: Text(
                                ContentLocaleResolver.missionResultRetryCta(
                                  locale,
                                ),
                                style: AppTheme.thai(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.mutedGray,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: SessionResultKeepGoingButton(
                label: ContentLocaleResolver.missionResultContinueCta(locale),
                onPressed: onContinue,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
