import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../domain/speak_card_rules.dart';
import 'speak_card_routes.dart';
import 'speak_card_theme.dart';
import 'widgets/word_cards_confirm_sheet.dart';
import '../data/word_cards_leaderboard.dart';

class SpeakCardResultScreen extends ConsumerStatefulWidget {
  const SpeakCardResultScreen({super.key, this.args});

  final SpeakCardResultArgs? args;

  @override
  ConsumerState<SpeakCardResultScreen> createState() =>
      _SpeakCardResultScreenState();
}

class _SpeakCardResultScreenState extends ConsumerState<SpeakCardResultScreen> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;
  int _previousBest = 0;

  /// Endless: this week's rank after submitting (null while loading / offline).
  int? _rank;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
    });
    final args = widget.args;
    if (args == null) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final correct = args.correctCount;
    if (args.mode == SpeakCardMode.endless) {
      _previousBest = prefs.getInt(SpeakCardRoutes.endlessBestKey) ?? 0;
      if (correct > _previousBest) {
        unawaited(prefs.setInt(SpeakCardRoutes.endlessBestKey, correct));
      }
      if (correct > 0 || args.turns.isNotEmpty) {
        unawaited(_submitEndless(correct));
      }
      return;
    }
    if (args.turns.isEmpty) return;
    final packId = args.packId;
    if (packId == null) return;
    final key = SpeakCardRoutes.packBestKey(packId);
    final previous = int.tryParse(
          (prefs.getString(key) ?? '').split('/').first,
        ) ??
        -1;
    if (correct > previous) {
      unawaited(prefs.setString(key, '$correct/${args.turns.length}'));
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
      debugPrint('Word Cards result BGM failed: $e');
    }
  }

  Future<void> _submitEndless(int score) async {
    try {
      final rank = await submitWordCardsEndlessScore(ref, score: score);
      if (mounted) setState(() => _rank = rank);
    } catch (e) {
      debugPrint('Word Cards Endless score submit failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args ??
        const SpeakCardResultArgs(mode: SpeakCardMode.classic, turns: []);
    final endless = args.mode == SpeakCardMode.endless;
    final correct = args.correctCount;
    final total = args.turns.length;
    final newBest = endless && correct > _previousBest && correct > 0;
    final packId = args.packId;
    final reviewPoolId = args.reviewPoolId;
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final rank = _rank ??
        ref.watch(wordCardsLeaderboardProvider).valueOrNull?.me?.rank;

    return MinigameResultView(
      theme: MinigameResultTheme.speakCard,
      correct: correct,
      total: total == 0 ? 1 : total,
      perfect: !endless && total > 0 && correct == total,
      textStyle: textStyle,
      scoreLabel: endless ? '$correct' : null,
      subtitle: endless
          ? ContentLocaleResolver.wordCardsResultEndless(
              locale,
              correct: correct,
              newBest: newBest,
            )
          : correct == total && total > 0
              ? ContentLocaleResolver.wordCardsResultAll(locale)
              : ContentLocaleResolver.wordCardsResultPartial(
                  locale,
                  correct,
                  total,
                ),
      extra: endless && rank != null
          ? Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  ContentLocaleResolver.wordCardsWeeklyRank(locale, rank),
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: SpeakCardColors.navy,
                  ),
                ),
              ),
            )
          : null,
      detailsTitle: args.turns.isEmpty
          ? null
          : ContentLocaleResolver.wordCardsYourWords(locale),
      details: args.turns.isEmpty ? null : _TurnList(turns: args.turns),
      playAgainLabel: ContentLocaleResolver.emojiSpeakPlayAgain(locale),
      onPlayAgain: () {
        if (reviewPoolId != null) {
          context.go(SpeakCardRoutes.review(reviewPoolId));
          return;
        }
        if (endless || packId == null) {
          context.go(SpeakCardRoutes.endless);
          return;
        }
        final pack = SpeakCardPack.byId(packId);
        if (pack == null) {
          context.go(SpeakCardRoutes.classic(packId));
          return;
        }
        showWordCardsConfirmSheet(
          context,
          ref,
          pack: pack,
          replacePlay: true,
        );
      },
      primaryLabel: ContentLocaleResolver.wordCardsContinue(locale),
      onPrimary: () => context.go(
        reviewPoolId != null ? '/train' : SpeakCardRoutes.hub,
      ),
    );
  }
}

/// Same word tiles as the New Words / Emoji Speak result (tap to hear).
class _TurnList extends ConsumerWidget {
  const _TurnList({required this.turns});

  final List<SpeakCardTurnResult> turns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        for (final t in turns)
          GestureDetector(
            onTap: () =>
                unawaited(ref.read(ttsServiceProvider).speak(t.card.answer)),
            child: Container(
              width: 64,
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F7F9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  Text(t.card.emoji, style: const TextStyle(fontSize: 26)),
                  const SizedBox(height: 4),
                  Text(
                    t.card.answer,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.latin(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                  if (t.card.meaningTh.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      t.card.meaningTh,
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
                    t.success
                        ? Icons.check_circle_rounded
                        : Icons.lightbulb_rounded,
                    size: 16,
                    color: t.success
                        ? AppColors.accentGreen
                        : AppColors.landingYellow,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
