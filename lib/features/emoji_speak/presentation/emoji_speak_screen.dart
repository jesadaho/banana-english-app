import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/reveal_hold.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/minigame_miss_queue.dart';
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
import '../../settings/domain/rate_app.dart';
import '../domain/emoji_speak_match.dart';
import '../domain/emoji_speak_pools.dart';
import '../domain/emoji_speak_progress.dart';
import '../domain/emoji_speak_result.dart';

enum _SpeakStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal,
  timeoutFlash,
}

enum _RingResult { none, success, fail }

/// Emoji Speak v2 pack — same layout as Endless, finite steps + 10s timer.
///
/// Foundation: fixed taught pack (usually 5). Games map: random 5 from ~20.
class EmojiSpeakScreen extends ConsumerStatefulWidget {
  const EmojiSpeakScreen({
    super.key,
    required this.poolId,
    this.fromWorldMap = false,
  });

  final String poolId;
  final bool fromWorldMap;

  @override
  ConsumerState<EmojiSpeakScreen> createState() => _EmojiSpeakScreenState();
}

class _EmojiSpeakScreenState extends ConsumerState<EmojiSpeakScreen>
    with TickerProviderStateMixin {
  static const _bg = Color(0xFFF7F7F7);
  static const _timerTrack = Color(0xFFE8E8E8);
  static const _timerBanana = Color(0xFFFFD93D);
  static const _timerOrange = Color(0xFFFF9800);
  static const _timerRed = Color(0xFFE53935);
  static const _roundSeconds = 10;
  static const _startingLives = 3;
  static const _maxMeaningHints = 3;

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  int _lives = _startingLives;
  int _meaningHintsLeft = _maxMeaningHints;
  bool _showMeaningHint = false;
  _SpeakStatus _status = _SpeakStatus.idle;
  String? _transcript;
  Timer? _successAdvanceTimer;
  final _revealHold = RevealHold();

  /// The current word was missed once and is being tried again.
  bool _secondTry = false;
  Timer? _roundTimer;
  bool _finishing = false;
  final Stopwatch _playClock = Stopwatch()..start();
  bool _sttSoftRetry = false;

  List<EmojiSpeakItem> _items = [];
  final Set<String> _requeuedKeys = {};
  final List<EmojiSpeakRoundResult> _rounds = [];
  bool _loaded = false;
  MicSessionFlow? _micSession;

  late final AnimationController _countdown;
  late final AnimationController _pulse;

  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  int get _secondsLeft {
    final remaining = (1.0 - _countdown.value) * _roundSeconds;
    return remaining.ceil().clamp(0, _roundSeconds);
  }

  bool get _timerFrozen =>
      _status == _SpeakStatus.evaluating ||
      _status == _SpeakStatus.success ||
      _status == _SpeakStatus.reveal ||
      _status == _SpeakStatus.timeoutFlash ||
      _status == _SpeakStatus.retry;

  Color get _ringColor {
    return switch (_status) {
      _SpeakStatus.success => AppColors.accentGreen,
      _SpeakStatus.reveal || _SpeakStatus.timeoutFlash => _timerRed,
      _ => _countdownColorForSeconds(_secondsLeft),
    };
  }

  static Color _countdownColorForSeconds(int secondsLeft) {
    if (secondsLeft <= 2) return _timerRed;
    if (secondsLeft <= 4) return _timerOrange;
    return _timerBanana;
  }

  double get _ringProgress {
    if (_status == _SpeakStatus.success ||
        _status == _SpeakStatus.reveal ||
        _status == _SpeakStatus.timeoutFlash) {
      return 1.0;
    }
    return (1.0 - _countdown.value).clamp(0.0, 1.0);
  }

  bool get _shouldPulse {
    if (_status == _SpeakStatus.timeoutFlash) return true;
    if (_timerFrozen) return false;
    return _secondsLeft <= 2;
  }

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _countdown = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _roundSeconds),
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _countdown.addListener(_syncPulse);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_dealItems());
      warmUpMiniGameMic(ref);
      unawaited(_recordPlay());
    });
  }

  Future<void> _recordPlay() async {
    try {
      await ref
          .read(miniGameRepositoryProvider)
          .recordEmojiSpeakPlay(widget.poolId);
    } catch (e) {
      debugPrint('Emoji speak play ping failed: $e');
    }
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
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    _roundTimer?.cancel();
    _countdown.removeListener(_syncPulse);
    _countdown.dispose();
    _pulse.dispose();
    unawaited(_sfxPlayer.dispose());
    unawaited(_container.read(ttsServiceProvider).stop());
    super.dispose();
  }

  Future<void> _dealItems() async {
    var items = const <EmojiSpeakItem>[];
    try {
      items = await ref
          .read(miniGameRepositoryProvider)
          .fetchEmojiSpeakDeal(widget.poolId);
    } catch (e) {
      debugPrint('Emoji speak deal fallback: $e');
    }
    if (items.isEmpty) {
      items = EmojiSpeakPools.deal(widget.poolId);
    }
    if (!mounted) return;
    setState(() {
      // Growable copy: a miss is requeued at the end (the API list is fixed-length).
      _items = List.of(items);
      _currentIndex = 0;
      _requeuedKeys.clear();
      _rounds.clear();
      _loaded = true;
    });
    if (_items.isNotEmpty) _startRoundTimer();
  }

  EmojiSpeakItem get _current => _items[_currentIndex];

  bool get _isLast => _currentIndex >= _items.length - 1;

  bool _showPromptTh(EmojiSpeakItem item) {
    if (widget.poolId.startsWith('fnd_v7_')) return false;
    return item.promptTh != null && item.promptTh!.isNotEmpty;
  }

  void _startRoundTimer() {
    _roundTimer?.cancel();
    _countdown
      ..stop()
      ..duration = const Duration(seconds: _roundSeconds)
      ..reset();
    unawaited(_countdown.forward());
    _roundTimer = Timer(const Duration(seconds: _roundSeconds), _onTimeout);
  }

  void _stopRoundTimer() {
    _roundTimer?.cancel();
    _countdown.stop();
  }

  void _onTimeout() {
    if (!mounted || _timerFrozen) return;
    if (_status == _SpeakStatus.listening ||
        _status == _SpeakStatus.preparing ||
        _status == _SpeakStatus.evaluating ||
        _status == _SpeakStatus.success ||
        _status == _SpeakStatus.reveal ||
        _status == _SpeakStatus.timeoutFlash) {
      if (_status == _SpeakStatus.listening ||
          _status == _SpeakStatus.preparing) {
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

  void _requeueCurrentMiss() {
    appendMissedItemForRetry(
      items: _items,
      currentIndex: _currentIndex,
      alreadyRequeued: _requeuedKeys,
      keyOf: (item) => item.answer,
    );
  }

  void _applyTimeout() {
    _stopRoundTimer();
    final nextLives = (_lives - 1).clamp(0, _startingLives);
    _recordRound(EmojiSpeakRoundOutcome.revealed);
    if (nextLives > 0) _requeueCurrentMiss();
    setState(() {
      _lives = nextLives;
      _status = _SpeakStatus.timeoutFlash;
      _transcript = null;
    });
    _scheduleAdvance(
      after: _SpeakStatus.timeoutFlash,
      speech: ref.read(ttsServiceProvider).speak(_current.answer),
      endIfNoLives: nextLives <= 0,
    );
  }

  String _sttLikelyPhraseFor(String answer) =>
      sttLikelyPhraseForEmojiSpeak(answer);

  void _recordRound(EmojiSpeakRoundOutcome outcome) {
    if (_rounds.length > _currentIndex) return;
    unawaited(ref.read(emojiSpeakPracticedProvider(widget.poolId).notifier)
        .markPracticed(_current).catchError((Object _) {}));
    _rounds.add(
      EmojiSpeakRoundResult.fromItem(_current, outcome: outcome),
    );
  }

  Future<void> _finishGame({required bool markComplete}) async {
    if (_finishing) return;
    _finishing = true;
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    _stopRoundTimer();
    await ref.read(ttsServiceProvider).stop();

    if (markComplete) {
      final resultArgs = EmojiSpeakResultArgs(
        poolId: widget.poolId,
        rounds: List<EmojiSpeakRoundResult>.from(_rounds),
        fromWorldMap: widget.fromWorldMap,
        elapsedSec: _playClock.elapsed.inSeconds,
      );
      await ref
          .read(emojiSpeakCompletedProvider.notifier)
          .markCompleted(widget.poolId);
      if (resultArgs.isPerfect) {
        await ref
            .read(emojiSpeakPerfectProvider.notifier)
            .markPerfect(widget.poolId);
      }
      if (!mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: widget.poolId,
        resultPath: '/learn/emoji-speak/${widget.poolId}/result',
        extra: resultArgs,
      );
      return;
    }

    if (!mounted) return;
    if (widget.fromWorldMap) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/games/emoji-speak');
      }
      return;
    }
    // Foundation / Learn path — avoid pop landing on Games tab.
    context.go('/train');
  }

  void _leaveGame() {
    unawaited(_finishGame(markComplete: false));
  }

  Widget _withLearnBackGuard(Widget body) {
    final child = RevealTapArea(
      hold: _revealHold,
      active: _status == _SpeakStatus.reveal ||
          _status == _SpeakStatus.timeoutFlash,
      child: body,
    );
    if (widget.fromWorldMap) return child;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveGame();
      },
      child: child,
    );
  }

  Future<void> _startListening() async {
    if (_status == _SpeakStatus.preparing ||
        _status == _SpeakStatus.listening ||
        _status == _SpeakStatus.success ||
        _status == _SpeakStatus.reveal ||
        _status == _SpeakStatus.timeoutFlash) {
      return;
    }
    logMicPressed(ref, 'emoji_speak');

    setState(() {
      _status = _SpeakStatus.preparing;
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
                _status = _SpeakStatus.listening;
              case MicSessionPhase.idle:
                if (_status == _SpeakStatus.preparing ||
                    _status == _SpeakStatus.listening) {
                  _status = _SpeakStatus.idle;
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
      if (mounted) setState(() => _status = _SpeakStatus.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _SpeakStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _SpeakStatus.listening) return;
    _stopRoundTimer();
    setState(() => _status = _SpeakStatus.evaluating);

    try {
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
                expectedWords: _items.map((e) => e.answer),
                likelyPhrase: _sttLikelyPhraseFor(_current.answer),
              );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      final normalizedTranscript = transcript.toLowerCase().trim();
      final passed = [_current.answer, ..._current.acceptedAnswers].any(
        (answer) => matchesEmojiSpeakAnswer(
          normalizedTranscript,
          answer.toLowerCase().trim(),
        ),
      );
      reportSttWordAttempt(
        ref.read,
        activity: 'emoji_speak',
        contentId: widget.poolId,
        expected: _current.answer,
        heard: transcript,
        matched: passed,
      );

      if (passed) {
        _recordRound(EmojiSpeakRoundOutcome.success);
        setState(() {
          _transcript = transcript;
          _status = _SpeakStatus.success;
        });
        unawaited(_playSuccessSfx());
        unawaited(ref.read(ttsServiceProvider).speak(_current.answer));
        _scheduleAdvance(after: _SpeakStatus.success);
        return;
      }

      _handleMiss(transcript: transcript);
    } on SttException catch (e) {
      if (!mounted) return;
      if (e.kind == 'no_speech') {
        reportSttWordAttempt(
          ref.read,
          activity: 'emoji_speak',
          contentId: widget.poolId,
          expected: _current.answer,
          heard: '',
          matched: false,
          reason: 'no_speech',
        );
      }
      _handleSttError(message: e.message);
    } catch (_) {
      if (!mounted) return;
      _handleSttError();
    }
  }

  void _handleSttError({String? message}) {
    setState(() {
      _transcript = message ?? 'ไม่ได้ยินเสียง — ลองพูดอีกครั้ง';
      _status = _SpeakStatus.retry;
      _sttSoftRetry = true;
    });
  }

  void _handleMiss({String? transcript}) {
    playWrongWarningHaptic();
    // First miss: a fresh countdown with no answer shown and no heart lost.
    // The round still counts as missed, so Perfect means right the first time.
    if (!_secondTry) {
      _recordRound(EmojiSpeakRoundOutcome.revealed);
      setState(() {
        _secondTry = true;
        _transcript = transcript;
        _status = _SpeakStatus.idle;
        _sttSoftRetry = false;
      });
      _startRoundTimer();
      return;
    }
    final nextLives = (_lives - 1).clamp(0, _startingLives);
    final outOfLives = nextLives <= 0;
    _recordRound(EmojiSpeakRoundOutcome.revealed);
    if (!outOfLives) _requeueCurrentMiss();
    setState(() {
      _lives = nextLives;
      _transcript = transcript;
      _status = _SpeakStatus.reveal;
      _sttSoftRetry = false;
    });
    _scheduleAdvance(
      after: _SpeakStatus.reveal,
      speech: ref.read(ttsServiceProvider).speak(_current.answer),
      endIfNoLives: outOfLives,
    );
  }

  void _scheduleAdvance({
    required _SpeakStatus after,
    int delayMs = 1100,
    bool endIfNoLives = false,
    Future<void>? speech,
  }) {
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    void done() {
      if (!mounted || _status != after) return;
      if (endIfNoLives || _lives <= 0) {
        unawaited(_finishGame(markComplete: false));
        return;
      }
      _advanceToNext(markCompleteIfLast: true);
    }

    if (speech != null) {
      _revealHold.start(speech: speech, then: done);
      return;
    }
    _successAdvanceTimer = Timer(Duration(milliseconds: delayMs), done);
  }

  void _advanceToNext({required bool markCompleteIfLast}) {
    if (_isLast) {
      unawaited(_finishGame(markComplete: markCompleteIfLast));
      return;
    }
    setState(() {
      _currentIndex++;
      _secondTry = false;
      _status = _SpeakStatus.idle;
      _transcript = null;
      _sttSoftRetry = false;
      _showMeaningHint = false;
    });
    _startRoundTimer();
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  void _retryItem() {
    setState(() {
      _status = _SpeakStatus.idle;
      _transcript = null;
      _sttSoftRetry = false;
    });
    _startRoundTimer();
  }

  void _onMeaningHint() {
    if (_meaningHintsLeft <= 0 || _showMeaningHint) return;
    if (_current.meaningTh.isEmpty) return;
    setState(() {
      _meaningHintsLeft -= 1;
      _showMeaningHint = true;
    });
  }

  void _nextItem() {
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    _stopRoundTimer();
    if (_isLast) {
      unawaited(_finishGame(markComplete: false));
      return;
    }
    setState(() {
      _currentIndex++;
      _secondTry = false;
      _status = _SpeakStatus.idle;
      _transcript = null;
      _sttSoftRetry = false;
      _showMeaningHint = false;
    });
    _startRoundTimer();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);

    if (!_loaded) {
      return _withLearnBackGuard(
        const Scaffold(
          backgroundColor: _bg,
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_items.isEmpty) {
      return _withLearnBackGuard(
        Scaffold(
          backgroundColor: _bg,
          body: SafeArea(
            child: Center(
              child: TextButton(
                onPressed: _leaveGame,
                child: Text('กลับ', style: AppTheme.thai(fontSize: 16)),
              ),
            ),
          ),
        ),
      );
    }

    final item = _current;
    final showAnswer = _status == _SpeakStatus.success ||
        _status == _SpeakStatus.reveal ||
        _status == _SpeakStatus.timeoutFlash;
    final resultKind = switch (_status) {
      _SpeakStatus.success => _RingResult.success,
      _SpeakStatus.reveal || _SpeakStatus.timeoutFlash => _RingResult.fail,
      _ => _RingResult.none,
    };

    return _withLearnBackGuard(
      Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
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
                            child: _status == _SpeakStatus.timeoutFlash
                                ? Text(
                                    ContentLocaleResolver.isEnglish(locale)
                                        ? 'Time’s up!'
                                        : 'หมดเวลา!',
                                    textAlign: TextAlign.center,
                                    style: AppTheme.thai(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: _timerRed,
                                    ),
                                  )
                                : _secondTry && !showAnswer
                                    ? Text(
                                        secondTryMessage(
                                          english:
                                              ContentLocaleResolver.isEnglish(
                                            locale,
                                          ),
                                        ),
                                        textAlign: TextAlign.center,
                                        style: AppTheme.thai(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.charcoal,
                                        ),
                                      )
                                : (_showPromptTh(item)
                                    ? Text(
                                        item.promptTh!,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.thai(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.charcoal,
                                        ),
                                      )
                                    : null),
                          ),
                          const SizedBox(height: bannerGap),
                          AnimatedBuilder(
                            animation: Listenable.merge([_countdown, _pulse]),
                            builder: (context, _) {
                              final showSeconds = !_timerFrozen ||
                                  _status == _SpeakStatus.evaluating;
                              return _PackTimerRing(
                                size: ringSize,
                                progress: _ringProgress,
                                trackColor: _timerTrack,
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
                                            style: EmojiSpeakPools
                                                    .isDigitPrompt(item)
                                                ? AppTheme.latin(
                                                    fontSize: ringSize * 0.33,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.charcoal,
                                                    height: 1,
                                                  )
                                                : TextStyle(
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
                                              color: _secondsLeft <= 2 &&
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
                                  showAnswer
                                      ? item.answer.toUpperCase()
                                      : item.hint,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.latin(
                                    fontSize: showAnswer ? 28 : 24,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.charcoal,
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
                                      color: AppColors.charcoal,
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
                                      color: AppColors.mutedGray,
                                    ),
                                  ),
                                if (_transcript != null &&
                                    (_status == _SpeakStatus.success ||
                                        _status == _SpeakStatus.reveal ||
                                        (_secondTry &&
                                            _status == _SpeakStatus.idle) ||
                                        (_status == _SpeakStatus.retry &&
                                            !_sttSoftRetry))) ...[
                                  const SizedBox(height: 8),
                                  _HeardPill(
                                    text: _transcript!,
                                    success: _status == _SpeakStatus.success,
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
      ),
    );
  }

  /// Endless-style header: hearts left · STEP 1/5 center · X right.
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
                  for (var i = 0; i < _startingLives; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Icon(
                        i < _lives ? Icons.favorite : Icons.favorite_border,
                        size: 26,
                        color: i < _lives
                            ? const Color(0xFFE53935)
                            : const Color(0xFFBDBDBD),
                      ),
                    ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'STEP',
                  style: AppTheme.latin(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedGray,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  '${_currentIndex + 1}/${_items.length}',
                  style: AppTheme.latin(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                    height: 1.05,
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: _leaveGame,
                icon: const Icon(Icons.close, size: 26),
                color: AppColors.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMicArea(ContentLocale locale) {
    final busy = _status == _SpeakStatus.evaluating ||
        _status == _SpeakStatus.success ||
        _status == _SpeakStatus.reveal ||
        _status == _SpeakStatus.timeoutFlash;
    final hintEnabled = !busy &&
        !_showMeaningHint &&
        _meaningHintsLeft > 0 &&
        _current.meaningTh.isNotEmpty;
    final en = ContentLocaleResolver.isEnglish(locale);

    if (_status == _SpeakStatus.retry) {
      return Column(
        children: [
          Text(
            _sttSoftRetry
                ? (en
                    ? "Didn't catch that — try again"
                    : 'ไม่ได้ยินเสียง ลองอีกครั้งนะ')
                : (en ? 'Not quite — try again' : 'ยังไม่ถูก ลองอีกครั้งนะ'),
            textAlign: TextAlign.center,
            style: (en ? AppTheme.latin : AppTheme.thai)(
              fontSize: _sttSoftRetry ? 13 : 15,
              fontWeight: _sttSoftRetry ? FontWeight.w400 : FontWeight.w600,
              color: _sttSoftRetry ? AppColors.mutedGray : AppColors.charcoal,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _retryItem,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(en ? 'Retry' : 'ลองใหม่'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.charcoal,
                  minimumSize: const Size(48, 44),
                ),
              ),
              if (!_sttSoftRetry) ...[
                const SizedBox(width: 12),
                TextButton.icon(
                  onPressed: _nextItem,
                  icon: const Icon(Icons.skip_next, size: 18),
                  label: Text(
                    _isLast ? (en ? 'Exit' : 'ออก') : (en ? 'Skip' : 'ข้ามไป'),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.mutedGray,
                    minimumSize: const Size(48, 44),
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    return Column(
      children: [
        if (_status != _SpeakStatus.evaluating)
          Visibility(
            visible: _status != _SpeakStatus.success &&
                _status != _SpeakStatus.reveal &&
                _status != _SpeakStatus.timeoutFlash,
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
        if (_status != _SpeakStatus.evaluating) const SizedBox(height: 12),
        if (_status == _SpeakStatus.evaluating) ...[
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
            style: AppTheme.thai(fontSize: 14, color: AppColors.mutedGray),
          ),
        ] else ...[
          HoldToSpeakMicButton(
            size: 84,
            idleColor: _timerBanana,
            phase: holdToSpeakPhase(
              isPreparing: _status == _SpeakStatus.preparing,
              isListening: _status == _SpeakStatus.listening,
            ),
            enabled: !busy &&
                (_status == _SpeakStatus.idle ||
                    _status == _SpeakStatus.preparing ||
                    _status == _SpeakStatus.listening),
            onLongPressStart: () => unawaited(_startListening()),
            onLongPressEnd: () => unawaited(_stopListening()),
          ),
          const SizedBox(height: 12),
          Text(
            _status == _SpeakStatus.listening
                ? 'Listening...'
                : _status == _SpeakStatus.reveal ||
                        _status == _SpeakStatus.timeoutFlash
                    ? tapToContinueLabel(english: en)
                    : 'Tap and speak',
            style: AppTheme.latin(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedGray,
            ),
          ),
        ],
      ],
    );
  }
}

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

class _PackTimerRing extends StatelessWidget {
  const _PackTimerRing({
    required this.size,
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.child,
    this.pulse = 0,
    this.result = _RingResult.none,
  });

  final double size;
  final double progress;
  final Color trackColor;
  final Color activeColor;
  final Widget child;
  final double pulse;
  final _RingResult result;

  static const _badge = 36.0;

  @override
  Widget build(BuildContext context) {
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
                strokeWidth: stroke,
                glowOpacity: pulse * 0.4,
                startAngle: math.pi / 2,
              ),
              child: Center(child: child),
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

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.strokeWidth,
    required this.startAngle,
    this.glowOpacity = 0,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final double strokeWidth;
  final double startAngle;
  final double glowOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;

    if (glowOpacity > 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = activeColor.withValues(alpha: glowOpacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 4,
      );
    }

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

    canvas.drawCircle(center, radius, track);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        2 * math.pi * progress,
        false,
        active,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return progress != oldDelegate.progress ||
        trackColor != oldDelegate.trackColor ||
        activeColor != oldDelegate.activeColor ||
        strokeWidth != oldDelegate.strokeWidth ||
        glowOpacity != oldDelegate.glowOpacity;
  }
}
