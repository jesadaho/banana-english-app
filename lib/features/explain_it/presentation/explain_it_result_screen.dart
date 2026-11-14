import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../membership/membership_providers.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/explain_it_pools.dart';
import '../domain/explain_it_progress.dart';
import '../domain/explain_it_result.dart';
import '../domain/explain_it_topics.dart';

class ExplainItResultScreen extends ConsumerStatefulWidget {
  const ExplainItResultScreen({
    super.key,
    required this.topicId,
    required this.args,
  });

  final String topicId;
  final ExplainItResultArgs? args;

  @override
  ConsumerState<ExplainItResultScreen> createState() =>
      _ExplainItResultScreenState();
}

class _ExplainItResultScreenState extends ConsumerState<ExplainItResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;

  ExplainItResultArgs get _args =>
      widget.args ??
      ExplainItResultArgs(topicId: widget.topicId, rounds: const []);

  bool get _isChallenge => ExplainItTopics.isChallenge(widget.topicId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(recordPresaleGamePlay(ref));
      if (_isChallenge) {
        unawaited(_claimChallengeRewards());
        unawaited(_submitLeaderboard());
      }
    });
  }

  Future<void> _submitLeaderboard() async {
    final score = _args.totalScore;
    if (score <= 0) return;
    try {
      await ref
          .read(explainItChallengeHighScoreProvider.notifier)
          .submitScore(score);
    } catch (e) {
      debugPrint('Explain It leaderboard submit failed: $e');
    }
  }

  Future<void> _claimChallengeRewards() async {
    try {
      await ref.read(miniGameRepositoryProvider).complete(
            'game_explain_it',
            correctCount: _args.correctCount,
            totalCount: _args.totalCount,
          );
      ref.invalidate(userProfileProvider);
      ref.invalidate(streakProvider);
    } catch (e) {
      debugPrint('Explain It challenge rewards failed: $e');
      try {
        await ref.read(miniGameRepositoryProvider).recordStreakActivity();
        ref.invalidate(userProfileProvider);
        ref.invalidate(streakProvider);
      } catch (_) {}
    }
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
      debugPrint('Explain It result BGM failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final topic = ExplainItTopics.byId(widget.topicId);
    final result = _args;
    final correct = result.correctCount;
    final dealCount = _isChallenge
        ? ExplainItTopics.challengeDealCount
        : ExplainItPools.dealCount;
    final total = result.totalCount == 0 ? dealCount : result.totalCount;
    final discoveredTotal = _isChallenge
        ? 0
        : ref.watch(explainItDiscoveredProvider)[widget.topicId] ?? 0;
    final poolTotal = topic?.poolSize ??
        (_isChallenge
            ? ExplainItTopics.challengeDealCount
            : ExplainItPools.poolSize(widget.topicId));
    final isPerfect = correct == total && total == dealCount && total > 0;

    return MinigameResultView(
      theme: MinigameResultTheme.explainIt,
      correct: correct,
      total: total,
      perfect: isPerfect,
      textStyle: textStyle,
      subtitle: result.rounds.isEmpty
          ? (en ? 'Score ${result.totalScore}' : 'คะแนน ${result.totalScore}')
          : '${ContentLocaleResolver.explainItResultPassed(locale, correct, total)}'
              ' · ${en ? 'Score' : 'คะแนน'} ${result.totalScore}',
      extra: _isChallenge
          ? null
          : _DiscoveredCard(
              discoveredTotal: discoveredTotal,
              poolTotal: poolTotal == 0 ? 20 : poolTotal,
              sessionGain: correct,
              locale: locale,
              textStyle: textStyle,
            ),
      details: result.rounds.isEmpty
          ? null
          : Column(
              children: [
                for (final r in result.rounds)
                  MinigameResultRow(
                    success: r.success,
                    leading: r.emoji,
                    text: r.exampleDescriptionEn,
                  ),
              ],
            ),
      playAgainLabel: en ? 'Play Again' : 'เล่นอีกครั้ง',
      onPlayAgain: () => context.go(
        _isChallenge
            ? '/games/explain-it/challenge'
            : '/games/explain-it/${widget.topicId}',
      ),
      primaryLabel: ContentLocaleResolver.sayItContinueCta(locale),
      onPrimary: () => context.go('/games/explain-it'),
    );
  }
}

class _DiscoveredCard extends StatelessWidget {
  const _DiscoveredCard({
    required this.discoveredTotal,
    required this.poolTotal,
    required this.sessionGain,
    required this.locale,
    required this.textStyle,
  });

  final int discoveredTotal;
  final int poolTotal;
  final int sessionGain;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            ContentLocaleResolver.explainItDiscovered(
              locale,
              discoveredTotal,
              poolTotal,
            ),
            style: textStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          if (sessionGain > 0) ...[
            const SizedBox(height: 6),
            Text(
              ContentLocaleResolver.explainItResultThisRound(
                locale,
                sessionGain,
              ),
              style: textStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
