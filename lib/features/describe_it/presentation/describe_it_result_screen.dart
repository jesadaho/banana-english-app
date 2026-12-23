import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../../ui_v2/domain/ui_v2_game_result_copy.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_game_celebration.dart';
import '../../ui_v2/presentation/ui_v2_game_flow.dart';
import '../../ui_v2/presentation/ui_v2_game_result.dart';
import '../../ui_v2/presentation/ui_v2_game_share.dart';
import '../../../domain/entities/entities.dart';
import '../../membership/membership_providers.dart';
import '../../learn/learn_navigation.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../data/describe_it_providers.dart';
import '../domain/describe_it_pools.dart';
import '../domain/describe_it_progress.dart';
import '../domain/describe_it_result.dart';

class DescribeItResultScreen extends ConsumerStatefulWidget {
  const DescribeItResultScreen({
    super.key,
    required this.poolId,
    required this.args,
  });

  final String poolId;
  final DescribeItResultArgs? args;

  @override
  ConsumerState<DescribeItResultScreen> createState() =>
      _DescribeItResultScreenState();
}

class _DescribeItResultScreenState
    extends ConsumerState<DescribeItResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  Future<StreakActivity?>? _streak;
  MiniGameRewardResult? _pathReward;
  bool _rewardsSettled = false;
  UiV2GameResultCopy? _v2Copy;
  bool _leaving = false;

  bool _useV2({bool watch = false}) {
    if (!_args.fromFoundation) return false;
    return uiV2GameIntroApplies(
      version:
          watch ? ref.watch(uiVersionProvider) : ref.read(uiVersionProvider),
      itemId: widget.poolId,
      kind: FoundationNodeType.describeIt,
      path: uiV2OwningPath(
        widget.poolId,
        foundation: (watch
                ? ref.watch(foundationV2PathProvider)
                : ref.read(foundationV2PathProvider))
            .valueOrNull,
        adventure: (watch
                ? ref.watch(adventureA2PathProvider)
                : ref.read(adventureA2PathProvider))
            .valueOrNull,
      ),
    );
  }

  DescribeItResultArgs get _args =>
      widget.args ??
      DescribeItResultArgs(poolId: widget.poolId, rounds: const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_useV2()) unawaited(_playBgmOnce());
      _streak = _recordStreak();
      unawaited(_completeFoundationPathNode());
    });
  }

  Future<StreakActivity?> _recordStreak() async {
    try {
      final streak =
          await ref.read(miniGameRepositoryProvider).recordStreakActivity();
      ref.invalidate(userProfileProvider);
      ref.invalidate(streakProvider);
      return streak;
    } catch (_) {
      return null;
    }
  }

  Future<void> _playV2DingOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(AssetSource('audio/lesson_result_ding.wav'));
    } catch (e) {
      debugPrint('See & Say result ding failed: $e');
    }
  }

  Future<void> _continueV2() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    final streak = await (_streak ?? Future.value(null))
        .timeout(const Duration(seconds: 4), onTimeout: () => null);
    if (!mounted) return;
    continueAfterUiV2Game(
      context,
      ref,
      contentId: widget.poolId,
      streak: streak,
      nextRoute: learnPathRouteAfter(widget.poolId) ?? '/train',
    );
  }

  Widget _buildV2(ContentLocale locale, int correct, int total) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final unit = en ? 'pictures' : 'ภาพ';
    final copy = _v2Copy ??= takeUiV2GameResultCopy(
      prefs: ref.read(sharedPreferencesProvider),
      tier: uiV2GameTierFor(correct: correct, total: total),
      locale: locale,
      unit: unit,
    );
    const gameName = 'See & Say';
    return UiV2GameCelebrationGate(
      celebrate: true,
      locale: locale,
      correct: correct,
      total: total,
      rewards: uiV2GameCelebrationRewards(_pathReward),
      rewardsSettled: _rewardsSettled,
      onResultShown: () => unawaited(_playV2DingOnce()),
      result: Scaffold(
      backgroundColor: const Color(0xFFFFFCF8),
      body: UiV2GameResultBody(
        locale: locale,
        gameName: gameName,
        unit: unit,
        correct: correct,
        total: total,
        elapsedSec: _args.elapsedSec,
        copy: copy,
        misses: [
          for (final r in _args.rounds)
            if (!r.success)
              UiV2GameMiss(text: r.answerEn, translation: r.promptTh),
        ],
        leaving: _leaving,
        onContinue: _continueV2,
        onReplay: () => context.go(
          '/games/describe-it/${widget.poolId}/intro?from=foundation',
        ),
        onSpeak: (text) => unawaited(ref.read(ttsServiceProvider).speak(text)),
        onShare: (origin) => unawaited(
          shareUiV2GameResult(
            context: context,
            locale: locale,
            sharePositionOrigin: origin,
            data: UiV2GameShareData(
              copy: copy,
              gameName: gameName,
              correct: correct,
              total: total,
              english: en,
            ),
          ),
        ),
      ),
    ),
    );
  }

  Future<void> _completeFoundationPathNode() async {
    final result = _args;
    final total =
        result.totalCount == 0 ? DescribeItPools.dealCount : result.totalCount;
    try {
      final reward = await ref.read(describeItRepositoryProvider).completePool(
            widget.poolId,
            correctCount: result.correctCount,
            totalCount: total,
            hintsUsed: result.hintsUsed,
          );
      if (mounted) setState(() => _pathReward = reward);
      await rememberUiV2GameBadges(ref);
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (_) {}
    if (mounted) setState(() => _rewardsSettled = true);

    if (result.correctCount == total && total > 0) {
      await ref
          .read(describeItPerfectProvider.notifier)
          .markPerfect(poolId: widget.poolId);
    }
    await ref
        .read(describeItPlayedProvider.notifier)
        .markPlayed(poolId: widget.poolId);
  }

  @override
  void dispose() {
    unawaited(_bgmPlayer.dispose());
    super.dispose();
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
      debugPrint('Describe It result BGM failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final result = _args;
    final correct = result.correctCount;
    final total =
        result.totalCount == 0 ? DescribeItPools.dealCount : result.totalCount;
    final isPerfect = correct == total && total > 0;
    if (_useV2(watch: true)) return _buildV2(locale, correct, total);

    return MinigameResultView(
      theme: MinigameResultTheme.describeIt,
      correct: correct,
      total: total,
      perfect: isPerfect,
      textStyle: textStyle,
      subtitle: isPerfect
          ? ContentLocaleResolver.sayItResultPerfectTitle(locale)
          : (en
              ? 'You described $correct out of $total'
              : 'บรรยายได้ $correct จาก $total ภาพ'),
      detailsTitle: result.rounds.isEmpty
          ? null
          : (en ? 'Your sentences' : 'ประโยคของคุณ'),
      details: result.rounds.isEmpty
          ? null
          : Column(
              children: [
                for (final r in result.rounds)
                  MinigameResultRow(
                    success: r.success,
                    text: r.answerEn,
                    subtext: r.promptTh,
                  ),
              ],
            ),
      playAgainLabel: en ? 'Play Again' : 'เล่นอีกครั้ง',
      onPlayAgain: () => context.go(
        '/games/describe-it/${widget.poolId}/intro'
        '${_args.fromFoundation ? '?from=foundation' : ''}',
      ),
      primaryLabel: ContentLocaleResolver.sayItContinueCta(locale),
      onPrimary: () {
        if (!_args.fromFoundation) {
          context.go(DescribeItPools.hubRoute);
          return;
        }
        final next = learnPathRouteAfter(widget.poolId);
        goLearnPathRoute(context, next ?? '/train');
      },
    );
  }
}
