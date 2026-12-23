import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../learn/learn_navigation.dart';
import '../../../core/reveal_hold.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/minigame_miss_queue.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/spoken_count.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../../domain/entities/entities.dart';
import '../../settings/domain/rate_app.dart';
import '../../tap_mode/tap_answer_board.dart';
import '../../../core/hints/item_hint.dart';
import '../../tap_mode/speak_word_bank.dart';
import '../../tap_mode/tap_mode.dart';
import '../data/describe_it_deal_prep.dart';
import '../data/describe_it_providers.dart';
import '../domain/describe_it_item.dart';
import '../domain/describe_it_match.dart';
import '../domain/describe_it_pools.dart';
import '../domain/describe_it_result.dart';
import 'widgets/describe_it_prompt_card.dart';

enum _DescribeItStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal,
}

class DescribeItScreen extends ConsumerStatefulWidget {
  const DescribeItScreen({
    super.key,
    required this.poolId,
    this.fromFoundation = false,
  });

  final String poolId;
  final bool fromFoundation;

  @override
  ConsumerState<DescribeItScreen> createState() => _DescribeItScreenState();
}

class _DescribeItScreenState extends ConsumerState<DescribeItScreen> {
  static const _navy = Color(0xFF1E3A5F);
  static const _maxLives = 3;
  /// Pause after the spoken reveal so the last word is not cut off.
  static const _afterRevealPause = Duration(milliseconds: 450);
  static const _revealTimeout = Duration(seconds: 15);

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  int _lives = _maxLives;
  _DescribeItStatus _status = _DescribeItStatus.idle;
  String? _transcript;
  Timer? _advanceTimer;
  final _revealHold = RevealHold();

  /// The current picture was missed once and is being tried again.
  bool _secondTry = false;

  /// What was heard on that miss, until the mic opens again.
  String? _missHeard;
  bool _finishing = false;
  final Stopwatch _playClock = Stopwatch();

  List<DescribeItItem> _items = [];
  final Set<String> _requeuedKeys = {};
  final List<DescribeItRoundResult> _rounds = [];
  bool _loaded = false;
  MicSessionFlow? _micSession;

  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  // Tap Mode ("ไม่สะดวกพูด"), this node only. Chips per item from the API.
  bool _tapOn = false;
  Map<String, List<String>> _tapChips = const {};
  String _tapBuilt = '';
  int _tapBuiltIndex = -1;

  bool get _tapAllowed => ref.watch(tapModeAvailableProvider);

  List<String> _chipsFor(DescribeItItem item) =>
      _tapChips[item.id] ?? fallbackChips(item.answerEn);

  /// Items missed once (they come back later for a second try).
  final Set<String> _missedIds = {};

  bool get _isRetry => _missedIds.contains(_current.id);

  /// Sentence frame from the API hint: first try vs a missed item's retry.
  String? get _frameHint => _current.hint.frameFor(retry: _isRetry);

  /// Word bank while speaking, as the API hint says. Items with helper
  /// choices keep those instead.
  bool get _showWordBank =>
      !(_tapAllowed && _tapOn) &&
      _current.hint.showWordBank(retry: _isRetry) &&
      _current.helperChoices.isEmpty &&
      _status != _DescribeItStatus.success &&
      _status != _DescribeItStatus.reveal;

  void _speakBankWord(String word) {
    unawaited(_playHelper(word));
    unawaited(ref.read(analyticsServiceProvider).log('speak_word_bank_tap', {
      'screen': 'see_and_say',
      'content_id': widget.poolId,
    }));
  }

  Future<void> _loadTapChips() async {
    if (_items.isEmpty) return;
    final anyBank = _items.any((i) => i.hint.wordBank != WordBankMode.never);
    if (!ref.read(tapModeAvailableProvider) && !anyBank) return;
    final chips = await ref.read(tapModeApiProvider).choices(
          poolId: widget.poolId,
          items: [
            for (final item in _items)
              TapItemRequest(
                id: item.id,
                answer: item.answerEn,
                accepted: item.acceptedAnswers,
              ),
          ],
        );
    if (!mounted || chips.isEmpty) return;
    setState(() => _tapChips = chips);
  }

  void _toggleTap() {
    final on = !_tapOn;
    setState(() => _tapOn = on);
    if (on && _tapChips.isEmpty) unawaited(_loadTapChips());
    unawaited(ref.read(analyticsServiceProvider).log('tap_mode_toggle', {
      'screen': 'see_and_say',
      'on': on ? 'true' : 'false',
    }));
  }

  /// "ตรวจคำตอบ": exact words in order (no AI "close" for chips).
  void _checkTap() {
    if (_busy || _tapBuiltIndex != _currentIndex) return;
    final built = _tapBuilt.trim();
    if (built.isEmpty) return;
    final ok = [_current.answerEn, ..._current.acceptedAnswers]
        .any((a) => tapKey(a) == tapKey(built));
    reportAnswerMode(
      ref.read,
      kind: AnswerKind.seeAndSay,
      tapped: true,
      correct: ok,
      contentId: widget.poolId,
    );
    if (ok) {
      _recordRound(success: true);
      setState(() {
        _transcript = built;
        _missHeard = null;
        _status = _DescribeItStatus.success;
      });
      unawaited(_playSuccessSfx());
      unawaited(_speakRevealThen(() {
        if (_status != _DescribeItStatus.success) return;
        _advance();
      }));
      return;
    }
    _handleMiss(transcript: built);
  }

  @override
  void initState() {
    super.initState();
    _playClock.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadDeal());
      warmUpMiniGameMic(ref);
    });
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _revealHold.cancel();
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }

  Future<void> _loadDeal() async {
    final preparedDeal = describeItPreparedDealProvider(widget.poolId);
    final prepared = ref.read(preparedDeal);
    ref.read(preparedDeal.notifier).state = null;
    final items = prepared ??
        shuffleDescribeItDeal(
          await ref.read(describeItRepositoryProvider).fetchDeal(widget.poolId),
        );
    if (!mounted) return;
    setState(() {
      // Growable copy: a miss is requeued at the end (the API list is fixed-length).
      _items = List.of(items);
      _currentIndex = 0;
      _lives = _maxLives;
      _requeuedKeys.clear();
      _rounds.clear();
      _loaded = true;
      _status = _DescribeItStatus.idle;
    });
    unawaited(_playQuestionIfNeeded());
    unawaited(_loadTapChips());
  }

  DescribeItItem get _current => _items[_currentIndex];

  Future<void> _playQuestionIfNeeded() async {
    final question = _current.questionEn?.trim() ?? '';
    if (question.isEmpty) return;
    await ref.read(ttsServiceProvider).stop();
    await ref.read(audioPlaybackServiceProvider).stop();
    if (!mounted) return;
    final ttsMode = ref.read(ttsModeProvider);
    await ref.read(ttsServiceProvider).speakHybrid(
          question,
          switchLanguages: ttsMode == TtsMode.deviceAuto,
        );
  }

  Future<void> _playHelper(String text) async {
    await ref.read(ttsServiceProvider).stop();
    await ref.read(audioPlaybackServiceProvider).stop();
    if (!mounted) return;
    await ref.read(ttsServiceProvider).speakHybrid(
          text,
          switchLanguages: ref.read(ttsModeProvider) == TtsMode.deviceAuto,
        );
  }

  bool get _isLast => _currentIndex >= _items.length - 1;

  bool get _busy =>
      _status == _DescribeItStatus.evaluating ||
      _status == _DescribeItStatus.success ||
      _status == _DescribeItStatus.reveal;

  void _recordRound({required bool success}) {
    if (_rounds.length > _currentIndex) return;
    _rounds.add(
      DescribeItRoundResult(
        itemId: _current.id,
        promptTh: _current.promptTh,
        answerEn: _current.answerEn,
        success: success,
        assisted: _current.hint.showWordBank(retry: _isRetry) ||
            (_isRetry && _current.hint.retryFrame != _current.hint.frame),
      ),
    );
  }

  Future<void> _finishGame({required bool markComplete}) async {
    if (_finishing) return;
    _finishing = true;
    _advanceTimer?.cancel();
    _revealHold.cancel();
    await ref.read(ttsServiceProvider).stop();

    if (markComplete) {
      if (!mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: widget.poolId,
        resultPath: '/games/describe-it/${widget.poolId}/result',
        extra: DescribeItResultArgs(
          poolId: widget.poolId,
          rounds: List<DescribeItRoundResult>.from(_rounds),
          fromFoundation: widget.fromFoundation,
          elapsedSec: _playClock.elapsed.inSeconds,
        ),
      );
      return;
    }

    if (!mounted) return;
    if (widget.fromFoundation) {
      leaveLearnOverlay(context);
      return;
    }
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(DescribeItPools.hubRoute);
  }

  void _leave() => unawaited(_finishGame(markComplete: false));

  Widget _withBackGuard(Widget body) {
    final child = RevealTapArea(
      hold: _revealHold,
      active: _status == _DescribeItStatus.reveal,
      child: body,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: child,
    );
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  /// Speaks the model answer, then continues only after that audio finishes.
  Future<void> _speakRevealThen(VoidCallback next) async {
    _advanceTimer?.cancel();
    final answer = _current.answerEn;
    try {
      await ref
          .read(ttsServiceProvider)
          .speak(answer)
          .timeout(_revealTimeout);
    } catch (_) {}
    if (!mounted || _finishing) return;
    _advanceTimer = Timer(_afterRevealPause, () {
      if (!mounted || _finishing) return;
      next();
    });
  }

  void _advance() {
    if (_isLast) {
      unawaited(_finishGame(markComplete: true));
      return;
    }
    setState(() {
      _currentIndex += 1;
      _secondTry = false;
      _missHeard = null;
      _transcript = null;
      _status = _DescribeItStatus.idle;
    });
    unawaited(_playQuestionIfNeeded());
  }

  Future<void> _startListening() async {
    if (_busy ||
        _status == _DescribeItStatus.preparing ||
        _status == _DescribeItStatus.listening) {
      return;
    }
    logMicPressed(ref, 'describe_it');

    setState(() {
      _status = _DescribeItStatus.preparing;
      _missHeard = null;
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
                _status = _DescribeItStatus.listening;
              case MicSessionPhase.idle:
                if (_status == _DescribeItStatus.listening ||
                    _status == _DescribeItStatus.preparing) {
                  _status = _DescribeItStatus.idle;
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
      if (mounted) setState(() => _status = _DescribeItStatus.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _DescribeItStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _DescribeItStatus.listening) return;
    setState(() => _status = _DescribeItStatus.evaluating);

    try {
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
                expectedWords: _current.allAccepted,
                likelyPhrase: _current.answerEn,
              );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      var ok = matchesDescribeItAnswer(
        transcript,
        answer: _current.answerEn,
        acceptedAnswers: _current.acceptedAnswers,
      );
      if (!ok && transcript.trim().isNotEmpty) {
        try {
          final tier = await ref
              .read(miniGameRepositoryProvider)
              .evaluateDescribeItUtterance(
                transcript: transcript.trim(),
                targetEn: _current.answerEn,
                promptTh: _current.promptTh,
                acceptedEn: _current.acceptedAnswers.join(' | '),
              );
          ok = describeItAiPasses(tier);
        } catch (error) {
          debugPrint('See and Say AI grade failed: $error');
        }
      }
      if (!mounted) return;
      reportAnswerMode(
        ref.read,
        kind: AnswerKind.seeAndSay,
        tapped: false,
        correct: ok,
        contentId: widget.poolId,
      );

      if (ok) {
        _recordRound(success: true);
        setState(() {
          _transcript = transcript;
          _missHeard = null;
          _status = _DescribeItStatus.success;
        });
        unawaited(_playSuccessSfx());
        unawaited(_speakRevealThen(() {
          if (_status != _DescribeItStatus.success) return;
          _advance();
        }));
        return;
      }

      _handleMiss(transcript: transcript);
    } on SttException catch (e) {
      if (!mounted) return;
      _handleSttError(message: e.message);
    } catch (_) {
      if (!mounted) return;
      _handleSttError();
    }
  }

  void _handleSttError({String? message}) {
    setState(() {
      _transcript = message ?? 'ไม่ได้ยินเสียง — ลองพูดอีกครั้ง';
      _status = _DescribeItStatus.retry;
    });
  }

  void _requeueCurrentMiss() {
    appendMissedItemForRetry(
      items: _items,
      currentIndex: _currentIndex,
      alreadyRequeued: _requeuedKeys,
      keyOf: (item) => item.id,
    );
  }

  void _handleMiss({required String transcript}) {
    playWrongWarningHaptic();
    // First miss: try again with no answer shown and no heart lost. The round
    // still counts as missed, so Perfect means right the first time.
    if (!_secondTry) {
      _recordRound(success: false);
      setState(() {
        _secondTry = true;
        _missHeard = transcript;
        _missedIds.add(_current.id);
        _tapBuilt = '';
        _transcript = secondTryMessage(
          english: ContentLocaleResolver.isEnglish(
            ref.read(contentLocaleProvider),
          ),
        );
        _status = _DescribeItStatus.retry;
      });
      return;
    }
    final nextLives = _lives - 1;

    _recordRound(success: false);
    _missedIds.add(_current.id);
    if (nextLives > 0) _requeueCurrentMiss();
    setState(() {
      _lives = nextLives.clamp(0, _maxLives);
      _transcript = transcript;
      _missHeard = null;
      _status = _DescribeItStatus.reveal;
    });
    _advanceTimer?.cancel();
    _revealHold.start(
      speech: ref.read(ttsServiceProvider).speak(_current.answerEn),
      then: () {
        if (!mounted || _status != _DescribeItStatus.reveal) return;
        if (nextLives <= 0) {
          unawaited(_finishGame(markComplete: true));
          return;
        }
        _advance();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    if (!_loaded) {
      return _withBackGuard(
        const Scaffold(
          backgroundColor: AppColors.creamBackground,
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_items.isEmpty) {
      return _withBackGuard(
        Scaffold(
          backgroundColor: AppColors.creamBackground,
          body: SafeArea(
            child: Center(
              child: Text(
                ContentLocaleResolver.settingsComingSoon(locale),
                style: textStyle(fontSize: 16, color: AppColors.mutedGray),
              ),
            ),
          ),
        ),
      );
    }

    final total = _items.length;
    final step = _currentIndex + 1;

    return _withBackGuard(
      Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: _PlayHeader(
                  step: step,
                  total: total,
                  lives: _lives,
                  maxLives: _maxLives,
                  onBack: _leave,
                ),
              ),
              const Center(
                child: _TopicChip(
                  emoji: DescribeItPools.emoji,
                  label: DescribeItPools.tagEn,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                  DescribeItPromptCard(
                    imageUrl: _current.imageUrl,
                    debugLabel: _current.id,
                    promptTh: _current.promptTh,
                    answerEn: _current.answerEn,
                    answerTh: _current.answerTh,
                    isCorrect: _status == _DescribeItStatus.success,
                    isWrong: _status == _DescribeItStatus.reveal,
                    hintEn: _frameHint,
                    questionEn: _current.questionEn,
                    onReplayQuestion: _current.hasQuestionEn
                        ? () => unawaited(_playQuestionIfNeeded())
                        : null,
                    softError:
                        _status == _DescribeItStatus.retry ? _transcript : null,
                    helperChoices: _current.helperChoices,
                    onHelperTap: _status == _DescribeItStatus.idle ||
                            _status == _DescribeItStatus.retry
                        ? (choice) => unawaited(_playHelper(choice))
                        : null,
                  ),
                  if (_showWordBank) ...[
                    const SizedBox(height: AppSpacing.md),
                    SpeakWordBank(
                      key: ValueKey('see-say-bank-$_currentIndex-${_current.id}'),
                      words: _chipsFor(_current),
                      english: en,
                      onWord: _status == _DescribeItStatus.idle ||
                              _status == _DescribeItStatus.retry
                          ? _speakBankWord
                          : null,
                    ),
                  ],
                    ],
                  ),
                ),
              ),
              if ((_missHeard ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: _HeardPill(
                    text: _missHeard!.trim(),
                    success: false,
                  ),
                ),
              ],
              if ((_status == _DescribeItStatus.success ||
                      _status == _DescribeItStatus.reveal) &&
                  (_transcript ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: _HeardPill(
                    text: _transcript!.trim(),
                    success: _status == _DescribeItStatus.success,
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    if (_tapAllowed && _tapOn) ...[
                      TapAnswerBoard(
                        key: ValueKey('see-say-tap-$_currentIndex-${_current.id}-$_secondTry'),
                        chips: _chipsFor(_current),
                        enabled: !_busy,
                        onChanged: (text) => setState(() {
                          _tapBuilt = text;
                          _tapBuiltIndex = _currentIndex;
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TapModeCheckBar(
                        onCheck: !_busy &&
                                _tapBuiltIndex == _currentIndex &&
                                _tapBuilt.trim().isNotEmpty
                            ? _checkTap
                            : null,
                        onBackToSpeaking: _toggleTap,
                      ),
                    ] else
                    TapModeSpeakBar(
                      onTapMode: _tapAllowed ? _toggleTap : null,
                      toggleEnabled: !_busy &&
                          _status != _DescribeItStatus.listening &&
                          _status != _DescribeItStatus.preparing,
                      mic: _status == _DescribeItStatus.evaluating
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
                                isPreparing:
                                    _status == _DescribeItStatus.preparing,
                                isListening:
                                    _status == _DescribeItStatus.listening,
                              ),
                              enabled: !_busy &&
                                  (_status == _DescribeItStatus.idle ||
                                      _status == _DescribeItStatus.preparing ||
                                      _status == _DescribeItStatus.listening ||
                                      _status == _DescribeItStatus.retry),
                              onLongPressStart: () =>
                                  unawaited(_startListening()),
                              onLongPressEnd: () =>
                                  unawaited(_stopListening()),
                            ),
                    ),
                    if (!(_tapAllowed && _tapOn)) ...[
                    const SizedBox(height: 10),
                    Text(
                      _status == _DescribeItStatus.evaluating
                          ? (en ? 'Checking...' : 'กำลังตรวจ...')
                          : _status == _DescribeItStatus.listening
                              ? (en ? 'Listening...' : 'กำลังฟัง...')
                              : _status == _DescribeItStatus.reveal
                                  ? tapToContinueLabel(english: en)
                                  : ContentLocaleResolver.sayItTapToSpeak(locale),
                      style: textStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: _navy,
                      ),
                    ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayHeader extends StatelessWidget {
  const _PlayHeader({
    required this.step,
    required this.total,
    required this.lives,
    required this.maxLives,
    required this.onBack,
  });

  final int step;
  final int total;
  final int lives;
  final int maxLives;
  final VoidCallback onBack;

  static const _navy = Color(0xFF1E3A5F);

  @override
  Widget build(BuildContext context) {
    const sideWidth = 72.0;

    return Row(
      children: [
        SizedBox(
          width: sideWidth,
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              style: IconButton.styleFrom(
                foregroundColor: _navy,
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
                '$step / $total',
                style: AppTheme.latin(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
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
                            color: i < step
                                ? AppColors.bananaYellow
                                : const Color(0xFFE8E0D4),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: sideWidth,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              for (var i = 0; i < maxLives; i++)
                Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 2),
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 22,
                    color: i < lives
                        ? const Color(0xFFE53935)
                        : const Color(0xFFE0E0E0),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({required this.emoji, required this.label});

  final String emoji;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3C4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: AppTheme.emoji(14)),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.latin(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF1E3A5F),
            ),
          ),
        ],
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
