import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/spoken_count.dart';
import '../../../core/stt_word_log.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../lesson_rating/presentation/lesson_rating_screen.dart';
import '../../membership/membership_providers.dart';
import '../../settings/domain/rate_app.dart';
import '../../minigames/domain/minigame_play_intro.dart';
import '../../minigames/minigame_play_start.dart';
import '../domain/emoji_speak_economy.dart';
import '../domain/emoji_speak_endless_pools.dart';
import '../domain/emoji_speak_endless_progress.dart';
import '../domain/emoji_speak_endless_rules.dart';
import '../domain/emoji_speak_event_themes.dart';
import '../../events/data/events_repository.dart';
import '../../events/domain/event_models.dart';
import '../domain/emoji_speak_match.dart';
import 'widgets/emoji_speak_confirm_sheet.dart' show emojiSpeakEndlessPoolId;

enum _EndlessStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  reveal,
  timeoutFlash,
  gameOver,
}

/// Endless challenge: 8s rounds, 3 lives, score bands, dynamic letter hints.
class EmojiSpeakEndlessScreen extends ConsumerStatefulWidget {
  const EmojiSpeakEndlessScreen({super.key});

  @override
  ConsumerState<EmojiSpeakEndlessScreen> createState() =>
      _EmojiSpeakEndlessScreenState();
}

class _EmojiSpeakEndlessScreenState
    extends ConsumerState<EmojiSpeakEndlessScreen>
    with TickerProviderStateMixin {
  static const _bg = Color(0xFFF7F7F7);
  static const _timerTrack = Color(0xFFE8E8E8);
  static const _timerBanana = Color(0xFFFFD93D);
  static const _timerOrange = Color(0xFFFF9800);
  static const _timerRed = Color(0xFFE53935);

  final AudioPlayer _sfxPlayer = AudioPlayer();

  int _score = 0;
  int _lives = EmojiSpeakEndlessRules.startingLives;
  int _meaningHintsLeft = EmojiSpeakEndlessRules.maxMeaningHints;
  bool _showMeaningHint = false;
  EndlessItem? _current;
  String _hint = '';
  String? _transcript;
  _EndlessStatus _status = _EndlessStatus.idle;
  bool _newHighScore = false;
  bool _loaded = false;
  int? _leaderboardRank;

  Timer? _roundTimer;
  Timer? _advanceTimer;
  late final AnimationController _countdown;
  late final AnimationController _pulse;
  MicSessionFlow? _micSession;
  List<EndlessItem> _learned = const [];
  final Set<String> _usedAnswers = {};

  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  int get _roundSeconds => EmojiSpeakEndlessRules.roundSecondsForScore(_score);

  int get _secondsLeft {
    final remaining = (1.0 - _countdown.value) * _roundSeconds;
    return remaining.ceil().clamp(0, _roundSeconds);
  }

  bool get _timerFrozen =>
      _status == _EndlessStatus.evaluating ||
      _status == _EndlessStatus.success ||
      _status == _EndlessStatus.reveal ||
      _status == _EndlessStatus.timeoutFlash;

  Color get _ringColor {
    return switch (_status) {
      _EndlessStatus.success => AppColors.accentGreen,
      _EndlessStatus.reveal || _EndlessStatus.timeoutFlash => _timerRed,
      _ => _countdownColorForSeconds(_secondsLeft),
    };
  }

  static Color _countdownColorForSeconds(int secondsLeft) {
    if (secondsLeft <= 1) return _timerRed;
    if (secondsLeft <= 3) return _timerOrange;
    return _timerBanana; // 4–8s
  }

  double get _ringProgress {
    if (_status == _EndlessStatus.success ||
        _status == _EndlessStatus.reveal ||
        _status == _EndlessStatus.timeoutFlash) {
      return 1.0;
    }
    return (1.0 - _countdown.value).clamp(0.0, 1.0);
  }

  bool get _shouldPulse {
    if (_status == _EndlessStatus.timeoutFlash) return true;
    if (_timerFrozen) return false;
    return _secondsLeft <= 1;
  }

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _countdown = AnimationController(
      vsync: this,
      duration: Duration(
        seconds: EmojiSpeakEndlessRules.maxRoundSeconds,
      ),
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _countdown.addListener(_syncPulse);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
      warmUpMiniGameMic(ref);
    });
  }

  void _syncPulse() {
    final want = _shouldPulse;
    if (want && !_pulse.isAnimating) {
      unawaited(_pulse.repeat(reverse: true));
    } else if (!want && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    _advanceTimer?.cancel();
    _countdown.removeListener(_syncPulse);
    _countdown.dispose();
    _pulse.dispose();
    unawaited(_sfxPlayer.dispose());
    unawaited(_container.read(ttsServiceProvider).stop());
    super.dispose();
  }

  /// Event theme (`topicId` of the active Emoji Speak event), e.g. Christmas.
  String? _themeId;
  List<EndlessItem>? _themeDeck;

  /// Christmas night look (event topic `christmas`): deep green, snow,
  /// white timer face, gold label.
  bool get _night => _themeId == EmojiSpeakEventThemes.christmasId;
  Color get _bgNow => _night ? const Color(0xFF123B2C) : _bg;
  Color get _trackNow => _night ? const Color(0xFF2C5A47) : _timerTrack;
  Color get _inkNow => _night ? Colors.white : AppColors.charcoal;
  Color get _mutedNow => _night ? const Color(0xFFB9D3C7) : AppColors.mutedGray;

  void _bootstrap() {
    _learned = EmojiSpeakEndlessPools.allLearnedPacks();
    final forcedTheme = ref.read(emojiSpeakDebugThemeProvider);
    final forcedDeck = EmojiSpeakEventThemes.deckFor(forcedTheme);
    if (forcedDeck != null) {
      _themeId = forcedTheme;
      _themeDeck = forcedDeck;
    }
    // Events load async: pick the theme up as soon as they arrive (later
    // rounds use it; the run never switches back).
    ref.listenManual<ActiveEvent?>(
      eventForGameProvider('emoji_speak_endless'),
      (_, event) {
        final deck = EmojiSpeakEventThemes.deckFor(event?.topicId);
        if (deck == null || !mounted || _themeDeck != null) return;
        setState(() {
          _themeId = event?.topicId;
          _themeDeck = deck;
        });
      },
      fireImmediately: true,
    );
    setState(() => _loaded = true);
    _dealNext();
  }

  void _dealNext() {
    _roundTimer?.cancel();
    final deck = _themeDeck;
    final themed = deck == null
        ? null
        : EmojiSpeakEventThemes.pick(
            deck: deck,
            score: _score,
            recent: {
              ..._usedAnswers,
              if (_current != null) _current!.answer.trim().toLowerCase(),
            },
          );
    final item = themed ??
        EmojiSpeakEndlessPools.dealNext(
          score: _score,
          learned: _learned,
          lastAnswer: _current?.answer,
          recentAnswers: _usedAnswers,
        );
    _usedAnswers.add(item.answer.trim().toLowerCase());
    // Reset cycle when we've seen most of the active deck for this band.
    final bandSize = _approxBandDeckSize();
    if (bandSize > 0 && _usedAnswers.length >= bandSize) {
      _usedAnswers
        ..clear()
        ..add(item.answer.trim().toLowerCase());
    }
    final pct = EmojiSpeakEndlessRules.hintRevealPercent(_score);
    setState(() {
      _current = item;
      _hint = EmojiSpeakEndlessRules.buildLetterHint(item.answer, pct);
      _transcript = null;
      _showMeaningHint = false;
      _status = _EndlessStatus.idle;
    });
    _startRoundTimer();
  }

  int _approxBandDeckSize() {
    final tiers = EmojiSpeakEndlessRules.tiersForScore(_score);
    final keys = <String>{};
    for (final tier in tiers) {
      for (final i in EmojiSpeakEndlessPools.deckForTier(
        tier,
        learned: _learned,
      )) {
        keys.add(i.answer.trim().toLowerCase());
      }
    }
    return keys.length;
  }

  void _startRoundTimer() {
    _pulse
      ..stop()
      ..value = 0;
    final secs = _roundSeconds;
    _countdown.duration = Duration(seconds: secs);
    _countdown
      ..stop()
      ..value = 0;
    unawaited(_countdown.forward());
    _roundTimer?.cancel();
    _roundTimer = Timer(Duration(seconds: secs), _onTimeout);
  }

  void _stopRoundTimer() {
    _roundTimer?.cancel();
    _roundTimer = null;
    _countdown.stop();
    _pulse
      ..stop()
      ..value = 0;
  }

  void _onTimeout() {
    if (!mounted) return;
    if (_status == _EndlessStatus.listening ||
        _status == _EndlessStatus.preparing ||
        _status == _EndlessStatus.evaluating ||
        _status == _EndlessStatus.gameOver ||
        _status == _EndlessStatus.success ||
        _status == _EndlessStatus.reveal) {
      if (_status == _EndlessStatus.listening ||
          _status == _EndlessStatus.preparing) {
        unawaited(_forceTimeoutWhileHolding());
      }
      return;
    }
    _applyTimeout();
  }

  Future<void> _forceTimeoutWhileHolding() async {
    try {
      await ref.read(groqSttServiceProvider).stopAndTranscribe(
        expectedWords: const [],
      );
    } catch (_) {}
    if (!mounted) return;
    _applyTimeout();
  }

  void _applyTimeout() {
    _loseLifeAndReveal(timedOut: true);
  }

  /// Wrong answer or timeout → −1 life, show answer + TTS, then next / Game Over.
  void _loseLifeAndReveal({
    required bool timedOut,
    String? transcript,
  }) {
    playWrongWarningHaptic();
    _stopRoundTimer();
    final item = _current;
    final nextLives =
        (_lives - 1).clamp(0, EmojiSpeakEndlessRules.startingLives);

    setState(() {
      _lives = nextLives;
      _transcript = transcript;
      _status = timedOut ? _EndlessStatus.timeoutFlash : _EndlessStatus.reveal;
    });
    _syncPulse();

    if (item != null) {
      unawaited(ref.read(ttsServiceProvider).speak(item.answer));
    }

    final gameOver = nextLives <= 0;
    _scheduleAdvance(
      after: timedOut ? _EndlessStatus.timeoutFlash : _EndlessStatus.reveal,
      delayMs: 1800,
      onDone: () {
        if (gameOver) {
          unawaited(_endGame());
        } else {
          _dealNext();
        }
      },
    );
  }

  Future<void> _startListening() async {
    if (_status == _EndlessStatus.preparing ||
        _status == _EndlessStatus.listening ||
        _status == _EndlessStatus.success ||
        _status == _EndlessStatus.reveal ||
        _status == _EndlessStatus.gameOver ||
        _status == _EndlessStatus.evaluating ||
        _status == _EndlessStatus.timeoutFlash) {
      return;
    }
    logMicPressed(ref, 'emoji_speak_endless');

    setState(() {
      _status = _EndlessStatus.preparing;
      _transcript = null;
    });

    final flow = _micFlow;
    try {
      final ok = await flow.begin(
        onPhaseChanged: (phase) {
          if (!mounted) return;
          setState(() {
            switch (phase) {
              case MicSessionPhase.listening:
                _status = _EndlessStatus.listening;
              case MicSessionPhase.idle:
                if (_status == _EndlessStatus.preparing) {
                  _status = _EndlessStatus.idle;
                }
              case MicSessionPhase.preparing:
                break;
            }
          });
        },
      );
      if (!ok || !mounted) return;
      if (flow.consumeReleasePending()) {
        await _stopListening();
      }
    } catch (_) {
      if (mounted) setState(() => _status = _EndlessStatus.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _EndlessStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _EndlessStatus.listening) return;

    _stopRoundTimer();
    setState(() => _status = _EndlessStatus.evaluating);

    final item = _current;
    if (item == null) return;

    try {
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
        expectedWords: [
          item.answer,
          ...item.acceptedAnswers,
        ],
        likelyPhrase: sttLikelyPhraseForEmojiSpeak(item.answer),
      );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      final passed = matchesEmojiSpeakAccepted(
        transcript,
        answer: item.answer,
        acceptedAnswers: item.acceptedAnswers,
      );
      reportSttWordAttempt(
        ref.read,
        activity: 'emoji_speak_endless',
        contentId: 'endless',
        expected: item.answer,
        heard: transcript,
        matched: passed,
      );

      if (passed) {
        setState(() {
          _transcript = transcript;
          _status = _EndlessStatus.success;
          _score += 1;
        });
        unawaited(_playSuccessSfx());
        unawaited(ref.read(ttsServiceProvider).speak(item.answer));
        _scheduleAdvance(
          after: _EndlessStatus.success,
          delayMs: 1400,
          onDone: _dealNext,
        );
        return;
      }

      // Wrong → −1 life, reveal + TTS, continue or Game Over.
      _loseLifeAndReveal(timedOut: false, transcript: transcript);
    } on SttException catch (e) {
      if (!mounted) return;
      if (e.kind == 'no_speech') {
        reportSttWordAttempt(
          ref.read,
          activity: 'emoji_speak_endless',
          contentId: 'endless',
          expected: item.answer,
          heard: '',
          matched: false,
          reason: 'no_speech',
        );
      }
      setState(() {
        _transcript = e.message;
        _status = _EndlessStatus.idle;
      });
      _resumeTimerSoft();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _transcript = 'ไม่ได้ยินเสียง — ลองอีกครั้ง';
        _status = _EndlessStatus.idle;
      });
      _resumeTimerSoft();
    }
  }

  void _scheduleAdvance({
    required _EndlessStatus after,
    required int delayMs,
    required VoidCallback onDone,
  }) {
    _advanceTimer?.cancel();
    _advanceTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || _status != after) return;
      onDone();
    });
  }

  void _resumeTimerSoft() {
    final remaining = (1.0 - _countdown.value).clamp(0.05, 1.0);
    final ms = (_roundSeconds * 1000 * remaining).round();
    _roundTimer?.cancel();
    unawaited(_countdown.animateTo(1.0, duration: Duration(milliseconds: ms)));
    _roundTimer = Timer(Duration(milliseconds: ms), _onTimeout);
  }

  Future<void> _endGame() async {
    _stopRoundTimer();
    final beat = await ref
        .read(emojiSpeakEndlessHighScoreProvider.notifier)
        .submitScore(_score);
    int? rank;
    try {
      final board = await ref
          .read(miniGameRepositoryProvider)
          .fetchEmojiSpeakEndlessWeeklyLeaderboard();
      rank = board.me?.rank;
    } catch (_) {}
    if (!mounted) return;

    final prefs = ref.read(sharedPreferencesProvider);
    if (shouldShowFeedbackPrompt(
      prefs: prefs,
      contentId: 'game_emoji_speak_endless',
    )) {
      await Navigator.of(context).push<int?>(
        MaterialPageRoute(
          builder: (_) => const LessonRatingScreen(
            lessonId: 'game_emoji_speak_endless',
          ),
        ),
      );
      if (!mounted) return;
    }

    if (!mounted) return;
    setState(() {
      _newHighScore = beat;
      _leaderboardRank = rank;
      _status = _EndlessStatus.gameOver;
    });
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  void _onMeaningHint() {
    if (_meaningHintsLeft <= 0 ||
        _showMeaningHint ||
        _current?.meaningTh.isEmpty != false) {
      return;
    }
    if (_status == _EndlessStatus.evaluating ||
        _status == _EndlessStatus.success ||
        _status == _EndlessStatus.reveal ||
        _status == _EndlessStatus.timeoutFlash) {
      return;
    }
    setState(() {
      _meaningHintsLeft -= 1;
      _showMeaningHint = true;
    });
  }

  bool _chargingRetry = false;

  /// Another run costs the same banana as starting from the intro popup.
  Future<void> _retryRun() async {
    if (_chargingRetry) return;
    _chargingRetry = true;
    final started = await startMinigamePlay(
      context: context,
      ref: ref,
      kind: MinigamePlayKind.emojiSpeak,
      itemId: emojiSpeakEndlessPoolId,
      cost: EmojiSpeakEconomy.bananaCost,
      fromHub: true,
    );
    _chargingRetry = false;
    if (!started || !mounted) return;
    _advanceTimer?.cancel();
    unawaited(ref.read(ttsServiceProvider).stop());
    setState(() {
      _score = 0;
      _lives = EmojiSpeakEndlessRules.startingLives;
      _meaningHintsLeft = EmojiSpeakEndlessRules.maxMeaningHints;
      _showMeaningHint = false;
      _newHighScore = false;
      _leaderboardRank = null;
      _current = null;
      _transcript = null;
      _status = _EndlessStatus.idle;
      _usedAnswers.clear();
    });
    _dealNext();
  }

  void _leave() {
    _advanceTimer?.cancel();
    _stopRoundTimer();
    unawaited(ref.read(ttsServiceProvider).stop());
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/games/emoji-speak');
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    if (!_loaded || _current == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_status == _EndlessStatus.gameOver) {
      return _GameOverScaffold(
        score: _score,
        highScore: ref.watch(emojiSpeakEndlessHighScoreProvider),
        rank: _leaderboardRank,
        isNewHigh: _newHighScore,
        locale: locale,
        onRetry: _retryRun,
        onLeave: _leave,
      );
    }

    final challengeMode = EmojiSpeakEndlessRules.isChallengeMode(_score);
    final item = _current!;
    final showAnswer = _status == _EndlessStatus.success ||
        _status == _EndlessStatus.reveal ||
        _status == _EndlessStatus.timeoutFlash;

    return Scaffold(
      backgroundColor: _bgNow,
      body: Stack(
        children: [
          if (_night)
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _SnowPainter()),
              ),
            ),
          SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const topPad = 12.0;
                    const bannerSlot = 28.0;
                    const bannerGap = 8.0;
                    const afterRing = 16.0;
                    const captionH = 120.0;
                    const bottomPad = 8.0;
                    const micBudget = 188.0;
                    const badgeOverhang = 18.0;
                    const maxRing = 220.0;
                    const minRing = 150.0;

                    final overhead = topPad +
                        bannerSlot +
                        bannerGap +
                        afterRing +
                        captionH +
                        bottomPad +
                        micBudget +
                        badgeOverhang;
                    final ringSize = (constraints.maxHeight - overhead)
                        .clamp(minRing, maxRing);

                    return Column(
                      children: [
                        const SizedBox(height: topPad),
                        SizedBox(
                          height: bannerSlot,
                          child: challengeMode
                              ? Text(
                                  ContentLocaleResolver.emojiSpeakChallengeMode(
                                    locale,
                                  ),
                                  textAlign: TextAlign.center,
                                  style: AppTheme.thai(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFE65100),
                                  ),
                                )
                              : _themeId != null
                                  ? Text(
                                      EmojiSpeakEventThemes.labelFor(
                                            _themeId,
                                            english: ContentLocaleResolver
                                                .isEnglish(locale),
                                          ) ??
                                          '',
                                      textAlign: TextAlign.center,
                                      style: AppTheme.thai(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _night
                                            ? const Color(0xFFFFD93D)
                                            : const Color(0xFF2E7D32),
                                      ),
                                    )
                                  : null,
                        ),
                        const SizedBox(height: bannerGap),
                        AnimatedBuilder(
                          animation: Listenable.merge([_countdown, _pulse]),
                          builder: (context, _) {
                            final showSeconds = !_timerFrozen ||
                                _status == _EndlessStatus.evaluating;
                            final resultKind = switch (_status) {
                              _EndlessStatus.success => _RingResult.success,
                              _EndlessStatus.reveal ||
                              _EndlessStatus.timeoutFlash =>
                                _RingResult.fail,
                              _ => _RingResult.none,
                            };
                            return _TimerRing(
                              size: ringSize,
                              progress: _ringProgress,
                              trackColor: _trackNow,
                              fillColor: _night ? Colors.white : null,
                              activeColor: _ringColor,
                              pulse: _shouldPulse ? _pulse.value : 0,
                              result: resultKind,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  ringSize * 0.13,
                                  ringSize * 0.11,
                                  ringSize * 0.13,
                                  ringSize * 0.18,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      height: ringSize * 0.36,
                                      width: ringSize * 0.55,
                                      child: FittedBox(
                                        fit: BoxFit.contain,
                                        child: Text(
                                          item.emoji,
                                          style: TextStyle(
                                            fontSize: ringSize * 0.33,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: ringSize * 0.02),
                                    SizedBox(
                                      height: ringSize * 0.18,
                                      child: Opacity(
                                        opacity: showSeconds ? 1 : 0,
                                        child: Text(
                                          '$_secondsLeft',
                                          style: AppTheme.latin(
                                            fontSize: ringSize * 0.16,
                                            fontWeight: FontWeight.w800,
                                            color: _secondsLeft <= 1 &&
                                                    !_timerFrozen
                                                ? _timerRed
                                                : AppColors.charcoal,
                                            height: 1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: afterRing),
                        SizedBox(
                          height: captionH,
                          child: Column(
                            children: [
                              Text(
                                showAnswer ? item.answer.toUpperCase() : _hint,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.latin(
                                  fontSize: showAnswer ? 28 : 24,
                                  fontWeight: FontWeight.w800,
                                  color: _inkNow,
                                  letterSpacing: 3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (_showMeaningHint &&
                                  !showAnswer &&
                                  item.meaningTh.isNotEmpty)
                                Text(
                                  '💡 ${item.meaningTh}',
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.thai(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: _inkNow,
                                  ),
                                ),
                              if (showAnswer && item.meaningTh.isNotEmpty)
                                Text(
                                  item.meaningTh,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.thai(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: _mutedNow,
                                  ),
                                ),
                              if (_status == _EndlessStatus.timeoutFlash &&
                                  !showAnswer)
                                Text(
                                  ContentLocaleResolver.emojiSpeakTimeUp(
                                    locale,
                                  ),
                                  style: AppTheme.thai(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFFF8A65),
                                  ),
                                ),
                              if (_transcript != null &&
                                  (_status == _EndlessStatus.success ||
                                      _status == _EndlessStatus.reveal)) ...[
                                const SizedBox(height: 8),
                                _HeardPill(
                                  text: _transcript!,
                                  success: _status == _EndlessStatus.success,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Spacer(),
                        _buildMicArea(locale),
                        const SizedBox(height: bottomPad),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: SizedBox(
        height: 52,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < EmojiSpeakEndlessRules.startingLives; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Icon(
                        i < _lives ? Icons.favorite : Icons.favorite_border,
                        size: 26,
                        color: i < _lives
                            ? const Color(0xFFE53935)
                            : (_night
                                ? const Color(0xFF7FA393)
                                : const Color(0xFFBDBDBD)),
                      ),
                    ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SCORE',
                  style: AppTheme.latin(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _mutedNow,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  '$_score',
                  style: AppTheme.latin(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: _night ? const Color(0xFFFFD93D) : AppColors.charcoal,
                    height: 1.05,
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: _leave,
                icon: const Icon(Icons.close, size: 26),
                color: _inkNow,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMicArea(ContentLocale locale) {
    final busy = _status == _EndlessStatus.evaluating ||
        _status == _EndlessStatus.success ||
        _status == _EndlessStatus.reveal ||
        _status == _EndlessStatus.timeoutFlash;
    final hintEnabled = !busy &&
        !_showMeaningHint &&
        _meaningHintsLeft > 0 &&
        (_current?.meaningTh.isNotEmpty ?? false);

    return Column(
      children: [
        if (_status != _EndlessStatus.evaluating)
          Visibility(
            visible: _status != _EndlessStatus.success &&
                _status != _EndlessStatus.reveal &&
                _status != _EndlessStatus.timeoutFlash,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: _MeaningHintButton(
              locale: locale,
              hintsLeft: _meaningHintsLeft,
              enabled: hintEnabled,
              onTap: _onMeaningHint,
            ),
          ),
        if (_status != _EndlessStatus.evaluating) const SizedBox(height: 12),
        if (_status == _EndlessStatus.evaluating) ...[
          const SizedBox(
            width: 84,
            height: 84,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _timerBanana,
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
          ),
          const SizedBox(height: 12),
          Text(
            'กำลังประเมิน...',
            style: AppTheme.thai(fontSize: 14, color: _mutedNow),
          ),
        ] else ...[
          HoldToSpeakMicButton(
            size: 84,
            idleColor: _timerBanana,
            phase: holdToSpeakPhase(
              isPreparing: _status == _EndlessStatus.preparing,
              isListening: _status == _EndlessStatus.listening,
            ),
            enabled: !busy &&
                (_status == _EndlessStatus.idle ||
                    _status == _EndlessStatus.preparing ||
                    _status == _EndlessStatus.listening),
            onLongPressStart: () => unawaited(_startListening()),
            onLongPressEnd: () => unawaited(_stopListening()),
          ),
          const SizedBox(height: 12),
          Text(
            _status == _EndlessStatus.listening
                ? 'Listening...'
                : 'Tap and speak',
            style: AppTheme.latin(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: _mutedNow,
            ),
          ),
          if (_transcript != null && _status == _EndlessStatus.idle) ...[
            const SizedBox(height: 6),
            Text(
              _transcript!,
              textAlign: TextAlign.center,
              style: AppTheme.thai(
                  fontSize: 12,
                  color: _night ? Colors.white60 : Colors.black38),
            ),
          ],
        ],
      ],
    );
  }
}

enum _RingResult { none, success, fail }

class _MeaningHintButton extends StatelessWidget {
  const _MeaningHintButton({
    required this.locale,
    required this.hintsLeft,
    required this.enabled,
    required this.onTap,
  });

  final ContentLocale locale;
  final int hintsLeft;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(28),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💡', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  ContentLocaleResolver.sayItAskHint(locale),
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.bananaYellow,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$hintsLeft',
                    style: AppTheme.latin(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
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
}

class _HeardPill extends StatelessWidget {
  const _HeardPill({required this.text, required this.success});

  final String text;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.accentGreen : const Color(0xFFE53935);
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
            success ? Icons.check_rounded : Icons.close_rounded,
            size: 18,
            color: color,
          ),
        ],
      ),
    );
  }
}

class _TimerRing extends StatelessWidget {
  const _TimerRing({
    required this.size,
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.child,
    this.fillColor,
    this.pulse = 0,
    this.result = _RingResult.none,
  });

  final double size;
  final double progress;
  final Color trackColor;
  final Color activeColor;
  final Widget child;

  /// Face behind the emoji (white on the Christmas night background).
  final Color? fillColor;

  /// 0–1 pulse intensity (outer glow only — ring radius stays fixed).
  final double pulse;
  final _RingResult result;

  static const _badge = 36.0;

  @override
  Widget build(BuildContext context) {
    // Extra bottom space so the 6-o'clock badge doesn't clip / shift layout.
    const badgeOverhang = _badge / 2;
    final stroke = (size / 220 * 7).clamp(5.0, 7.0);
    return SizedBox(
      width: size,
      height: size + badgeOverhang,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _RingPainter(
                progress: progress.clamp(0.0, 1.0),
                trackColor: trackColor,
                activeColor: activeColor,
                fillColor: fillColor,
                strokeWidth: stroke,
                glowOpacity: pulse * 0.4,
                // Countdown runs from the bottom (6 o'clock), clockwise.
                startAngle: math.pi / 2,
              ),
              child: Center(child: child),
            ),
          ),
          if (result == _RingResult.success)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _SuccessSparklesPainter()),
              ),
            ),
          Positioned(
            left: (size - _badge) / 2,
            top: size - _badge / 2 - 3.5,
            child: AnimatedOpacity(
              opacity: result == _RingResult.none ? 0 : 1,
              duration: const Duration(milliseconds: 180),
              child: Container(
                width: _badge,
                height: _badge,
                decoration: BoxDecoration(
                  color: result == _RingResult.success
                      ? AppColors.accentGreen
                      : const Color(0xFFE53935),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  result == _RingResult.success
                      ? Icons.check_rounded
                      : Icons.close_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessSparklesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.48;
    final specs = <(double, double, Color, double)>[
      (-0.55, -0.75, const Color(0xFFAB47BC), 5),
      (0.65, -0.55, const Color(0xFFFFD93D), 4.5),
      (0.8, 0.15, const Color(0xFF66BB6A), 4),
      (-0.78, 0.05, const Color(0xFFAB47BC), 3.5),
      (-0.35, 0.82, const Color(0xFFFFD93D), 3),
      (0.4, 0.78, const Color(0xFF66BB6A), 3.5),
    ];
    for (final (dx, dy, color, s) in specs) {
      final p = Offset(c.dx + dx * r, c.dy + dy * r);
      final paint = Paint()..color = color;
      // Simple diamond.
      final path = Path()
        ..moveTo(p.dx, p.dy - s)
        ..lineTo(p.dx + s * 0.7, p.dy)
        ..lineTo(p.dx, p.dy + s)
        ..lineTo(p.dx - s * 0.7, p.dy)
        ..close();
      canvas.drawPath(path, paint);
    }
    // Tiny tick marks radiating out.
    final tick = Paint()
      ..color = const Color(0xFFBDBDBD)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final a in [-0.9, -0.2, 0.35, 2.4, 3.5]) {
      final o =
          Offset(c.dx + math.cos(a) * (r + 4), c.dy + math.sin(a) * (r + 4));
      final i =
          Offset(c.dx + math.cos(a) * (r - 2), c.dy + math.sin(a) * (r - 2));
      canvas.drawLine(i, o, tick);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.strokeWidth,
    required this.glowOpacity,
    required this.startAngle,
    this.fillColor,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final Color? fillColor;
  final double strokeWidth;
  final double glowOpacity;

  /// Arc origin in radians (π/2 = bottom).
  final double startAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Fixed radius so stroke/glow never shifts the ring layout.
    final radius = (size.shortestSide - 14) / 2;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final active = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (fillColor != null) {
      canvas.drawCircle(center, radius, Paint()..color = fillColor!);
    }
    canvas.drawCircle(center, radius, track);

    if (glowOpacity > 0.01) {
      final glow = Paint()
        ..color = activeColor.withValues(alpha: glowOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 10
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      if (progress > 0) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          2 * math.pi * progress,
          false,
          glow,
        );
      } else {
        canvas.drawCircle(center, radius, glow);
      }
    }

    if (progress <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      2 * math.pi * progress,
      false,
      active,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.glowOpacity != glowOpacity ||
        oldDelegate.startAngle != startAngle;
  }
}

class _GameOverScaffold extends ConsumerStatefulWidget {
  const _GameOverScaffold({
    required this.score,
    required this.highScore,
    required this.rank,
    required this.isNewHigh,
    required this.locale,
    required this.onRetry,
    required this.onLeave,
  });

  final int score;
  final int highScore;
  final int? rank;
  final bool isNewHigh;
  final ContentLocale locale;
  final VoidCallback onRetry;
  final VoidCallback onLeave;

  @override
  ConsumerState<_GameOverScaffold> createState() => _GameOverScaffoldState();
}

class _GameOverScaffoldState extends ConsumerState<_GameOverScaffold> {
  final AudioPlayer _bgmPlayer = AudioPlayer();
  bool _bgmStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_playBgmOnce());
      unawaited(recordPresaleGamePlay(ref));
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
      debugPrint('Emoji speak endless result BGM failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final score = widget.score;
    final highScore = widget.highScore;
    final rank = widget.rank;
    final isNewHigh = widget.isNewHigh;
    final locale = widget.locale;
    final onRetry = widget.onRetry;
    final onLeave = widget.onLeave;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Text(
                ContentLocaleResolver.emojiSpeakGameOver(locale),
                style: AppTheme.latin(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                ContentLocaleResolver.emojiSpeakYourScore(locale),
                style: AppTheme.latin(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$score',
                style: AppTheme.latin(
                  fontSize: 72,
                  fontWeight: FontWeight.w900,
                  color: AppColors.charcoal,
                  height: 1,
                ),
              ),
              if (isNewHigh) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bananaYellow,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    ContentLocaleResolver.emojiSpeakNewHighScore(locale),
                    style: AppTheme.latin(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.charcoal,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              Align(
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.cardBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StatCell(
                          icon: '🏆',
                          label: ContentLocaleResolver.emojiSpeakBestScoreTitle(
                            locale,
                          ),
                          value: '$highScore',
                        ),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          color: AppColors.cardBorder,
                        ),
                        _StatCell(
                          icon: '👑',
                          label: ContentLocaleResolver.emojiSpeakRankTitle(
                            locale,
                          ),
                          value: rank != null && rank > 0 ? '#$rank' : '—',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 3),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: onRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bananaYellow,
                    foregroundColor: AppColors.charcoal,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.refresh_rounded, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        '${ContentLocaleResolver.emojiSpeakPlayAgain(locale)} · 🍌 ${EmojiSpeakEconomy.bananaCost}',
                        style: AppTheme.thai(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: onLeave,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.charcoal,
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.home_outlined, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        ContentLocaleResolver.emojiSpeakBackToHub(locale),
                        style: AppTheme.thai(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoal,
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
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTheme.latin(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTheme.latin(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.charcoal,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Static snow dots for the Christmas night theme (fixed layout, no motion).
class _SnowPainter extends CustomPainter {
  const _SnowPainter();

  // (x, y) as a fraction of the screen, radius, opacity.
  static const _flakes = <(double, double, double, double)>[
    (0.08, 0.10, 2.5, 0.8),
    (0.28, 0.19, 1.6, 0.6),
    (0.85, 0.15, 3.0, 0.8),
    (0.62, 0.07, 1.8, 0.6),
    (0.77, 0.50, 2.0, 0.7),
    (0.11, 0.55, 2.5, 0.7),
    (0.54, 0.68, 1.6, 0.5),
    (0.90, 0.73, 2.5, 0.8),
    (0.05, 0.82, 2.0, 0.6),
    (0.40, 0.88, 1.6, 0.5),
    (0.95, 0.35, 1.6, 0.6),
    (0.18, 0.36, 1.4, 0.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final (x, y, r, a) in _flakes) {
      paint.color = Colors.white.withValues(alpha: a);
      canvas.drawCircle(Offset(x * size.width, y * size.height), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) => false;
}
