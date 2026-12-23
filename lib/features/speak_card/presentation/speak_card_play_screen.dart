import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/reveal_hold.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/spoken_count.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../tap_mode/tap_answer_board.dart';
import '../../tap_mode/tap_mode.dart';
import '../../emoji_speak/domain/emoji_speak_endless_pools.dart';
import '../../emoji_speak/domain/emoji_speak_match.dart';
import '../data/word_cards_leaderboard.dart';
import '../data/word_cards_progress.dart';
import '../domain/speak_card_rules.dart';
import 'speak_card_routes.dart';
import 'speak_card_theme.dart';

enum _Phase {
  preview,
  guess,
  preparing,
  listening,
  evaluating,
  success,
  reveal
}

/// Memorise the cards, then say the word of the one that stays.
/// Layout follows New Words: tinted "learn" look, cream "recall" look.
class SpeakCardPlayScreen extends ConsumerStatefulWidget {
  const SpeakCardPlayScreen({
    super.key,
    required this.mode,
    this.packId,
    this.items,
    this.reviewPoolId,
  });

  final SpeakCardMode mode;

  /// Classic: the topic pack to play (Emoji Speak world-map stage id).
  final String? packId;

  /// Learning-path review: the chapter's words (from the API).
  final List<EndlessItem>? items;

  /// Learning-path review pool; completing the round completes the node.
  final String? reviewPoolId;

  @override
  ConsumerState<SpeakCardPlayScreen> createState() =>
      _SpeakCardPlayScreenState();
}

class _SpeakCardPlayScreenState extends ConsumerState<SpeakCardPlayScreen> {
  final _random = Random();
  late final SpeakCardPack? _pack =
      widget.packId == null ? null : SpeakCardPack.byId(widget.packId!);
  late final SpeakCardDealer _dealer = SpeakCardDealer(
    mode: widget.mode,
    packItems: _endless ? null : (widget.items ?? _pack?.items),
    random: _random,
  );
  late final int _classicTurns = SpeakCardRules.classicTurnCount(_random);
  final AudioPlayer _sfxPlayer = AudioPlayer();

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;
  MicSessionFlow? _micSession;
  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  final List<SpeakCardTurnResult> _results = [];
  late SpeakCardTurn _turn;
  _Phase _phase = _Phase.preview;
  int _turnIndex = 0;
  int _score = 0;
  int _lives = SpeakCardRules.startingLives;
  int _tries = 0;
  int _speakingIndex = -1;
  String? _heard;
  bool _heardOk = false;
  String? _sttError;
  int _speakToken = 0;
  Timer? _advanceTimer;
  final _revealHold = RevealHold();

  bool get _endless => widget.mode == SpeakCardMode.endless;

  // Tap Mode ("ไม่สะดวกพูด"): this game only, not Endless (leaderboard).
  // Chips = the words of the cards just memorised (the turn's cards).
  bool _tapOn = false;
  String _tapBuilt = '';
  int _tapBuiltTurn = -1;
  List<String> _tapChips = const [];
  int _tapChipsTurn = -1;

  bool get _tapAllowed => !_endless && ref.watch(tapModeAvailableProvider);

  List<String> _chipsForTurn() {
    if (_tapChipsTurn != _turnIndex) {
      final seen = <String>{};
      final words = [
        for (final c in _turn.cards)
          if (seen.add(c.answer.toLowerCase())) c.answer,
      ];
      words.shuffle(Random(_turnIndex * 7919 + words.join().hashCode));
      _tapChips = words;
      _tapChipsTurn = _turnIndex;
    }
    return _tapChips;
  }

  void _toggleTap() {
    final on = !_tapOn;
    setState(() => _tapOn = on);
    unawaited(ref.read(analyticsServiceProvider).log('tap_mode_toggle', {
      'screen': 'word_cards',
      'on': on ? 'true' : 'false',
    }));
  }

  /// "ตรวจคำตอบ": same rules as speaking (tries, reveal), exact word only.
  void _checkTap() {
    if (_phase != _Phase.guess || _tapBuiltTurn != _turnIndex) return;
    final built = _tapBuilt.trim();
    if (built.isEmpty) return;
    final card = _turn.target;
    final passed = [card.answer, ...card.acceptedAnswers]
        .any((a) => tapKey(a) == tapKey(built));
    reportAnswerMode(
      ref.read,
      kind: AnswerKind.wordCards,
      tapped: true,
      correct: passed,
      contentId: widget.reviewPoolId ?? widget.packId,
    );
    _tries += 1;
    if (passed) {
      _onCorrect(built);
    } else if (_tries < SpeakCardRules.maxTries) {
      playWrongWarningHaptic();
      setState(() {
        _heard = built;
        _heardOk = false;
        _tapBuilt = '';
        _tapBuiltTurn = -1;
      });
    } else {
      _onMissed(built);
    }
  }
  bool get _review => widget.reviewPoolId != null;
  bool _finishing = false;
  bool get _recall => _phase != _Phase.preview;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _turn = _dealTurn();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      warmUpMiniGameMic(ref);
      unawaited(_readCardsAloud());
      unawaited(_recordPlay());
    });
  }

  Future<void> _recordPlay() async {
    final poolId = widget.reviewPoolId ?? widget.packId;
    if (poolId == null) return;
    try {
      final repo = ref.read(miniGameRepositoryProvider);
      if (_review) {
        await repo.startWordCardsPack(poolId);
      }
      await repo.recordWordCardsPlay(poolId);
    } catch (e) {
      debugPrint('Word Cards play ping failed: $e');
    }
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _revealHold.cancel();
    _speakToken++;
    unawaited(_sfxPlayer.dispose());
    unawaited(_container.read(ttsServiceProvider).stop());
    super.dispose();
  }

  SpeakCardTurn _dealTurn() => _dealer.deal(
        count: _endless
            ? SpeakCardRules.cardsForEndlessScore(_score)
            : SpeakCardRules.cardsForClassicTurn(_turnIndex),
        score: _score,
      );

  // ─── Preview ──────────────────────────────────────────────────────────

  /// Reads each card once, left to right. Stops when the learner moves on.
  Future<void> _readCardsAloud() async {
    final token = ++_speakToken;
    for (var i = 0; i < _turn.cards.length; i++) {
      if (!mounted || token != _speakToken || _phase != _Phase.preview) break;
      setState(() => _speakingIndex = i);
      await _speak(_turn.cards[i].answer);
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (mounted && token == _speakToken) setState(() => _speakingIndex = -1);
  }

  Future<void> _speak(String text) {
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    unawaited(
      ref
          .read(ttsServiceProvider)
          .speak(text, onComplete: finish)
          .catchError((_) => finish()),
    );
    return done.future.timeout(const Duration(seconds: 3), onTimeout: () {});
  }

  void _onCardTapInPreview(EndlessItem card) {
    _speakToken++;
    setState(() => _speakingIndex = -1);
    unawaited(ref.read(ttsServiceProvider).speak(card.answer));
  }

  void _startGuess() {
    _speakToken++;
    unawaited(ref.read(ttsServiceProvider).stop());
    setState(() {
      _phase = _Phase.guess;
      _speakingIndex = -1;
      _tries = 0;
      _heard = null;
      _sttError = null;
    });
  }

  // ─── Speaking ─────────────────────────────────────────────────────────

  Future<void> _startListening() async {
    if (_phase != _Phase.guess) return;
    logMicPressed(ref, 'speak_card');
    setState(() {
      _phase = _Phase.preparing;
      _sttError = null;
    });
    final flow = _micFlow;
    try {
      final ok = await flow.begin(
        onPhaseChanged: (phase) {
          if (!mounted) return;
          setState(() {
            switch (phase) {
              case MicSessionPhase.listening:
                _phase = _Phase.listening;
              case MicSessionPhase.idle:
                if (_phase == _Phase.preparing) _phase = _Phase.guess;
              case MicSessionPhase.preparing:
                break;
            }
          });
        },
      );
      if (!ok || !mounted) return;
      if (flow.consumeReleasePending()) await _stopListening();
    } catch (_) {
      if (mounted) setState(() => _phase = _Phase.guess);
    }
  }

  Future<void> _stopListening() async {
    if (_phase == _Phase.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_phase != _Phase.listening) return;
    setState(() => _phase = _Phase.evaluating);

    final card = _turn.target;
    try {
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
        expectedWords: [
          for (final c in _turn.cards) c.answer,
          ...card.acceptedAnswers,
        ],
        likelyPhrase: sttLikelyPhraseForEmojiSpeak(card.answer),
      );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);
      final passed = matchesEmojiSpeakAccepted(
        transcript,
        answer: card.answer,
        acceptedAnswers: card.acceptedAnswers,
      );
      if (!_endless) {
        reportAnswerMode(
          ref.read,
          kind: AnswerKind.wordCards,
          tapped: false,
          correct: passed,
          contentId: widget.reviewPoolId ?? widget.packId,
        );
      }
      _tries += 1;
      if (passed) {
        _onCorrect(transcript);
      } else if (_tries < SpeakCardRules.maxTries) {
        playWrongWarningHaptic();
        setState(() {
          _heard = transcript;
          _heardOk = false;
          _phase = _Phase.guess;
        });
      } else {
        _onMissed(transcript);
      }
    } on SttException catch (e) {
      if (!mounted) return;
      setState(() {
        _sttError = e.message;
        _phase = _Phase.guess;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sttError = ContentLocaleResolver.wordCardsSttMiss(
          ref.read(contentLocaleProvider),
        );
        _phase = _Phase.guess;
      });
    }
  }

  void _onCorrect(String transcript) {
    final card = _turn.target;
    final packId = widget.packId;
    if (!_endless && !_review && packId != null) {
      unawaited(ref
          .read(wordCardsProgressProvider.notifier)
          .recordCorrect(packId, card.answer)
          .catchError((Object error) {
        debugPrint('Word Cards progress save failed: $error');
      }));
    }
    _results.add(
      SpeakCardTurnResult(card: card, success: true, firstTry: _tries == 1),
    );
    setState(() {
      _heard = transcript;
      _heardOk = true;
      _phase = _Phase.success;
      _score += 1;
    });
    playCorrectSuccessHaptic();
    unawaited(playCorrectSuccessSfx(_sfxPlayer));
    unawaited(ref.read(ttsServiceProvider).speak(card.answer));
    _advanceAfter(1400);
  }

  void _onMissed(String transcript) {
    final card = _turn.target;
    _results.add(SpeakCardTurnResult(card: card, success: false));
    playWrongWarningHaptic();
    setState(() {
      _heard = transcript;
      _heardOk = false;
      _phase = _Phase.reveal;
      if (_endless) _lives -= 1;
    });
    final speech = ref.read(ttsServiceProvider).speak(card.answer);
    if (_endless) {
      unawaited(speech);
      _advanceAfter(2000);
      return;
    }
    _revealHold.start(speech: speech, then: () => unawaited(_nextTurn()));
  }

  void _advanceAfter(int ms) {
    _advanceTimer?.cancel();
    _advanceTimer =
        Timer(Duration(milliseconds: ms), () => unawaited(_nextTurn()));
  }

  Future<void> _saveEndlessScore() async {
    final prefs = ref.read(sharedPreferencesProvider);
    final previous = prefs.getInt(SpeakCardRoutes.endlessBestKey) ?? 0;
    if (_score > previous) {
      await prefs.setInt(SpeakCardRoutes.endlessBestKey, _score);
    }
    try {
      await submitWordCardsEndlessScore(ref, score: _score);
    } catch (e) {
      debugPrint('Word Cards Endless score submit failed: $e');
    }
  }

  Future<void> _completeReview() async {
    final poolId = widget.reviewPoolId;
    if (poolId == null) return;
    try {
      await ref.read(miniGameRepositoryProvider).complete(
            poolId,
            correctCount: _results.where((r) => r.success).length,
            totalCount: _results.length,
          );
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      debugPrint('Word Cards review complete failed: $e');
    }
  }

  Future<void> _nextTurn() async {
    if (!mounted) return;
    final over = _endless ? _lives <= 0 : _turnIndex + 1 >= _classicTurns;
    if (over) {
      if (_finishing) return;
      _finishing = true;
      if (_endless) await _saveEndlessScore();
      await _completeReview();
      if (!mounted) return;
      context.go(
        SpeakCardRoutes.result,
        extra: SpeakCardResultArgs(
          mode: widget.mode,
          turns: _results,
          packId: _endless || _review ? null : widget.packId,
          reviewPoolId: widget.reviewPoolId,
        ),
      );
      return;
    }
    setState(() {
      _turnIndex += 1;
      _turn = _dealTurn();
      _phase = _Phase.preview;
      _tries = 0;
      _heard = null;
      _sttError = null;
    });
    unawaited(_readCardsAloud());
  }

  // ─── UI ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    if (!_endless && _pack == null && widget.items == null) {
      return Scaffold(
        backgroundColor: SpeakCardColors.previewBg,
        appBar: AppBar(backgroundColor: SpeakCardColors.previewBg),
        body: Center(
          child: Text(
            ContentLocaleResolver.wordCardsPackMissing(locale),
            style: textStyle(fontSize: 16, color: AppColors.mutedGray),
          ),
        ),
      );
    }

    final look = _recall ? SpeakCardLook.recall : SpeakCardLook.learn;
    final chip = _endless
        ? '♾️ ENDLESS'
        : _review
            ? ContentLocaleResolver.wordCardsReviewChip(locale)
            : '🃏 ${(_pack?.titleFor(english: en) ?? 'Word Cards').toUpperCase()}';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      color: look.background,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: _PlayHeader(
                  label: _endless
                      ? ContentLocaleResolver.wordCardsScore(locale, _score)
                      : '${_turnIndex + 1} / $_classicTurns',
                  textStyle: textStyle,
                  step: _endless ? null : _turnIndex + 1,
                  total: _classicTurns,
                  look: look,
                  lives: _endless ? _lives : null,
                  onBack: () => _review
                      ? (context.canPop()
                          ? context.pop()
                          : context.go('/train'))
                      : context.go(SpeakCardRoutes.hub),
                ),
              ),
              _TopicChip(label: chip, background: look.chip),
              Expanded(
                child: _recall
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                        child: Column(
                          children: [
                            _GuessCard(
                              locale: locale,
                              card: _turn.target,
                              phase: _phase,
                              tries: _tries,
                              onSpeak: () => unawaited(
                                ref
                                    .read(ttsServiceProvider)
                                    .speak(_turn.target.answer),
                              ),
                            ),
                            if ((_heard ?? '').trim().isNotEmpty) ...[
                              const SizedBox(height: 14),
                              _HeardPill(text: _heard!.trim(), ok: _heardOk),
                            ],
                          ],
                        ),
                      )
                    : _PreviewGrid(
                        locale: locale,
                        turn: _turn,
                        speakingIndex: _speakingIndex,
                        onTap: _onCardTapInPreview,
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                child: _recall ? _micArea(locale) : _readyButton(locale),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _readyButton(ContentLocale locale) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: SpeakCardColors.primaryDark, offset: Offset(0, 4)),
          ],
        ),
        child: FilledButton(
          onPressed: _startGuess,
          style: FilledButton.styleFrom(
            backgroundColor: SpeakCardColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: Text(
            ContentLocaleResolver.wordCardsReady(locale),
            style: textStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _micArea(ContentLocale locale) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    final note = switch (_phase) {
      _Phase.success => ContentLocaleResolver.wordCardsCorrect(locale),
      _Phase.reveal => ContentLocaleResolver.wordCardsMissed(locale),
      _Phase.listening => 'Listening...',
      _Phase.evaluating => ContentLocaleResolver.wordCardsHearing(locale),
      _ => _sttError ??
          (_tries > 0
              ? ContentLocaleResolver.wordCardsTryAgainHint(locale)
              : ContentLocaleResolver.wordCardsHoldSpeak(locale)),
    };
    final micWidget = _phase == _Phase.evaluating
        ? const SizedBox(
            width: 84,
            height: 84,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.bananaYellow,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(26),
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: AppColors.white,
                ),
              ),
            ),
          )
        : HoldToSpeakMicButton(
            size: 84,
            idleColor: AppColors.bananaYellow,
            phase: holdToSpeakPhase(
              isPreparing: _phase == _Phase.preparing,
              isListening: _phase == _Phase.listening,
            ),
            enabled: _phase == _Phase.guess ||
                _phase == _Phase.preparing ||
                _phase == _Phase.listening,
            onLongPressStart: () => unawaited(_startListening()),
            onLongPressEnd: () => unawaited(_stopListening()),
          );
    final tapOn = _tapAllowed && _tapOn;
    return Column(
      children: [
        if (tapOn) ...[
          TapAnswerBoard(
            key: ValueKey('word-cards-tap-$_turnIndex-$_tries'),
            chips: _chipsForTurn(),
            enabled: _phase == _Phase.guess,
            onChanged: (text) => setState(() {
              _tapBuilt = text;
              _tapBuiltTurn = _turnIndex;
            }),
          ),
          const SizedBox(height: 12),
          TapModeCheckBar(
            onCheck: _phase == _Phase.guess &&
                    _tapBuiltTurn == _turnIndex &&
                    _tapBuilt.trim().isNotEmpty
                ? _checkTap
                : null,
            onBackToSpeaking: _toggleTap,
          ),
        ] else
          TapModeSpeakBar(
            mic: micWidget,
            onTapMode: _tapAllowed ? _toggleTap : null,
            toggleEnabled: _phase == _Phase.guess,
          ),
        const SizedBox(height: 10),
        Text(
          tapOn && _phase == _Phase.guess && _tries == 0
              ? 'แตะคำของการ์ดใบนี้ แล้วกดตรวจคำตอบ'
              : note,
          textAlign: TextAlign.center,
          style: textStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _phase == _Phase.success
                ? SpeakCardColors.correct
                : _phase == _Phase.reveal
                    ? SpeakCardColors.wrong
                    : AppColors.mutedGray,
          ),
        ),
      ],
    );
  }
}

class _PlayHeader extends StatelessWidget {
  const _PlayHeader({
    required this.label,
    required this.textStyle,
    required this.step,
    required this.total,
    required this.look,
    required this.onBack,
    this.lives,
  });

  final String label;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) textStyle;

  /// Classic only: filled segments.
  final int? step;
  final int total;
  final SpeakCardLook look;
  final int? lives;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    const side = 72.0;
    return Row(
      children: [
        SizedBox(
          width: side,
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              style: IconButton.styleFrom(
                foregroundColor: SpeakCardColors.navy,
                minimumSize: const Size(40, 40),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 26),
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                label,
                style: textStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: SpeakCardColors.navy,
                ),
              ),
              if (step != null) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: 148,
                  child: Row(
                    children: [
                      for (var i = 0; i < total; i++) ...[
                        if (i > 0) const SizedBox(width: 3),
                        Expanded(
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: i < step!
                                  ? look.progress
                                  : look.progressTrack,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(
          width: side,
          child: lives == null
              ? null
              : Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < SpeakCardRules.startingLives; i++)
                      Icon(
                        i < lives!
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                        color: SpeakCardColors.wrong,
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.label, required this.background});

  final String label;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 450),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTheme.latin(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: SpeakCardColors.navy,
        ),
      ),
    );
  }
}

/// Learn look: the cards to remember (emoji, word, yellow rule, Thai).
class _PreviewGrid extends StatelessWidget {
  const _PreviewGrid({
    required this.locale,
    required this.turn,
    required this.speakingIndex,
    required this.onTap,
  });

  final ContentLocale locale;
  final SpeakCardTurn turn;
  final int speakingIndex;
  final ValueChanged<EndlessItem> onTap;

  @override
  Widget build(BuildContext context) {
    final count = turn.cards.length;
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    return Column(
      children: [
        const SizedBox(height: 16),
        Text(
          ContentLocaleResolver.wordCardsMemorise(locale, count),
          style: textStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: SpeakCardColors.navy,
          ),
        ),
        Text(
          ContentLocaleResolver.wordCardsTapToHear(locale),
          style: textStyle(fontSize: 12, color: AppColors.mutedGray),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = 10.0;
              final perRow = count <= 3 ? count : 3;
              final width =
                  ((constraints.maxWidth - 48 - gap * (perRow - 1)) / perRow)
                      .clamp(80.0, 130.0);
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (var i = 0; i < count; i++)
                        _WordCard(
                          card: turn.cards[i],
                          width: width,
                          speaking: i == speakingIndex,
                          onTap: () => onTap(turn.cards[i]),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.card,
    required this.width,
    required this.speaking,
    required this.onTap,
  });

  final EndlessItem card;
  final double width;
  final bool speaking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: speaking ? const Offset(0, -0.03) : Offset.zero,
      duration: const Duration(milliseconds: 200),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: width,
          height: width * 1.35,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color:
                  speaking ? SpeakCardLook.learn.progress : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: width * 0.44,
                width: double.infinity,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: Text(
                    card.emoji,
                    style: AppTheme.emoji(width * 0.34).copyWith(height: 1),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  card.answer,
                  style: AppTheme.latin(
                    fontSize: width > 110 ? 18 : 16,
                    fontWeight: FontWeight.w800,
                    color: SpeakCardColors.navy,
                  ),
                ),
              ),
              Container(
                width: 28,
                height: 3,
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.bananaYellow,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  card.meaningTh,
                  style:
                      AppTheme.thai(fontSize: 13, color: AppColors.mutedGray),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recall look: one card (New Words prompt card) — emoji, Thai, then speak.
class _GuessCard extends StatelessWidget {
  const _GuessCard({
    required this.locale,
    required this.card,
    required this.phase,
    required this.tries,
    required this.onSpeak,
  });

  final ContentLocale locale;
  final EndlessItem card;
  final _Phase phase;
  final int tries;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final textStyle = ContentLocaleResolver.isEnglish(locale)
        ? AppTheme.latin
        : AppTheme.thai;
    final ok = phase == _Phase.success;
    final bad = phase == _Phase.reveal;
    final done = ok || bad;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 280),
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.wordCardsRemember(locale),
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: SpeakCardColors.navy,
                  ),
                ),
              ),
              // Hidden until answered so it can't give the word away.
              SizedBox(
                width: 44,
                height: 44,
                child: done
                    ? IconButton(
                        onPressed: onSpeak,
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.volume_up_rounded, size: 26),
                        color: SpeakCardColors.navy,
                      )
                    : null,
              ),
            ],
          ),
          SizedBox(
            width: 88,
            height: 88,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.contain,
                  child: Text(
                    card.emoji,
                    style: AppTheme.emoji(56).copyWith(height: 1),
                  ),
                ),
                if (done)
                  Positioned(
                    right: 0,
                    bottom: 2,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: ok
                            ? SpeakCardColors.correct
                            : SpeakCardColors.wrong,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.white, width: 2),
                      ),
                      child: Icon(
                        ok ? Icons.check_rounded : Icons.close_rounded,
                        size: 14,
                        color: AppColors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            card.meaningTh,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: SpeakCardColors.navy,
              height: 1.25,
            ),
          ),
          Container(
            width: 48,
            height: 3,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.bananaYellow,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (done)
            Text(
              card.answer.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: ok ? SpeakCardColors.correct : SpeakCardColors.wrong,
              ),
            )
          else ...[
            Text(
              ContentLocaleResolver.wordCardsSayEnglish(locale),
              style: textStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.mutedGray,
              ),
            ),
            if (tries > 0) ...[
              const SizedBox(height: 14),
              Text(
                '💡 ${SpeakCardRules.hintFor(card.answer)}',
                textAlign: TextAlign.center,
                style: AppTheme.latin(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: SpeakCardColors.navy,
                  letterSpacing: 1,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _HeardPill extends StatelessWidget {
  const _HeardPill({required this.text, required this.ok});

  final String text;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final color = ok ? SpeakCardColors.correct : SpeakCardColors.wrong;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mic, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.latin(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            ok ? Icons.check_rounded : Icons.close_rounded,
            size: 18,
            color: color,
          ),
        ],
      ),
    );
  }
}
