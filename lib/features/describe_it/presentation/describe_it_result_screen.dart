import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../learn/data/foundation_path_providers.dart';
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

  DescribeItResultArgs get _args =>
      widget.args ??
      DescribeItResultArgs(poolId: widget.poolId, rounds: const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(_recordStreak());
      unawaited(_completeFoundationPathNode());
    });
  }

  Future<void> _recordStreak() async {
    try {
      await ref.read(miniGameRepositoryProvider).recordStreakActivity();
      ref.invalidate(userProfileProvider);
      ref.invalidate(streakProvider);
    } catch (_) {}
  }

  Future<void> _completeFoundationPathNode() async {
    final result = _args;
    final total =
        result.totalCount == 0 ? DescribeItPools.dealCount : result.totalCount;
    try {
      await ref.read(describeItRepositoryProvider).completePool(
            widget.poolId,
            correctCount: result.correctCount,
            totalCount: total,
            hintsUsed: result.hintsUsed,
          );
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (_) {}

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
