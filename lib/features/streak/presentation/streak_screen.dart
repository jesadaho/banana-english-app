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
import '../../../core/widgets/shared_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../learn/learn_navigation.dart';
import '../../mission_result/presentation/mission_result_screen.dart';
import '../../settings/domain/rate_app.dart';
import '../domain/speaking_tree_stage.dart';
import '../domain/streak_day_copy.dart';
import '../domain/streak_motivation.dart';
import 'widgets/speaking_tree_view.dart';

class StreakScreen extends ConsumerStatefulWidget {
  const StreakScreen({
    super.key,
    required this.sessionId,
    this.previewStreakDays,
  });

  final String sessionId;
  final int? previewStreakDays;

  @override
  ConsumerState<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends ConsumerState<StreakScreen> {
  final AudioPlayer _sfxPlayer = AudioPlayer();
  bool _sfxStarted = false;
  bool _milestoneTtsStarted = false;
  bool _streakIncreasedLogged = false;
  bool _didFinish = false;

  static const _bgmVolume = 0.85;

  bool get _isDailySpeakSession => widget.sessionId.startsWith('daily_speak_');
  bool get _isPreview => widget.previewStreakDays != null;

  SessionRewardSummary _previewRewards(int days) {
    return SessionRewardSummary(
      xpEarned: 0,
      seedsEarned: 0,
      ratingLabel: 'debug',
      streakDays: days,
      previousStreakDays: days <= 1 ? 0 : days - 1,
      balances: const RewardBalances(bananas: 0, xp: 0, seeds: 0),
      isDailyMission: false,
      streakIncreased: true,
    );
  }

  SessionRewardSummary? _resolveRewards() {
    final previewDays = widget.previewStreakDays;
    if (previewDays != null) return _previewRewards(previewDays);

    final pending = ref.read(pendingStreakRewardsProvider);
    if (pending != null) return pending;
    if (_isDailySpeakSession) return null;

    final missionResult = ref.read(missionResultProvider(widget.sessionId));
    return missionResult.valueOrNull?.rewards;
  }

  void _logStreakIncreased(SessionRewardSummary rewards) {
    if (_isPreview || _streakIncreasedLogged) return;
    _streakIncreasedLogged = true;

    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.streakIncreased,
      {AnalyticsParams.streakDays: rewards.streakDays},
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final rewards = _resolveRewards();
      if (rewards != null && shouldShowStreakScreen(rewards)) {
        unawaited(_playSfxOnce());
        _logStreakIncreased(rewards);
      }
    });
  }

  Future<void> _playSfxOnce() async {
    if (_sfxStarted) return;
    _sfxStarted = true;

    try {
      await _sfxPlayer.setReleaseMode(ReleaseMode.release);
      await _sfxPlayer.setVolume(_bgmVolume);
      await _sfxPlayer.play(
        AssetSource('audio/streak_bgm.mp3'),
        volume: _bgmVolume,
      );
    } catch (e) {
      debugPrint('Streak SFX failed: $e');
    }
    unawaited(_speakMilestoneTitleIfNeeded());
  }

  Future<void> _speakMilestoneTitleIfNeeded() async {
    if (_milestoneTtsStarted) return;
    final days = _resolveRewards()?.streakDays;
    if (days == null || !isSpeakingTreeMilestone(days)) return;
    _milestoneTtsStarted = true;

    final titleEn = streakDayCopyFor(days).titleEn;
    if (titleEn == null || titleEn.isEmpty) return;

    try {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted || _didFinish) return;
      await ref.read(ttsServiceProvider).speak(titleEn);
    } catch (e) {
      debugPrint('Streak milestone TTS failed: $e');
    }
  }

  Future<void> _stopMilestoneTts() async {
    try {
      await ref.read(ttsServiceProvider).stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    unawaited(_stopMilestoneTts());
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pendingRewards =
        _isPreview ? null : ref.watch(pendingStreakRewardsProvider);
    final resultAsync = _isPreview || _isDailySpeakSession
        ? const AsyncValue<MissionResult>.loading()
        : ref.watch(missionResultProvider(widget.sessionId));
    final rewards = _resolveRewards();

    if (!_isPreview && _isDailySpeakSession && pendingRewards == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_didFinish) {
          unawaited(
            _leaveStreak(toJourney: false, allowRatePrompt: false),
          );
        }
      });
    }

    if (!_isPreview && !_isDailySpeakSession) {
      ref.listen(
        missionResultProvider(widget.sessionId),
        (previous, next) {
          if (pendingRewards != null) return;
          if (next is AsyncData<MissionResult>) {
            if (shouldShowStreakScreen(next.value.rewards)) {
              unawaited(_playSfxOnce());
              _logStreakIncreased(next.value.rewards!);
            }
            _redirectIfNotEligible(next.value.rewards);
          }
        },
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7E9C8),
      body: _buildBody(rewards, resultAsync),
    );
  }

  Widget _buildBody(
    SessionRewardSummary? rewards,
    AsyncValue<MissionResult> resultAsync,
  ) {
    if (rewards != null) {
      if (!shouldShowStreakScreen(rewards)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_didFinish) {
            unawaited(
              _leaveStreak(toJourney: false, allowRatePrompt: false),
            );
          }
        });
        return const SizedBox.shrink();
      }

      return _StreakContent(
        rewards: rewards,
        locale: ref.watch(contentLocaleProvider),
        onViewStats: () => unawaited(_leaveStreak(toJourney: true)),
        onContinue: () => unawaited(_leaveStreak(toJourney: false)),
      );
    }

    return resultAsync.when(
      data: (missionResult) {
        final missionRewards = missionResult.rewards;
        if (!shouldShowStreakScreen(missionRewards)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_didFinish) {
              unawaited(
                _leaveStreak(toJourney: false, allowRatePrompt: false),
              );
            }
          });
          return const SizedBox.shrink();
        }
        return _StreakContent(
          rewards: missionRewards!,
          locale: ref.watch(contentLocaleProvider),
          onViewStats: () => unawaited(_leaveStreak(toJourney: true)),
          onContinue: () => unawaited(_leaveStreak(toJourney: false)),
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            LoadingShimmer(height: 56),
            SizedBox(height: AppSpacing.lg),
            LoadingShimmer(height: 220),
            SizedBox(height: AppSpacing.lg),
            LoadingShimmer(height: 120),
          ],
        ),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: AppColors.listeningRed,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              ContentLocaleResolver.streakLoadFailed(
                ref.watch(contentLocaleProvider),
              ),
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: ContentLocaleResolver.learnBackToLearnLabel(
                ref.watch(contentLocaleProvider),
              ),
              onPressed: () => unawaited(
                _leaveStreak(toJourney: false, allowRatePrompt: false),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _redirectIfNotEligible(SessionRewardSummary? rewards) {
    if (_didFinish) return;
    if (!shouldShowStreakScreen(rewards) && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            _leaveStreak(toJourney: false, allowRatePrompt: false),
          );
        }
      });
    }
  }

  Future<void> _leaveStreak({
    required bool toJourney,
    bool allowRatePrompt = true,
  }) async {
    if (_didFinish) return;
    unawaited(_stopMilestoneTts());

    if (_isPreview) {
      _didFinish = true;
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/settings');
      }
      return;
    }

    final rewards = _resolveRewards();
    final streakDays = rewards?.streakDays ?? 0;
    final prefs = ref.read(sharedPreferencesProvider);

    if (allowRatePrompt && mounted) {
      await maybePromptRateAppAfterStreak(
        prefs: prefs,
        streakDays: streakDays,
      );
    }

    if (_didFinish) return;
    _didFinish = true;

    // Capture before clearing — a rebuild after clearing rewards must not
    // re-enter and fall back to the wrong tab (was flashing /missions).
    final returnRoute = ref.read(pendingStreakReturnRouteProvider) ?? '/train';
    ref.read(pendingStreakReturnRouteProvider.notifier).state = null;
    ref.read(pendingStreakRewardsProvider.notifier).state = null;
    ref.read(selectedTopicIdProvider.notifier).state = null;

    if (toJourney) {
      if (mounted) context.go('/journey');
      return;
    }

    ref.invalidate(lessonProgressProvider);
    ref.invalidate(userProfileProvider);
    ref.invalidate(streakProvider);
    ref.invalidate(achievementsProvider);
    ref.invalidate(learningStatsProvider);
    if (!mounted) return;
    if (returnRoute == '/learn/basics' || returnRoute == '/train') {
      goLearnBasics(context);
      return;
    }
    if (returnRoute == '/learn/everyday-english') {
      goLearnEverydayEnglish(context);
      return;
    }
    goLearnPathRoute(context, returnRoute);
  }
}

class _StreakContent extends StatelessWidget {
  const _StreakContent({
    required this.rewards,
    required this.locale,
    required this.onViewStats,
    required this.onContinue,
  });

  final SessionRewardSummary rewards;
  final ContentLocale locale;
  final VoidCallback onViewStats;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final streakDays = rewards.streakDays;
    final bonus = rewards.streakBonus;
    return Stack(
      fit: StackFit.expand,
      children: [
        SpeakingTreeView(
          streakDays: streakDays,
          locale: locale,
          onHome: onViewStats,
          onContinue: onContinue,
        ),
        if (bonus != null && bonus.seedsEarned > 0)
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xE6FFFFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      ContentLocaleResolver.streakMilestoneBonus(
                        bonus.days,
                        bonus.seedsEarned,
                        locale,
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
