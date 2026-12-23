import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/minigame_miss_queue.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/reveal_hold.dart';
import '../../../core/spoken_count.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../emoji_speak/domain/emoji_speak_match.dart';
import '../../learn/data/skip_quiz_repository.dart';
import '../../settings/domain/rate_app.dart';
import '../../tap_mode/tap_answer_board.dart';
import '../../../core/hints/item_hint.dart';
import '../../tap_mode/speak_word_bank.dart';
import '../../tap_mode/tap_mode.dart';
import '../data/say_it_providers.dart';
import '../domain/say_it_hints.dart';
import '../domain/say_it_item.dart';
import '../domain/say_it_pools.dart';
import '../domain/say_it_progress.dart';
import '../domain/say_it_result.dart';
import '../domain/say_it_topics.dart';
import 'widgets/say_it_guided_choices.dart';

enum _SayItStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal,
}

/// Thai prompt → speak English (Say It In English).
class SayItScreen extends ConsumerStatefulWidget {
  const SayItScreen({
    super.key,
    required this.topicId,
    this.fromFoundation = false,
    this.initialItems,
    this.skipQuizChapterId,
    this.skipQuizAttemptId,
  });

  final String topicId;

  /// Opened from Foundation Path — back should return to Learn, not Games.
  final bool fromFoundation;

  /// When set (skip quiz), skip the deal fetch and use these phrases.
  final List<SayItItem>? initialItems;

  /// Skip-chapter quiz target chapter id (locked chapter being entered).
  final String? skipQuizChapterId;
  final String? skipQuizAttemptId;

  bool get isSkipQuiz =>
      skipQuizChapterId != null &&
      skipQuizAttemptId != null &&
      initialItems != null;

  @override
  ConsumerState<SayItScreen> createState() => _SayItScreenState();
}

class _SayItScreenState extends ConsumerState<SayItScreen> {
  static const _navy = Color(0xFF1E3A5F);
  static const _maxLives = 3;
  static const _feedbackDelay = Duration(milliseconds: 850);
  static const _correctFeedbackDelay = Duration(milliseconds: 1850);
  static const _wrongFeedbackDelay = Duration(milliseconds: 3850);

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  int _lives = _maxLives;
  bool _hintVisible = false;
  int _hintsLeft = SayItHints.maxHints;
  _SayItStatus _status = _SayItStatus.idle;
  String? _transcript;
  Timer? _advanceTimer;
  final _revealHold = RevealHold();

  /// The current item was missed once and is being tried again.
  bool _secondTry = false;

  /// What was heard on that miss, until the mic opens again.
  String? _missHeard;
  bool _finishing = false;

  List<SayItItem> _items = [];
  final Set<String> _requeuedKeys = {};
  final List<SayItRoundResult> _rounds = [];
  final Stopwatch _playClock = Stopwatch()..start();
  bool _loaded = false;
  MicSessionFlow? _micSession;
  int _discoveredBefore = 0;

  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  // Tap Mode ("ไม่สะดวกพูด"): chips per item id from the API, and the
  // sentence built for the item at [_tapBuiltIndex].
  Map<String, List<String>> _tapChips = const {};
  String _tapBuilt = '';
  int _tapBuiltIndex = -1;

  /// Skip quiz is a test: always spoken.
  bool get _tapAllowed => !widget.isSkipQuiz && ref.watch(tapModeAvailableProvider);
  /// This node only: every node starts spoken.
  bool _tapOn = false;
  bool get _tapMode => _tapAllowed && _tapOn;

  List<String> _chipsFor(SayItItem item) =>
      _tapChips[item.id] ?? fallbackChips(item.answerEn);

  /// Items missed once (they come back later for a second try).
  final Set<String> _missedIds = {};

  bool get _isRetry => _missedIds.contains(_current.id);

  /// Word bank while speaking, as the API hint says (never in skip quiz or
  /// guided packs, which already show choices).
  bool get _showWordBank =>
      _current.hint.showWordBank(retry: _isRetry) &&
      !widget.isSkipQuiz &&
      !_isGuidedPack &&
      !_tapMode &&
      !_current.isGuided &&
      _status != _SayItStatus.success &&
      _status != _SayItStatus.reveal;

  void _speakBankWord(String word) {
    unawaited(ref.read(ttsServiceProvider).speak(word));
    unawaited(ref.read(analyticsServiceProvider).log('speak_word_bank_tap', {
      'screen': 'say_it',
      'content_id': widget.topicId,
    }));
  }

  Future<void> _loadTapChips() async {
    if (widget.isSkipQuiz) return;
    final anyBank = _items.any((i) => i.hint.wordBank != WordBankMode.never);
    if (!ref.read(tapModeAvailableProvider) && !anyBank) return;
    final chips = await ref.read(tapModeApiProvider).choices(
          topicId: widget.topicId,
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

  Future<void> _toggleTapMode() async {
    final on = _tapOn;
    setState(() => _tapOn = !on);
    if (!on && _tapChips.isEmpty) unawaited(_loadTapChips());
    unawaited(ref.read(analyticsServiceProvider).log('tap_mode_toggle', {
      'screen': 'say_it',
      'on': on ? 'false' : 'true',
    }));
  }

  /// "ตรวจคำตอบ": exact words in order (no speech fuzziness).
  void _checkTapAnswer() {
    if (_busy || _tapBuiltIndex != _currentIndex) return;
    final built = _tapBuilt.trim();
    if (built.isEmpty) return;
    final ok = _current.allAccepted.any((a) => tapKey(a) == tapKey(built));
    reportAnswerMode(
      ref.read,
      kind: AnswerKind.sayIt,
      tapped: true,
      correct: ok,
      contentId: widget.topicId,
    );
    if (ok) {
      _recordRound(success: true);
      unawaited(_markDiscovered(_current.id));
      setState(() {
        _transcript = built;
        _missHeard = null;
        _status = _SayItStatus.success;
      });
      unawaited(_playSuccessSfx());
      unawaited(ref.read(ttsServiceProvider).speak(_current.answerEn));
      _scheduleAdvance(
        after: _SayItStatus.success,
        delay: _correctFeedbackDelay,
      );
      return;
    }
    _handleMiss(transcript: built);
  }

  SayItTopic? get _topic => SayItTopics.byId(widget.topicId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dealItems();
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

  void _dealItems() {
    _discoveredBefore =
        ref.read(sayItDiscoveredProvider.notifier).countFor(widget.topicId);
    unawaited(_loadDeal());
  }

  Future<void> _loadDeal() async {
    if (widget.initialItems != null) {
      if (!mounted) return;
      setState(() {
        _items = List<SayItItem>.from(widget.initialItems!);
        _currentIndex = 0;
        _lives = _maxLives;
        _hintVisible = false;
        _hintsLeft = SayItHints.maxHints;
        _requeuedKeys.clear();
        _rounds.clear();
        _loaded = true;
        _status = _SayItStatus.idle;
      });
      if (_items.isNotEmpty) {
        unawaited(_speakPrompt());
      }
      return;
    }

    final items = await ref.read(sayItRepositoryProvider).fetchDeal(
          widget.topicId,
          count: SayItPools.dealCountFor(widget.topicId),
        );
    if (!mounted) return;
    setState(() {
      // Growable copy: a miss is requeued at the end (the API list is fixed-length).
      _items = List.of(items);
      _currentIndex = 0;
      _lives = _maxLives;
      _hintVisible = false;
      _hintsLeft =
          items.isEmpty ? SayItHints.maxHints : items.first.hint.letterHints;
      _requeuedKeys.clear();
      _rounds.clear();
      _loaded = true;
      _status = _SayItStatus.idle;
    });
    if (_items.isNotEmpty) {
      unawaited(_speakPrompt());
      unawaited(_loadTapChips());
    }
  }

  SayItItem get _current => _items[_currentIndex];

  bool get _isGuidedPack => _items.any((item) => item.isGuided);

  bool get _isLast => _currentIndex >= _items.length - 1;

  bool get _busy =>
      _status == _SayItStatus.evaluating ||
      _status == _SayItStatus.success ||
      _status == _SayItStatus.reveal;

  void _recordRound({required bool success}) {
    if (_rounds.length > _currentIndex) return;
    _rounds.add(
      SayItRoundResult(
        itemId: _current.id,
        promptTh: _current.promptTh,
        answerEn: _current.answerEn,
        success: success,
        assisted: _hintVisible || _current.hint.showWordBank(retry: _isRetry),
      ),
    );
  }

  Future<void> _markDiscovered(String phraseId) async {
    if (widget.isSkipQuiz) return;
    await ref.read(sayItDiscoveredProvider.notifier).markDiscovered(
          topicId: widget.topicId,
          phraseId: phraseId,
        );
  }

  Future<void> _finishGame({required bool markComplete}) async {
    if (_finishing) return;
    _finishing = true;
    _advanceTimer?.cancel();
    _revealHold.cancel();
    await ref.read(ttsServiceProvider).stop();

    if (markComplete) {
      final correct = _rounds.where((r) => r.success).length;
      if (widget.isSkipQuiz) {
        if (!mounted) return;
        context.pushReplacement(
          '/learn/skip-quiz/${widget.skipQuizChapterId}/result',
          extra: SkipQuizResultArgs(
            chapterId: widget.skipQuizChapterId!,
            attemptId: widget.skipQuizAttemptId!,
            correctCount: correct,
            totalCount: _items.length,
          ),
        );
        return;
      }
      if (correct == SayItPools.dealCount &&
          _rounds.length == SayItPools.dealCount &&
          _items.length == SayItPools.dealCount) {
        await ref.read(sayItPerfectProvider.notifier).markPerfect(
              topicId: widget.topicId,
            );
      }
      if (!mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: widget.topicId,
        resultPath: '/games/say-it-in-english/${widget.topicId}/result',
        extra: SayItResultArgs(
          topicId: widget.topicId,
          rounds: List<SayItRoundResult>.from(_rounds),
          discoveredBefore: _discoveredBefore,
          elapsedSec: _playClock.elapsed.inSeconds,
          poolSize: widget.topicId.startsWith('a2_')
              ? _items.map((item) => item.id).toSet().length
              : null,
        ),
      );
      return;
    }

    if (!mounted) return;
    if (widget.isSkipQuiz ||
        widget.fromFoundation ||
        SayItTopics.isFoundationTopic(widget.topicId)) {
      // Don't pop: /games/... routes leave the Games tab under the stack.
      context.go('/train');
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/games/say-it-in-english');
    }
  }

  void _leave() => unawaited(_finishGame(markComplete: false));

  bool get _exitToFoundation =>
      widget.isSkipQuiz ||
      widget.fromFoundation ||
      SayItTopics.isFoundationTopic(widget.topicId);

  Widget _withBackGuard(Widget body) {
    final child = RevealTapArea(
      hold: _revealHold,
      active: _status == _SayItStatus.reveal,
      child: body,
    );
    if (!_exitToFoundation) return child;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: child,
    );
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  void _scheduleAdvance({
    required _SayItStatus after,
    Duration? delay,
  }) {
    _advanceTimer?.cancel();
    _advanceTimer = Timer(delay ?? _feedbackDelay, () {
      if (!mounted || _status != after) return;
      _advance();
    });
  }

  /// Says the answer and moves on when the voice is done.
  void _holdReveal({required bool finish}) {
    _advanceTimer?.cancel();
    _revealHold.start(
      speech: ref.read(ttsServiceProvider).speak(_current.answerEn),
      minimum: _wrongFeedbackDelay,
      then: () {
        if (!mounted || _status != _SayItStatus.reveal) return;
        if (finish) {
          unawaited(_finishGame(markComplete: true));
        } else {
          _advance();
        }
      },
    );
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
      _hintVisible = false;
      _transcript = null;
      _status = _SayItStatus.idle;
    });
    unawaited(_speakPrompt());
  }

  Future<void> _speakPrompt() async {
    await ref.read(ttsServiceProvider).speak(_current.promptTh);
  }

  void _onHint() {
    if (widget.isSkipQuiz || _hintVisible || _busy || _hintsLeft <= 0) return;
    setState(() {
      _hintsLeft -= 1;
      _hintVisible = true;
    });
  }

  /// "ขอเฉลย": show and say the answer. Costs a heart and the card comes
  /// back later, the same as a wrong answer.
  void _onReveal() {
    if (widget.isSkipQuiz || _busy) return;
    final nextLives = _lives - 1;
    _recordRound(success: false);
    unawaited(_markDiscovered(_current.id));
    if (nextLives > 0) _requeueCurrentMiss();
    unawaited(ref.read(analyticsServiceProvider).log(
      'say_it_reveal_tap',
      {'screen': 'say_it', 'item': _current.id},
    ));
    setState(() {
      _lives = nextLives.clamp(0, _maxLives);
      _transcript = null;
      _missHeard = null;
      _status = _SayItStatus.reveal;
    });
    _holdReveal(finish: nextLives <= 0);
  }

  Future<void> _startListening() async {
    if (_busy ||
        _status == _SayItStatus.preparing ||
        _status == _SayItStatus.listening) {
      return;
    }
    logMicPressed(ref, 'say_it');

    setState(() {
      _status = _SayItStatus.preparing;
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
                _status = _SayItStatus.listening;
              case MicSessionPhase.idle:
                if (_status == _SayItStatus.listening ||
                    _status == _SayItStatus.preparing) {
                  _status = _SayItStatus.idle;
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
      if (mounted) setState(() => _status = _SayItStatus.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _SayItStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _SayItStatus.listening) return;
    setState(() => _status = _SayItStatus.evaluating);

    try {
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
                expectedWords: _current.allAccepted,
                likelyPhrase: _current.answerEn,
              );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      final ok = matchesEmojiSpeakAccepted(
        transcript,
        answer: _current.answerEn,
        acceptedAnswers: _current.acceptedAnswers,
      );
      if (!widget.isSkipQuiz) {
        reportAnswerMode(
          ref.read,
          kind: AnswerKind.sayIt,
          tapped: false,
          correct: ok,
          contentId: widget.topicId,
        );
      }

      if (ok) {
        _recordRound(success: true);
        unawaited(_markDiscovered(_current.id));
        setState(() {
          _transcript = transcript;
          _missHeard = null;
          _status = _SayItStatus.success;
        });
        unawaited(_playSuccessSfx());
        unawaited(ref.read(ttsServiceProvider).speak(_current.answerEn));
        _scheduleAdvance(
          after: _SayItStatus.success,
          delay: _correctFeedbackDelay,
        );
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
      _status = _SayItStatus.retry;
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
    if (!widget.isSkipQuiz && !_secondTry) {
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
        _status = _SayItStatus.retry;
      });
      return;
    }
    final nextLives = widget.isSkipQuiz ? _lives : _lives - 1;

    _recordRound(success: false);
    _missedIds.add(_current.id);
    unawaited(_markDiscovered(_current.id));
    // Skip chapter quiz: wrong answers just advance — no requeue, no early end.
    if (!widget.isSkipQuiz && nextLives > 0) _requeueCurrentMiss();
    setState(() {
      _lives = nextLives.clamp(0, _maxLives);
      _transcript = transcript;
      _missHeard = null;
      _status = _SayItStatus.reveal;
    });
    _holdReveal(finish: !widget.isSkipQuiz && nextLives <= 0);
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final topic = _topic;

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
              Center(
                child: _TopicChip(
                  emoji: widget.isSkipQuiz ? '⏭️' : (topic?.emoji ?? '⏰'),
                  label: widget.isSkipQuiz
                      ? (en ? 'SKIP QUIZ' : 'ข้ามบท')
                      : (topic?.tagEn ?? 'TIME'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Column(
                    children: [
                      _PromptCard(
                        emoji: widget.isSkipQuiz ? '⏭️' : (topic?.emoji ?? '⏰'),
                        promptTh: _current.promptTh,
                        answerEn: _current.answerEn,
                        level: _current.level,
                        isCorrect: _status == _SayItStatus.success,
                        isWrong: _status == _SayItStatus.reveal,
                        hintVisible: !widget.isSkipQuiz && _hintVisible,
                        hintText: SayItHints.buildBlankHint(_current.answerEn),
                        guidedHint: widget.isSkipQuiz
                            ? null
                            : (_current.isGuided ? _current.hintEn : null),
                        softError:
                            _status == _SayItStatus.retry ? _transcript : null,
                        textStyle: textStyle,
                        onSpeakPrompt: () => unawaited(_speakPrompt()),
                      ),
                      if (_showWordBank) ...[
                        const SizedBox(height: AppSpacing.md),
                        SpeakWordBank(
                          key: ValueKey(
                            'say-it-bank-$_currentIndex-${_current.id}',
                          ),
                          words: _chipsFor(_current),
                          english: en,
                          onWord: _busy ? null : _speakBankWord,
                        ),
                      ],
                      if ((_missHeard ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: _HeardPill(
                            text: _missHeard!.trim(),
                            success: false,
                          ),
                        ),
                      ],
                      if ((_status == _SayItStatus.success ||
                              _status == _SayItStatus.reveal) &&
                          (_transcript ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: _HeardPill(
                            text: _transcript!.trim(),
                            success: _status == _SayItStatus.success,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    if (_tapMode) ...[
                      TapAnswerBoard(
                        key: ValueKey('say-it-tap-$_currentIndex-${_current.id}-$_secondTry'),
                        chips: _chipsFor(_current),
                        enabled: !_busy,
                        onChanged: (text) => setState(() {
                          _tapBuilt = text;
                          _tapBuiltIndex = _currentIndex;
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ] else if (!widget.isSkipQuiz &&
                        _current.isGuided &&
                        _current.choices.isNotEmpty) ...[
                      SayItGuidedChoices(
                        choices: _current.choices,
                        enabled: !_busy,
                        onSelect: (choice) {
                          unawaited(ref.read(ttsServiceProvider).speak(choice));
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ] else if (!widget.isSkipQuiz && !_isGuidedPack) ...[
                      Visibility(
                        visible: _status != _SayItStatus.success &&
                            _status != _SayItStatus.reveal,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_current.hint.letterHints > 0)
                              _HintButton(
                                locale: locale,
                                textStyle: textStyle,
                                hintsLeft: _hintsLeft,
                                enabled:
                                    !_busy && !_hintVisible && _hintsLeft > 0,
                                onTap: _onHint,
                              ),
                            if (_current.hint.letterHints > 0 &&
                                _current.hint.reveal)
                              const SizedBox(width: 10),
                            if (_current.hint.reveal)
                            _RevealButton(
                              english: en,
                              textStyle: textStyle,
                              enabled: !_busy &&
                                  _status != _SayItStatus.preparing &&
                                  _status != _SayItStatus.listening,
                              onTap: _onReveal,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (_tapMode)
                      TapModeCheckBar(
                        onCheck: !_busy &&
                                _tapBuiltIndex == _currentIndex &&
                                _tapBuilt.trim().isNotEmpty
                            ? _checkTapAnswer
                            : null,
                        onBackToSpeaking: () => unawaited(_toggleTapMode()),
                      )
                    else
                      TapModeSpeakBar(
                        onTapMode: _tapAllowed
                            ? () => unawaited(_toggleTapMode())
                            : null,
                        toggleEnabled: !_busy &&
                            _status != _SayItStatus.listening &&
                            _status != _SayItStatus.preparing,
                        mic: _status == _SayItStatus.evaluating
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
                            isPreparing: _status == _SayItStatus.preparing,
                            isListening: _status == _SayItStatus.listening,
                          ),
                          enabled: !_busy &&
                              (_status == _SayItStatus.idle ||
                                  _status == _SayItStatus.preparing ||
                                  _status == _SayItStatus.listening ||
                                  _status == _SayItStatus.retry),
                          onLongPressStart: () => unawaited(_startListening()),
                          onLongPressEnd: () => unawaited(_stopListening()),
                        ),
                      ),
                    if (!_tapMode) ...[
                    const SizedBox(height: 10),
                    Text(
                      _status == _SayItStatus.evaluating
                          ? (en ? 'Checking...' : 'กำลังตรวจ...')
                          : _status == _SayItStatus.listening
                              ? (en ? 'Listening...' : 'กำลังฟัง...')
                              : _status == _SayItStatus.reveal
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

typedef _TextStyleBuilder = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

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

class _PromptCard extends StatelessWidget {
  const _PromptCard({
    required this.emoji,
    required this.promptTh,
    required this.answerEn,
    this.level,
    required this.isCorrect,
    required this.isWrong,
    required this.hintVisible,
    required this.hintText,
    this.guidedHint,
    required this.softError,
    required this.textStyle,
    required this.onSpeakPrompt,
  });

  final String emoji;
  final String promptTh;
  final String answerEn;

  /// Filled bars out of 5. Null hides the bar.
  final int? level;
  final bool isCorrect;
  final bool isWrong;
  final bool hintVisible;
  final String hintText;
  final String? guidedHint;
  final String? softError;
  final _TextStyleBuilder textStyle;
  final VoidCallback onSpeakPrompt;

  static const _navy = Color(0xFF1E3A5F);
  static const _wrongRed = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: level == null ? 280 : 320,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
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
        child: Center(child: _buildPrompt()),
      ),
    );
  }

  Widget _buildPrompt() {
    final showAnswer = isCorrect || isWrong;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: 44),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isCorrect
                      ? AppColors.accentGreen
                      : isWrong
                          ? _wrongRed
                          : AppColors.bananaYellow,
                  shape: BoxShape.circle,
                ),
                child: isCorrect
                    ? const Icon(
                        Icons.check_rounded,
                        size: 26,
                        color: AppColors.white,
                      )
                    : isWrong
                        ? const Icon(
                            Icons.close_rounded,
                            size: 26,
                            color: AppColors.white,
                          )
                        : Text(emoji, style: AppTheme.emoji(26)),
              ),
              const SizedBox(height: 16),
              Text(
                promptTh,
                textAlign: TextAlign.center,
                style: AppTheme.thai(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                  height: 1.25,
                ),
              ),
              if (level != null) ...[
                const SizedBox(height: 12),
                _FrequencyBars(level: level!),
              ],
              const SizedBox(height: 12),
              Container(
                width: 48,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.bananaYellow,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              if ((guidedHint ?? '').trim().isNotEmpty && !showAnswer)
                Text(
                  guidedHint!.trim(),
                  key: const Key('say-it-guided-hint'),
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                    height: 1.2,
                  ),
                )
              else
                Text(
                  showAnswer ? answerEn.toUpperCase() : 'Say it in English',
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: showAnswer ? 18 : 14,
                    fontWeight: FontWeight.w800,
                    color: isCorrect
                        ? AppColors.accentGreen
                        : isWrong
                            ? _wrongRed
                            : AppColors.mutedGray,
                  ),
                ),
              if (hintVisible && !showAnswer) ...[
                const SizedBox(height: 16),
                Text(
                  '💡 $hintText',
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                    height: 1.3,
                  ),
                ),
              ],
              if (softError != null && softError!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  softError!,
                  textAlign: TextAlign.center,
                  style: textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            onPressed: onSpeakPrompt,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: const Icon(Icons.volume_up_rounded, size: 26),
            color: _navy,
          ),
        ),
      ],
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

class _RevealButton extends StatelessWidget {
  const _RevealButton({
    required this.english,
    required this.textStyle,
    required this.enabled,
    required this.onTap,
  });

  final bool english;
  final _TextStyleBuilder textStyle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                const Text('🔑', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  english ? 'Show answer' : 'ขอเฉลย',
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E3A5F),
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

class _HintButton extends StatelessWidget {
  const _HintButton({
    required this.locale,
    required this.textStyle,
    required this.hintsLeft,
    required this.enabled,
    required this.onTap,
  });

  final ContentLocale locale;
  final _TextStyleBuilder textStyle;
  final int hintsLeft;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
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
                      color: const Color(0xFF1E3A5F),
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
      ),
    );
  }
}

/// Same five frequency slots as New Words How Often. Zero is outlined so never
/// still reads as a value.
class _FrequencyBars extends StatelessWidget {
  const _FrequencyBars({required this.level});

  final int level;

  static const _on = Color(0xFF5CC4A6);
  static const _off = Color(0xFFE1E3E8);
  static const _zeroBorder = Color(0xFFF2B8B5);

  @override
  Widget build(BuildContext context) {
    final zero = level <= 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var slot = 0; slot < 5; slot++) ...[
          if (slot > 0) const SizedBox(width: 4),
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: zero ? AppColors.white : (slot < level ? _on : _off),
              border: zero ? Border.all(color: _zeroBorder, width: 1.5) : null,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ],
    );
  }
}
