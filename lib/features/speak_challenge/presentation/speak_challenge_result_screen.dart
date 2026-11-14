import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart';
import '../../learn/domain/everyday_english_course.dart';
import '../../learn/learn_navigation.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../domain/speak_challenge_progress.dart';
import '../domain/speak_challenge_result.dart';

class SpeakChallengeResultScreen extends ConsumerStatefulWidget {
  const SpeakChallengeResultScreen({
    super.key,
    required this.poolId,
    required this.args,
  });

  final String poolId;
  final SpeakChallengeResultArgs? args;

  @override
  ConsumerState<SpeakChallengeResultScreen> createState() =>
      _SpeakChallengeResultScreenState();
}

class _SpeakChallengeResultScreenState
    extends ConsumerState<SpeakChallengeResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _claiming = false;
  MiniGameRewardResult? _rewards;

  SpeakChallengeResultArgs get _args =>
      widget.args ??
      SpeakChallengeResultArgs(poolId: widget.poolId, rounds: const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(_claimRewards());
    });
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
      debugPrint('Speak challenge result BGM failed: $e');
    }
  }

  Future<void> _claimRewards() async {
    if (_claiming) return;
    _claiming = true;
    try {
      final args = _args;
      final result = await ref.read(miniGameRepositoryProvider).complete(
            widget.poolId,
            correctCount: args.correctCount,
            totalCount: args.totalCount,
          );
      if (!mounted) return;
      setState(() => _rewards = result);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      debugPrint('Speak challenge reward claim failed: $e');
      if (!mounted) return;
      setState(
        () => _rewards = const MiniGameRewardResult(
          xpEarned: 0,
          seedsEarned: 0,
          alreadyClaimed: true,
        ),
      );
    }
  }

  void _playAgain() {
    context.go('/learn/speak-challenge/${widget.poolId}');
  }

  void _continueLearning() {
    final eeNext = EverydayEnglishCourse.nextPathItemAfter(widget.poolId);
    if (eeNext != null) {
      context.go(EverydayEnglishCourse.routeForItem(eeNext));
      return;
    }
    goLearnEverydayEnglish(context);
  }

  void _backToHome() {
    context.go('/train');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final args = _args;
    final total = args.totalCount == 0 ? 5 : args.totalCount;
    final scoreLabel = args.scoreSum == args.scoreSum.roundToDouble()
        ? '${args.scoreSum.round()}'
        : args.scoreSum.toStringAsFixed(1);
    final perfect = args.isPerfect ||
        ref.watch(speakChallengePerfectProvider).contains(widget.poolId);
    final xp = _rewards?.xpEarned ?? 0;
    final seeds = _rewards?.seedsEarned ?? 0;

    return MinigameResultView(
      correct: args.correctCount,
      total: total,
      perfect: perfect,
      scoreLabel: '$scoreLabel / $total',
      textStyle: textStyle,
      subtitle: perfect
          ? (en ? 'You nailed every sentence!' : 'พูดถูกทุกประโยคเลย!')
          : (en
              ? 'Score $scoreLabel out of $total'
              : 'ได้คะแนน $scoreLabel จาก $total ข้อ'),
      xpEarned: xp,
      seedsEarned: seeds,
      details: args.rounds.isEmpty
          ? null
          : Column(
              children: [
                for (final r in args.rounds)
                  MinigameResultRow(
                    success: r.isSuccess,
                    leading: r.emoji,
                    text: r.answerEn,
                    subtext: r.promptTh,
                  ),
              ],
            ),
      playAgainLabel: en ? 'Play Again' : 'เล่นอีกครั้ง',
      onPlayAgain: _playAgain,
      primaryLabel: en ? 'Continue Learning' : 'เรียนต่อ',
      onPrimary: _continueLearning,
      secondaryLabel: ContentLocaleResolver.learnBackToLearnLabel(locale),
      onSecondary: _backToHome,
    );
  }
}
