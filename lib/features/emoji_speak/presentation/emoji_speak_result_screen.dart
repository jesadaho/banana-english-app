import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart';
import '../../learn/domain/basics_course.dart';
import '../../learn/domain/everyday_english_course.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/learn_navigation.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../../learn/domain/foundation_path.dart';
import '../../ui_v2/domain/ui_v2_game_result_copy.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_game_celebration.dart';
import '../../ui_v2/presentation/ui_v2_game_flow.dart';
import '../../ui_v2/presentation/ui_v2_game_result.dart';
import '../../ui_v2/presentation/ui_v2_game_share.dart';
import '../../new_words/domain/new_words_pools.dart';
import '../domain/emoji_speak_progress.dart';
import '../domain/emoji_speak_result.dart';
import '../domain/emoji_speak_world_map.dart';
import 'widgets/emoji_speak_confirm_sheet.dart';

class EmojiSpeakResultScreen extends ConsumerStatefulWidget {
  const EmojiSpeakResultScreen({
    super.key,
    required this.poolId,
    required this.args,
  });

  final String poolId;
  final EmojiSpeakResultArgs? args;

  @override
  ConsumerState<EmojiSpeakResultScreen> createState() =>
      _EmojiSpeakResultScreenState();
}

class _EmojiSpeakResultScreenState
    extends ConsumerState<EmojiSpeakResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  bool _claiming = false;
  MiniGameRewardResult? _rewards;
  Future<void>? _claim;
  bool _rewardsSettled = false;
  UiV2GameResultCopy? _v2Copy;
  bool _leaving = false;

  /// v2 page: path New Words and path Emoji Speak. World map stays on the old result.
  bool _useV2({bool watch = false}) {
    if (_args.fromWorldMap) return false;
    final path = uiV2OwningPath(
      widget.poolId,
      foundation: (watch
              ? ref.watch(foundationV2PathProvider)
              : ref.read(foundationV2PathProvider))
          .valueOrNull,
      adventure: (watch
              ? ref.watch(adventureA2PathProvider)
              : ref.read(adventureA2PathProvider))
          .valueOrNull,
    );
    return uiV2GameIntroApplies(
      version:
          watch ? ref.watch(uiVersionProvider) : ref.read(uiVersionProvider),
      itemId: widget.poolId,
      kind: _isNewWords
          ? FoundationNodeType.newWords
          : FoundationNodeType.emojiSpeak,
      path: path,
    );
  }

  EmojiSpeakResultArgs get _args =>
      widget.args ??
      EmojiSpeakResultArgs(poolId: widget.poolId, rounds: const []);

  bool get _isNewWords => NewWordsPools.hasPool(widget.poolId);

  bool get _isNewWordsDemo => NewWordsPools.isDemoPool(widget.poolId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_useV2() || _isNewWords) {
        // No celebration film before New Words, so the result keeps the
        // old result music instead of a lone ding.
        unawaited(_playBgmOnce());
      }
      _claim = _claimRewards();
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
      debugPrint('Emoji speak result BGM failed: $e');
    }
  }

  /// v2 page: one short ding as the score lands (no long music).
  Future<void> _playV2DingOnce() async {
    if (_bgmStarted) return;
    _bgmStarted = true;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(AssetSource('audio/lesson_result_ding.wav'));
    } catch (e) {
      debugPrint('New Words result ding failed: $e');
    }
  }

  Future<void> _continueV2() async {
    if (_leaving) return;
    if (_args.skipRewards || _isNewWordsDemo) {
      _backToHome();
      return;
    }
    setState(() => _leaving = true);
    await (_claim ?? Future<void>.value())
        .timeout(const Duration(seconds: 4), onTimeout: () {});
    if (!mounted) return;
    continueAfterUiV2Game(
      context,
      ref,
      contentId: widget.poolId,
      streak: _rewards?.streak,
      nextRoute: learnPathRouteAfter(widget.poolId) ?? '/train',
    );
  }

  Widget _buildV2(ContentLocale locale, int correct, int total) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final unit = en ? 'words' : 'คำ';
    final copy = _v2Copy ??= takeUiV2GameResultCopy(
      prefs: ref.read(sharedPreferencesProvider),
      tier: uiV2GameTierFor(correct: correct, total: total),
      locale: locale,
      unit: unit,
    );
    final gameName = _isNewWords ? 'New Words' : 'Emoji Speak';
    return UiV2GameCelebrationGate(
      celebrate: !_isNewWords,
      locale: locale,
      correct: correct,
      total: total,
      rewards: uiV2GameCelebrationRewards(_rewards),
      rewardsSettled: _rewardsSettled,
      onResultShown: _isNewWords ? null : () => unawaited(_playV2DingOnce()),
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
            if (!r.isSuccess)
              UiV2GameMiss(
                text: r.answer,
                translation: r.meaningTh,
                emoji: r.emoji,
              ),
        ],
        leaving: _leaving,
        onContinue: _continueV2,
        onReplay: _playAgain,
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

  Future<void> _claimRewards() async {
    if (_claiming) return;
    _claiming = true;
    if (_args.skipRewards || _isNewWordsDemo) {
      if (!mounted) return;
      setState(() {
        _rewards = const MiniGameRewardResult(
          xpEarned: 0,
          seedsEarned: 0,
          alreadyClaimed: true,
        );
        _rewardsSettled = true;
      });
      return;
    }
    try {
      final result = await ref.read(miniGameRepositoryProvider).complete(
            widget.poolId,
            correctCount: _args.correctCount,
            totalCount: _args.totalCount,
          );
      if (!mounted) return;
      setState(() => _rewards = result);
      await rememberUiV2GameBadges(ref);
      ref.invalidate(userProfileProvider);
      await refreshLearnPaths(ref);
    } catch (e) {
      debugPrint('Emoji speak reward claim failed: $e');
      if (!mounted) return;
      setState(
        () => _rewards = const MiniGameRewardResult(
          xpEarned: 0,
          seedsEarned: 0,
          alreadyClaimed: true,
        ),
      );
    }
    if (mounted) setState(() => _rewardsSettled = true);
  }

  void _playAgain() {
    final replay = _args.replayRoute ??
        (NewWordsPools.hasPool(widget.poolId)
            ? '/learn/new-words/${widget.poolId}/intro'
            : (!_args.fromWorldMap
                ? '/learn/emoji-speak/${widget.poolId}/intro'
                : null));
    if (replay != null && replay.isNotEmpty) {
      context.go(replay);
      return;
    }
    if (_args.fromWorldMap) {
      EmojiSpeakMapNode? node;
      for (final n in EmojiSpeakWorldMap.nodes) {
        if (n.poolId == widget.poolId) {
          node = n;
          break;
        }
      }
      showFoundationEmojiSpeakConfirmSheet(
        context,
        ref,
        poolId: widget.poolId,
        titleEn: node?.titleEn ?? widget.poolId,
        titleTh: node?.titleTh ?? widget.poolId,
        replacePlay: true,
      );
      return;
    }
    context.go('/learn/emoji-speak/${widget.poolId}');
  }

  void _continueLearning() {
    if (_args.skipRewards || _isNewWordsDemo) {
      _backToHome();
      return;
    }
    final foundationNext = learnPathRouteAfter(widget.poolId);
    if (foundationNext != null) {
      goLearnPathRoute(context, foundationNext);
      return;
    }
    final basicsNext = BasicsCourse.nextPathItemAfter(widget.poolId);
    if (basicsNext != null) {
      goLearnPathRoute(context, BasicsCourse.routeForItem(basicsNext));
      return;
    }
    final eeNext = EverydayEnglishCourse.nextPathItemAfter(widget.poolId);
    if (eeNext != null) {
      goLearnPathRoute(context, EverydayEnglishCourse.routeForItem(eeNext));
      return;
    }
    if (EverydayEnglishCourse.itemById(widget.poolId) != null) {
      goLearnEverydayEnglish(context);
      return;
    }
    goLearnBasics(context);
  }

  void _backToHome() {
    context.go('/train');
  }

  void _continueToWorldMap() {
    context.go('/games/emoji-speak');
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final args = _args;
    final correct = args.correctCount;
    final total = args.totalCount == 0
        ? (_isNewWords
            ? (NewWordsPools.items(widget.poolId).length.clamp(2, 4))
            : 5)
        : args.totalCount;
    // Hot reload often drops GoRouter `extra` → empty rounds. Fall back to
    // persisted perfect so the ⭐ title survives reload.
    final perfect = args.isPerfect ||
        ref.watch(emojiSpeakPerfectProvider).contains(widget.poolId);
    final xp = _rewards?.xpEarned ?? 0;
    final seeds = _rewards?.seedsEarned ?? 0;
    if (_useV2(watch: true)) return _buildV2(locale, correct, total);

    return MinigameResultView(
      theme: _isNewWords ? MinigameResultTheme.newWords : MinigameResultTheme.emojiSpeak,
      correct: correct,
      total: total,
      perfect: perfect,
      textStyle: textStyle,
      subtitle: perfect
          ? (_isNewWords
              ? (en ? 'You said all the words!' : 'พูดได้ทุกคำเลย!')
              : (en ? 'You guessed all the words!' : 'ทายถูกทุกคำเลย!'))
          : (_isNewWords
              ? (en
                  ? 'You got $correct out of $total'
                  : 'พูดได้ $correct จาก $total คำ')
              : (en
                  ? 'You got $correct out of $total'
                  : 'ทายถูก $correct จาก $total คำ')),
      xpEarned: xp,
      seedsEarned: seeds,
      detailsTitle:
          args.rounds.isEmpty ? null : (en ? 'Your words' : 'คำของคุณ'),
      details: args.rounds.isEmpty ? null : _WordsGrid(rounds: args.rounds),
      playAgainLabel: en ? 'Play Again' : 'เล่นอีกครั้ง',
      onPlayAgain: _playAgain,
      primaryLabel: args.fromWorldMap
          ? (en ? 'Continue' : 'ต่อไป')
          : (en ? 'Continue Learning' : 'เรียนต่อ'),
      onPrimary: args.fromWorldMap ? _continueToWorldMap : _continueLearning,
      secondaryLabel: args.fromWorldMap
          ? null
          : ContentLocaleResolver.learnBackToLearnLabel(locale),
      onSecondary: args.fromWorldMap ? null : _backToHome,
    );
  }
}

class _WordsGrid extends StatelessWidget {
  const _WordsGrid({required this.rounds});

  final List<EmojiSpeakRoundResult> rounds;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final round in rounds) _WordTile(round: round),
      ],
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({required this.round});

  final EmojiSpeakRoundResult round;

  @override
  Widget build(BuildContext context) {
    final ok = round.isSuccess;
    return Container(
      width: 64,
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Text(round.emoji, style: const TextStyle(fontSize: 26)),
          const SizedBox(height: 4),
          Text(
            round.answer,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.latin(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          if (round.meaningTh.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              round.meaningTh,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.thai(
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Icon(
            ok ? Icons.check_circle_rounded : Icons.lightbulb_rounded,
            size: 16,
            color: ok ? AppColors.accentGreen : AppColors.landingYellow,
          ),
        ],
      ),
    );
  }
}
