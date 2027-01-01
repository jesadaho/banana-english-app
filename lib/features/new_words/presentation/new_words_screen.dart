import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/app_error_reporter.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/minigame_miss_queue.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/reveal_hold.dart';
import '../../../core/spoken_count.dart';
import '../../../core/stt_word_log.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/ios_speech_stt.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../chat_room/presentation/widgets/savior_buttons.dart';
import '../../emoji_speak/domain/emoji_speak_match.dart';
import '../../emoji_speak/domain/emoji_speak_progress.dart';
import '../../emoji_speak/domain/emoji_speak_result.dart';
import '../../learn/domain/foundation_path.dart';
import '../../settings/domain/rate_app.dart';
import '../../tap_mode/tap_answer_board.dart';
import '../../tap_mode/tap_mode.dart';
import '../domain/new_words_pools.dart';

enum _Phase { teach, recognise }

enum _BridgeStage { none, cardOut, hold, cardIn }

enum _SpeakStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal,
}

/// Teach the pack, then recognise the same words. Layout matches Say It.
class NewWordsScreen extends ConsumerStatefulWidget {
  const NewWordsScreen({super.key, required this.poolId});

  final String poolId;

  @override
  ConsumerState<NewWordsScreen> createState() => _NewWordsScreenState();
}

class _PhaseLook {
  const _PhaseLook({
    required this.background,
    required this.chip,
    required this.progress,
    required this.progressTrack,
  });

  final Color background;
  final Color chip;
  final Color progress;
  final Color progressTrack;

  static const teach = _PhaseLook(
    background: Color(0xFFE8F8F5),
    chip: Color(0xFFCFF3EB),
    progress: Color(0xFF3DCEC0),
    progressTrack: Color(0xFFD4EDE8),
  );

  static const recognise = _PhaseLook(
    background: AppColors.creamBackground,
    chip: Color(0xFFFFF3C4),
    progress: AppColors.bananaYellow,
    progressTrack: Color(0xFFE8E0D4),
  );
}

class _NewWordsScreenState extends ConsumerState<NewWordsScreen>
    with SingleTickerProviderStateMixin {
  static const _navy = Color(0xFF1E3A5F);
  static const _maxHints = 3;

  final AudioPlayer _sfxPlayer = AudioPlayer();
  _Phase _phase = _Phase.teach;
  _BridgeStage _bridgeStage = _BridgeStage.none;
  int _currentIndex = 0;
  _SpeakStatus _status = _SpeakStatus.idle;
  String? _transcript;
  Timer? _successAdvanceTimer;
  final _revealHold = RevealHold();

  /// The current recall word was missed once and is being tried again.
  bool _secondTry = false;

  /// What was heard on that miss, until the mic opens again.
  String? _missHeard;
  bool _finishing = false;
  bool _hintVisible = false;
  int _hintsLeft = _maxHints;
  int _ttsGen = 0;
  late final AnimationController _bridge;

  List<NewWordsItem> _items = [];
  List<NewWordsItem> _pack = [];
  NewWordsPackStyle _style = const NewWordsPackStyle();
  bool _listReview = false;
  List<NewWordsItem> _recallChoices = [];
  int? _selectedChoiceIndex;
  final Set<String> _requeuedKeys = {};
  final List<EmojiSpeakRoundResult> _rounds = [];
  final Stopwatch _playClock = Stopwatch()..start();
  bool _loaded = false;
  MicSessionFlow? _micSession;

  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  // Tap Mode ("ไม่สะดวกพูด"), this node only. One word to pick:
  // recall = the choice cards' words, teach = this word + other pack words.
  bool _tapOn = false;
  String _tapBuilt = '';
  String _tapBuiltFor = '';

  bool get _tapAllowed => ref.watch(tapModeAvailableProvider);
  String get _tapQuestionKey => '${_phase.name}-$_currentIndex-${_current.answer}';

  List<String> _tapChipsNow() {
    final seen = <String>{};
    final words = <String>[];
    void add(String w) {
      final t = w.trim();
      if (t.isNotEmpty && seen.add(t.toLowerCase())) words.add(t);
    }

    add(_current.answer);
    if (!_isTeach && _recallChoices.isNotEmpty) {
      for (final c in _recallChoices) {
        add(c.answer);
      }
    } else {
      final others = [
        for (final item in _pack)
          if (item.answer.toLowerCase() != _current.answer.toLowerCase())
            item.answer,
      ]..shuffle(Random(_tapQuestionKey.hashCode));
      for (final w in others.take(3)) {
        add(w);
      }
    }
    return words..shuffle(Random(_tapQuestionKey.hashCode ^ 0x5f3759df));
  }

  void _toggleTap() {
    final on = !_tapOn;
    setState(() => _tapOn = on);
    unawaited(ref.read(analyticsServiceProvider).log('tap_mode_toggle', {
      'screen': 'new_words',
      'on': on ? 'true' : 'false',
    }));
  }

  /// "ตรวจคำตอบ": the exact word (or an accepted form).
  void _checkTap() {
    if (_busy || _tapBuiltFor != _tapQuestionKey) return;
    final built = _tapBuilt.trim();
    if (built.isEmpty) return;
    final passed = [_current.answer, ..._current.acceptedAnswers]
        .any((a) => tapKey(a) == tapKey(built));
    reportAnswerMode(
      ref.read,
      kind: AnswerKind.newWords,
      tapped: true,
      correct: passed,
      contentId: widget.poolId,
    );
    if (passed) {
      _recordRound(EmojiSpeakRoundOutcome.success);
      setState(() {
        _transcript = built;
        _missHeard = null;
        _status = _SpeakStatus.success;
      });
      unawaited(_playSuccessSfx());
      unawaited(ref.read(ttsServiceProvider).speak(_current.answer));
      _scheduleAdvance(after: _SpeakStatus.success);
      return;
    }
    setState(() {
      _tapBuilt = '';
      _tapBuiltFor = '';
    });
    _handleMiss(transcript: built);
  }

  bool get _isTeach => _phase == _Phase.teach;

  bool get _isListTeach => _isTeach && _style.isList;

  /// List packs scroll inside the free space so the mic never leaves the screen.
  Widget _cardSlot(Widget card) =>
      _isListTeach ? Expanded(child: SingleChildScrollView(child: card)) : card;

  bool get _bridging => _bridgeStage != _BridgeStage.none;

  bool get _busy =>
      _bridging ||
      _status == _SpeakStatus.evaluating ||
      _status == _SpeakStatus.success ||
      _status == _SpeakStatus.reveal;

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _bridge = AnimationController(vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dealItems();
      warmUpMiniGameMic(ref);
    });
  }

  @override
  void dispose() {
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    _bridge.dispose();
    unawaited(_sfxPlayer.dispose());
    unawaited(_container.read(ttsServiceProvider).stop());
    super.dispose();
  }

  Future<void> _dealItems() async {
    var items = NewWordsPools.items(widget.poolId);
    if (items.isEmpty) {
      try {
        items = await NewWordsPools.load(ref.read(dioProvider), widget.poolId);
      } catch (e) {
        debugPrint('New Words deal failed: $e');
      }
      if (!mounted) return;
      if (items.isEmpty) {
        AppErrorReporter.report(
          'new_words_empty',
          StateError('No New Words pack'),
          detail: widget.poolId,
        );
      }
    }
    setState(() {
      _style = NewWordsPools.style(widget.poolId);
      _pack = items;
      // Growable copy: a miss is requeued at the end (the API list is fixed-length).
      _items = List.of(items);
      _currentIndex = 0;
      _recallChoices = const [];
      _selectedChoiceIndex = null;
      _requeuedKeys.clear();
      _rounds.clear();
      _phase = _Phase.teach;
      _loaded = true;
    });
    if (_items.isNotEmpty) unawaited(_speakCurrent());
  }

  NewWordsItem get _current => _items[_currentIndex];

  bool get _isLast => _currentIndex >= _items.length - 1;

  int get _step => _currentIndex + 1;

  int get _totalSteps => _items.length;

  String? get _selectedRecallAnswer {
    final index = _selectedChoiceIndex;
    if (index == null || index < 0 || index >= _recallChoices.length) {
      return null;
    }
    final speak = _recallChoices[index].answer.trim();
    return speak.isEmpty ? null : speak;
  }

  Future<void> _speakCurrent() => _speakWord(_current.answer);

  Future<void> _speakWord(String answer) async {
    final gen = ++_ttsGen;
    await ref.read(ttsServiceProvider).stop();
    if (!mounted || gen != _ttsGen) return;
    await ref.read(ttsServiceProvider).speak(answer);
  }

  void _onHint() {
    if (_isTeach || _hintVisible || _busy || _hintsLeft <= 0) return;
    setState(() {
      _hintsLeft -= 1;
      _hintVisible = true;
    });
  }

  void _requeueCurrentMiss() {
    appendMissedItemForRetry(
      items: _items,
      currentIndex: _currentIndex,
      alreadyRequeued: _requeuedKeys,
      keyOf: (item) => item.answer,
    );
  }

  void _recordRound(EmojiSpeakRoundOutcome outcome) {
    if (_isTeach) return;
    if (_rounds.length > _currentIndex) return;
    _rounds.add(
      EmojiSpeakRoundResult(
        emoji: _current.emoji,
        answer: _current.answer,
        meaningTh: _current.meaningTh,
        outcome: outcome,
      ),
    );
  }

  Future<void> _finishGame({
    required bool markComplete,
    bool abandoned = false,
  }) async {
    if (_finishing) return;
    _finishing = true;
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    _ttsGen++;
    await ref.read(ttsServiceProvider).stop();
    if (!mounted) return;

    if (!abandoned) {
      final resultArgs = EmojiSpeakResultArgs(
        poolId: widget.poolId,
        rounds: List<EmojiSpeakRoundResult>.from(_rounds),
        skipRewards: !markComplete || NewWordsPools.isDemoPool(widget.poolId),
        replayRoute: '/learn/new-words/${widget.poolId}/intro',
        elapsedSec: _playClock.elapsed.inSeconds,
      );
      if (markComplete &&
          resultArgs.isPerfect &&
          !NewWordsPools.isDemoPool(widget.poolId)) {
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
        resultPath: '/learn/new-words/${widget.poolId}/result',
        extra: resultArgs,
      );
      return;
    }

    context.go('/train');
  }

  void _leaveGame() {
    unawaited(_finishGame(markComplete: false, abandoned: true));
  }

  Widget _withLearnBackGuard(Widget body) {
    final child = RevealTapArea(
      hold: _revealHold,
      active: _status == _SpeakStatus.reveal,
      child: body,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveGame();
      },
      child: child,
    );
  }

  Future<void> _startListening() async {
    if (_busy ||
        _status == _SpeakStatus.preparing ||
        _status == _SpeakStatus.listening) {
      return;
    }
    logMicPressed(ref, 'new_words');
    if (IosSpeechStt.isSupported) {
      unawaited(IosSpeechStt.prepare());
    }

    _ttsGen++;
    unawaited(ref.read(ttsServiceProvider).stop());
    setState(() {
      _status = _SpeakStatus.preparing;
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
                _status = _SpeakStatus.listening;
              case MicSessionPhase.idle:
                if (_status == _SpeakStatus.listening ||
                    _status == _SpeakStatus.preparing) {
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
    setState(() => _status = _SpeakStatus.evaluating);

    try {
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
        iosSpeechFirst: true,
        iosSpeechHints: {
          _current.answer,
          ..._current.acceptedAnswers,
        },
        expectedWords: {
          _current.answer,
          ..._recallChoices.map((item) => item.answer),
          ..._pack.map((item) => item.answer),
        },
        likelyPhrase: sttLikelyPhraseForEmojiSpeak(
          _selectedRecallAnswer ?? _current.answer,
        ),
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
      reportAnswerMode(
        ref.read,
        kind: AnswerKind.newWords,
        tapped: false,
        correct: passed,
        contentId: widget.poolId,
      );
      reportSttWordAttempt(
        ref.read,
        activity: 'new_words',
        contentId: widget.poolId,
        expected: _current.answer,
        heard: transcript,
        matched: passed,
      );

      if (passed) {
        _recordRound(EmojiSpeakRoundOutcome.success);
        setState(() {
          _transcript = transcript;
          _missHeard = null;
          _status = _SpeakStatus.success;
        });
        unawaited(_playSuccessSfx());
        if (!_isTeach) {
          unawaited(ref.read(ttsServiceProvider).speak(_current.answer));
        }
        _scheduleAdvance(after: _SpeakStatus.success);
        return;
      }

      _handleMiss(transcript: transcript);
    } on SttException catch (e) {
      if (!mounted) return;
      if (e.kind == 'no_speech') {
        reportSttWordAttempt(
          ref.read,
          activity: 'new_words',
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
    });
  }

  void _handleMiss({String? transcript}) {
    playWrongWarningHaptic();
    if (_isTeach) {
      setState(() {
        _transcript = transcript;
        _status = _SpeakStatus.retry;
      });
      return;
    }

    // First miss: try again with no answer shown. The round still counts as
    // missed, so Perfect means right the first time.
    if (!_secondTry) {
      _recordRound(EmojiSpeakRoundOutcome.revealed);
      setState(() {
        _secondTry = true;
        _missHeard = transcript ?? '';
        _transcript = secondTryMessage(
          english: ContentLocaleResolver.isEnglish(
            ref.read(contentLocaleProvider),
          ),
        );
        _status = _SpeakStatus.retry;
      });
      return;
    }

    _recordRound(EmojiSpeakRoundOutcome.revealed);
    _requeueCurrentMiss();
    setState(() {
      _transcript = transcript;
      _missHeard = null;
      _status = _SpeakStatus.reveal;
    });
    _scheduleAdvance(
      after: _SpeakStatus.reveal,
      speech: ref.read(ttsServiceProvider).speak(_current.answer),
    );
  }

  void _scheduleAdvance({
    required _SpeakStatus after,
    int delayMs = 1100,
    Future<void>? speech,
  }) {
    final wait =
        _isTeach && _isLast && after == _SpeakStatus.success ? 300 : delayMs;
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    void done() {
      if (!mounted || _status != after) return;
      _advanceToNext(markCompleteIfLast: true);
    }

    if (speech != null) {
      _revealHold.start(speech: speech, then: done);
      return;
    }
    _successAdvanceTimer = Timer(Duration(milliseconds: wait), done);
  }

  void _finishListReview() {
    if (!_listReview || _bridging) return;
    _ttsGen++;
    unawaited(ref.read(ttsServiceProvider).stop());
    setState(() => _listReview = false);
    unawaited(_playBridge());
  }

  Future<void> _playBridge() async {
    if (_bridging) return;
    setState(() => _bridgeStage = _BridgeStage.cardOut);
    _bridge.duration = const Duration(milliseconds: 380);
    await _bridge.forward(from: 0);
    if (!mounted) return;
    setState(() => _bridgeStage = _BridgeStage.hold);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    _startRecognise();
    setState(() => _bridgeStage = _BridgeStage.cardIn);
    _bridge.duration = const Duration(milliseconds: 380);
    await _bridge.forward(from: 0);
    if (!mounted) return;
    setState(() => _bridgeStage = _BridgeStage.none);
    _bridge.value = 0;
  }

  void _dealRecallChoices() {
    if (_items.isEmpty || _pack.isEmpty) {
      _recallChoices = const [];
      _selectedChoiceIndex = null;
      return;
    }
    _recallChoices = NewWordsPools.recallChoices(_current, pack: _pack);
    _selectedChoiceIndex = null;
  }

  void _startRecognise() {
    final shuffled = List<NewWordsItem>.from(_pack)..shuffle();
    _phase = _Phase.recognise;
    _items = shuffled;
    _currentIndex = 0;
    _secondTry = false;
    _missHeard = null;
    _requeuedKeys.clear();
    _status = _SpeakStatus.idle;
    _transcript = null;
    _hintVisible = false;
    _hintsLeft = _maxHints;
    _rounds.clear();
    _dealRecallChoices();
  }

  bool get _canSkipTeachWord =>
      _isTeach &&
      !_busy &&
      (_status == _SpeakStatus.idle || _status == _SpeakStatus.retry);

  void _skipTeachWord() {
    if (!_canSkipTeachWord) return;
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    unawaited(ref.read(ttsServiceProvider).stop());
    _advanceToNext(markCompleteIfLast: true);
  }

  void _advanceToNext({required bool markCompleteIfLast}) {
    if (_isTeach) {
      if (_isLast) {
        if (_style.isList && !_listReview) {
          setState(() {
            _listReview = true;
            _status = _SpeakStatus.idle;
            _transcript = null;
          });
          return;
        }
        unawaited(_playBridge());
        return;
      }
      setState(() {
        _currentIndex++;
      _secondTry = false;
      _missHeard = null;
        _status = _SpeakStatus.idle;
        _transcript = null;
        _hintVisible = false;
      });
      unawaited(_speakCurrent());
      return;
    }
    if (_isLast) {
      unawaited(_finishGame(markComplete: markCompleteIfLast));
      return;
    }
    setState(() {
      _currentIndex++;
      _secondTry = false;
      _missHeard = null;
      _status = _SpeakStatus.idle;
      _transcript = null;
      _hintVisible = false;
      _dealRecallChoices();
    });
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    final look = _isTeach ? _PhaseLook.teach : _PhaseLook.recognise;

    if (!_loaded) {
      return _withLearnBackGuard(
        const Scaffold(
          backgroundColor: Color(0xFFE8F8F5),
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_items.isEmpty) {
      final node =
          activeLearnPathFor(widget.poolId)?.nodeByContentId(widget.poolId);
      final title = node?.titleFor(english: en).trim();
      final code = node?.code.trim();
      final nodeName = (title == null || title.isEmpty)
          ? widget.poolId
          : (code == null || code.isEmpty)
              ? title
              : '$code $title';
      return _withLearnBackGuard(
        Scaffold(
          backgroundColor: look.background,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: _leaveGame,
                    style: IconButton.styleFrom(
                      foregroundColor: _navy,
                      minimumSize: const Size(40, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 26),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            ContentLocaleResolver.settingsComingSoon(locale),
                            textAlign: TextAlign.center,
                            style: textStyle(
                              fontSize: 16,
                              color: AppColors.mutedGray,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            nodeName,
                            textAlign: TextAlign.center,
                            style: textStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final showAnswer = _isTeach ||
        _status == _SpeakStatus.success ||
        _status == _SpeakStatus.reveal;
    final wordCount = _items.length;

    return _withLearnBackGuard(
      AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        color: look.background,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              SafeArea(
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
                        step: _step,
                        total: _totalSteps,
                        progress: look.progress,
                        progressTrack: look.progressTrack,
                        onBack: _leaveGame,
                      ),
                    ),
                    Center(
                      child: _TopicChip(
                        emoji: '✨',
                        label: 'NEW WORDS',
                        background: look.chip,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _cardSlot(Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: AnimatedBuilder(
                        animation: _bridge,
                        builder: (context, child) => _bridgeTransform(
                          child!,
                          fadingOut: _bridgeStage == _BridgeStage.cardOut ||
                              _bridgeStage == _BridgeStage.hold,
                          fadingIn: _bridgeStage == _BridgeStage.cardIn,
                        ),
                        child: _isTeach && _style.isList
                            ? _WordListCard(
                                words: _pack,
                                currentIndex: _listReview ? -1 : _currentIndex,
                                isCorrect: _status == _SpeakStatus.success,
                                allDone: _listReview,
                                note: _style.note,
                                stars: _style.stars,
                                example: _listReview ? null : _style.example,
                                onTapWord: _listReview
                                    ? (word) => unawaited(_speakWord(word))
                                    : null,
                                softError: _status == _SpeakStatus.retry
                                    ? _transcript
                                    : null,
                                textStyle: textStyle,
                                onSpeakPrompt: () => unawaited(_speakCurrent()),
                              )
                            : _PromptCard(
                                emoji: _current.emoji,
                                level: _style.isList ? _current.level : null,
                                detail: _style.isList ? _current.detail : null,
                                stars: _style.stars,
                                promptTh: _current.meaningTh,
                                answerEn: _current.answer,
                                reading: _current.reading,
                                isCorrect: _status == _SpeakStatus.success,
                                isWrong: _status == _SpeakStatus.reveal,
                                showAnswer: showAnswer,
                                hintVisible: _hintVisible && !showAnswer,
                                hintText: _current.reading,
                                phaseTitle: _isTeach
                                    ? null
                                    : (en ? '✨ Remember?' : '✨ จำได้ไหม?'),
                                phaseSubtitle: _isTeach
                                    ? null
                                    : (en
                                        ? 'Try saying it in English'
                                        : 'ลองพูดเป็นภาษาอังกฤษ'),
                                idlePrompt: _isTeach
                                    ? 'Say it in English'
                                    : (en
                                        ? 'Say it in English'
                                        : 'พูดเป็นภาษาอังกฤษ'),
                                softError: _status == _SpeakStatus.retry
                                    ? _transcript
                                    : null,
                                textStyle: textStyle,
                                onSpeakPrompt: () => unawaited(_speakCurrent()),
                              ),
                      ),
                    )),
                    if (_isTeach && !_bridging && !_listReview) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        en ? 'Repeat after me' : 'พูดตาม',
                        textAlign: TextAlign.center,
                        style: textStyle(
                          fontSize: 13,
                          color: AppColors.mutedGray,
                        ),
                      ),
                    ],
                    if (!_isTeach && _recallChoices.length >= 2) ...[
                      const SizedBox(height: AppSpacing.md),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: AnimatedBuilder(
                          animation: _bridge,
                          builder: (context, child) => _bridgeTransform(
                            child!,
                            fadingOut: _bridgeStage == _BridgeStage.cardOut ||
                                _bridgeStage == _BridgeStage.hold,
                            fadingIn: _bridgeStage == _BridgeStage.cardIn,
                            slide: false,
                          ),
                          child: _RecallChoiceRow(
                            choices: _recallChoices,
                            targetAnswer: _current.answer,
                            selectedIndex: _selectedChoiceIndex,
                            showAnswer: showAnswer,
                            isCorrect: _status == _SpeakStatus.success,
                            onSelect: !_busy
                                ? (index) => setState(
                                      () => _selectedChoiceIndex = index,
                                    )
                                : null,
                          ),
                        ),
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
                    if ((_status == _SpeakStatus.success ||
                            _status == _SpeakStatus.reveal) &&
                        (_transcript ?? '').trim().isNotEmpty &&
                        !_bridging) ...[
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: _HeardPill(
                          text: _transcript!.trim(),
                          success: _status == _SpeakStatus.success,
                        ),
                      ),
                    ],
                    if (!_isListTeach) const Spacer(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: AnimatedBuilder(
                        animation: _bridge,
                        builder: (context, child) => _bridgeTransform(
                          child!,
                          fadingOut: _bridgeStage == _BridgeStage.cardOut ||
                              _bridgeStage == _BridgeStage.hold,
                          fadingIn: _bridgeStage == _BridgeStage.cardIn,
                          slide: false,
                        ),
                        child: _listReview
                            ? _ListContinueButton(
                                label: en ? 'Continue' : 'ไปต่อ',
                                textStyle: textStyle,
                                onTap: _finishListReview,
                              )
                            : Column(
                                children: [
                                  // Tap Mode: the chips are the help, and the
                                  // board needs the room (no Hint row).
                                  if (_tapAllowed && _tapOn)
                                    const SizedBox.shrink()
                                  else if (!_isTeach)
                                    Visibility(
                                      visible:
                                          _status != _SpeakStatus.success &&
                                              _status != _SpeakStatus.reveal,
                                      maintainSize: true,
                                      maintainAnimation: true,
                                      maintainState: true,
                                      child: _HintButton(
                                        locale: locale,
                                        textStyle: textStyle,
                                        hintsLeft: _hintsLeft,
                                        enabled: !_busy &&
                                            !_hintVisible &&
                                            _hintsLeft > 0,
                                        onTap: _onHint,
                                      ),
                                    )
                                  else
                                    const SizedBox(height: 52),
                                  if (!(_tapAllowed && _tapOn))
                                    const SizedBox(height: AppSpacing.lg),
                                  if (_tapAllowed && _tapOn) ...[
                                    TapAnswerBoard(
                                      key: ValueKey('new-words-tap-$_tapQuestionKey-${_status == _SpeakStatus.retry}'),
                                      chips: _tapChipsNow(),
                                      enabled: !_busy,
                                      onChanged: (text) => setState(() {
                                        _tapBuilt = text;
                                        _tapBuiltFor = _tapQuestionKey;
                                      }),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    TapModeCheckBar(
                                      onCheck: !_busy &&
                                              _tapBuiltFor == _tapQuestionKey &&
                                              _tapBuilt.trim().isNotEmpty
                                          ? _checkTap
                                          : null,
                                      onBackToSpeaking: _toggleTap,
                                      right: _isTeach
                                          ? SideControlButton(
                                              emoji: '⏭️',
                                              icon: Icons.skip_next_outlined,
                                              label: en ? 'Skip' : 'ข้าม',
                                              onTap: _skipTeachWord,
                                              enabled: _canSkipTeachWord,
                                            )
                                          : null,
                                    ),
                                  ] else
                                  TapModeSpeakBar(
                                    onTapMode: _tapAllowed ? _toggleTap : null,
                                    toggleEnabled: !_busy &&
                                        _status != _SpeakStatus.listening &&
                                        _status != _SpeakStatus.preparing,
                                    right: _isTeach
                                        ? SideControlButton(
                                            emoji: '⏭️',
                                            icon: Icons.skip_next_outlined,
                                            label: en ? 'Skip' : 'ข้าม',
                                            onTap: _skipTeachWord,
                                            enabled: _canSkipTeachWord,
                                          )
                                        : null,
                                    mic: _status == _SpeakStatus.evaluating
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
                                              isPreparing: _status ==
                                                  _SpeakStatus.preparing,
                                              isListening: _status ==
                                                  _SpeakStatus.listening,
                                            ),
                                            enabled: !_busy &&
                                                (_status == _SpeakStatus.idle ||
                                                    _status ==
                                                        _SpeakStatus.preparing ||
                                                    _status ==
                                                        _SpeakStatus.listening ||
                                                    _status ==
                                                        _SpeakStatus.retry),
                                            onLongPressStart: () =>
                                                unawaited(_startListening()),
                                            onLongPressEnd: () =>
                                                unawaited(_stopListening()),
                                          ),
                                  ),
                                  if (!(_tapAllowed && _tapOn)) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    _status == _SpeakStatus.evaluating
                                        ? (en ? 'Checking...' : 'กำลังตรวจ...')
                                        : _status == _SpeakStatus.listening
                                            ? (en
                                                ? 'Listening...'
                                                : 'กำลังฟัง...')
                                            : _status == _SpeakStatus.reveal
                                                ? tapToContinueLabel(
                                                    english: en)
                                                : ContentLocaleResolver
                                                .sayItTapToSpeak(
                                                locale,
                                              ),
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
                    ),
                  ],
                ),
              ),
              if (_bridging)
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _bridge,
                    builder: (context, _) => _BridgeOverlay(
                      stage: _bridgeStage,
                      t: Curves.easeInOut.transform(_bridge.value),
                      wordCount: wordCount,
                      english: en,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bridgeTransform(
    Widget child, {
    required bool fadingOut,
    required bool fadingIn,
    bool slide = true,
  }) {
    if (!_bridging) return child;
    final t = Curves.easeInOut.transform(_bridge.value);
    if (fadingOut) {
      final out = _bridgeStage == _BridgeStage.hold ? 1.0 : t;
      return Opacity(
        opacity: 1 - out,
        child: Transform.scale(
          scale: 1 - 0.12 * out,
          child: child,
        ),
      );
    }
    if (fadingIn) {
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, slide ? 22 * (1 - t) : 0),
          child: child,
        ),
      );
    }
    return child;
  }
}

typedef _TextStyleBuilder = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

class _BridgeOverlay extends StatelessWidget {
  const _BridgeOverlay({
    required this.stage,
    required this.t,
    required this.wordCount,
    required this.english,
  });

  final _BridgeStage stage;
  final double t;
  final int wordCount;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final visible = switch (stage) {
      _BridgeStage.cardOut => t,
      _BridgeStage.hold => 1.0,
      _BridgeStage.cardIn => 1 - t,
      _BridgeStage.none => 0.0,
    };
    final title = english ? 'Remember?' : 'จำได้ไหม?';
    final subtitle = english
        ? 'Try saying these $wordCount words again'
        : 'ลองพูด $wordCount คำนี้อีกครั้ง';

    return Opacity(
      opacity: visible.clamp(0.0, 1.0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.08),
                radius: 0.85,
                colors: [
                  const Color(0xFF3DCEC0).withValues(alpha: 0.22 * visible),
                  const Color(0xFFE8F8F5).withValues(alpha: 0.10 * visible),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
          Center(
            child: Transform.scale(
              scale: 0.94 + 0.06 * visible,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('✨', style: AppTheme.emoji(56)),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: (english ? AppTheme.latin : AppTheme.thai)(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E3A5F),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: (english ? AppTheme.latin : AppTheme.thai)(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayHeader extends StatelessWidget {
  const _PlayHeader({
    required this.step,
    required this.total,
    required this.progress,
    required this.progressTrack,
    required this.onBack,
  });

  final int step;
  final int total;
  final Color progress;
  final Color progressTrack;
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
                            color: i < step ? progress : progressTrack,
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
        const SizedBox(width: sideWidth),
      ],
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.emoji,
    required this.label,
    required this.background,
  });

  final String emoji;
  final String label;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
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
    required this.reading,
    required this.isCorrect,
    required this.isWrong,
    required this.showAnswer,
    required this.hintVisible,
    required this.hintText,
    required this.idlePrompt,
    required this.softError,
    required this.textStyle,
    required this.onSpeakPrompt,
    this.phaseTitle,
    this.phaseSubtitle,
    this.level,
    this.stars = false,
    this.detail,
  });

  final String emoji;

  /// List packs: label (e.g. a time range) shown with the prompt.
  final String? detail;

  /// List packs: frequency bars shown with the prompt.
  final int? level;
  final bool stars;
  final String promptTh;
  final String answerEn;
  final String reading;
  final bool isCorrect;
  final bool isWrong;
  final bool showAnswer;
  final bool hintVisible;
  final String hintText;
  final String idlePrompt;
  final String? phaseTitle;
  final String? phaseSubtitle;
  final String? softError;
  final _TextStyleBuilder textStyle;
  final VoidCallback onSpeakPrompt;

  static const _navy = Color(0xFF1E3A5F);
  static const _wrongRed = Color(0xFFE53935);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: level == null && detail == null ? 320 : 346,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 16),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: phaseTitle == null
                      ? const SizedBox(height: 44)
                      : _PhaseHeader(
                          title: phaseTitle!,
                          subtitle: phaseSubtitle ?? '',
                        ),
                ),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    onPressed: onSpeakPrompt,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 44, minHeight: 44),
                    icon: const Icon(Icons.volume_up_rounded, size: 26),
                    color: _navy,
                  ),
                ),
              ],
            ),
            Expanded(child: Center(child: _buildPrompt())),
          ],
        ),
      ),
    );
  }

  Widget _buildPrompt() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 72,
          height: 72,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(emoji, style: AppTheme.emoji(58)),
              if (isCorrect || isWrong)
                Positioned(
                  right: 0,
                  bottom: 2,
                  child: Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isCorrect ? AppColors.accentGreen : _wrongRed,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 2),
                    ),
                    child: Icon(
                      isCorrect ? Icons.check_rounded : Icons.close_rounded,
                      size: 14,
                      color: AppColors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (detail != null) ...[
          Text(
            detail!,
            style: AppTheme.latin(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          const SizedBox(height: 10),
        ] else if (level != null) ...[
          _LevelBars(level: level!, size: 16, stars: stars),
          const SizedBox(height: 10),
        ],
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
        Text(
          showAnswer ? answerEn.toUpperCase() : idlePrompt,
          textAlign: TextAlign.center,
          style: (showAnswer ? AppTheme.latin : textStyle)(
            fontSize: showAnswer ? 18 : 14,
            fontWeight: FontWeight.w800,
            color: isCorrect
                ? AppColors.accentGreen
                : isWrong
                    ? _wrongRed
                    : AppColors.mutedGray,
          ),
        ),
        if (showAnswer && reading.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            reading,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.mutedGray,
            ),
          ),
        ],
        if (hintVisible && !showAnswer) ...[
          const SizedBox(height: 16),
          Text(
            '💡 $hintText',
            textAlign: TextAlign.center,
            style: AppTheme.thai(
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
    );
  }
}

/// List-view teach: every word as a row; the current one is highlighted to repeat.
class _WordListCard extends StatelessWidget {
  const _WordListCard({
    required this.words,
    required this.currentIndex,
    required this.isCorrect,
    required this.allDone,
    required this.note,
    required this.example,
    this.stars = false,
    required this.softError,
    required this.textStyle,
    required this.onSpeakPrompt,
    this.onTapWord,
  });

  final List<NewWordsItem> words;
  final int currentIndex;
  final bool isCorrect;
  final bool allDone;
  final String? note;

  /// Sentence with `___` filled by the highlighted word.
  final String? example;
  final bool stars;
  final String? softError;
  final _TextStyleBuilder textStyle;
  final VoidCallback onSpeakPrompt;
  final ValueChanged<String>? onTapWord;

  static const _navy = Color(0xFF1E3A5F);
  static const _highlight = Color(0xFFFFF3C4);

  @override
  Widget build(BuildContext context) {
    final hasLevels = words.any((w) => w.level != null || w.detail != null);
    final current = currentIndex >= 0 && currentIndex < words.length
        ? words[currentIndex]
        : null;
    final sentence = example;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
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
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < words.length; i++) ...[
                if (i > 0 && i != currentIndex && i - 1 != currentIndex)
                  const Divider(height: 1, indent: 12, endIndent: 12),
                _row(words[i], i, hasLevels),
              ],
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(
                  note!,
                  textAlign: TextAlign.center,
                  style:
                      AppTheme.thai(fontSize: 12, color: AppColors.mutedGray),
                ),
              ],
            ],
          ),
        ),
        if (sentence != null && current != null && sentence.contains('___'))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _exampleLine(sentence, current.answer),
          ),
        if (softError != null && softError!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            softError!,
            textAlign: TextAlign.center,
            style: textStyle(fontSize: 13, color: AppColors.mutedGray),
          ),
        ],
      ],
    );
  }

  Widget _exampleLine(String sentence, String word) {
    final parts = sentence.split('___');
    final base = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: _navy,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: parts.first),
          TextSpan(
            text: word,
            style: base.copyWith(color: AppColors.accentGreen),
          ),
          TextSpan(text: parts.skip(1).join('___')),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }

  Widget _row(NewWordsItem word, int index, bool hasLevels) {
    final current = index == currentIndex;
    final done = allDone || index < currentIndex || (current && isCorrect);
    final row = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.fromLTRB(14, 7, 12, 7),
      decoration: BoxDecoration(
        color: current ? _highlight : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        word.answer,
                        style: AppTheme.latin(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: current || done
                              ? _navy
                              : _navy.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                    if (current)
                      SizedBox(
                        width: 36,
                        height: 30,
                        child: IconButton(
                          onPressed: onSpeakPrompt,
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.volume_up_rounded, size: 22),
                          color: _navy,
                        ),
                      )
                    else if (done)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: AppColors.accentGreen,
                        ),
                      ),
                  ],
                ),
                Text(
                  word.meaningTh,
                  style: AppTheme.thai(
                    fontSize: 13,
                    color: AppColors.mutedGray,
                  ),
                ),
                if (word.usage != null)
                  Text(
                    word.usage!,
                    style: AppTheme.latin(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentGreen,
                    ),
                  ),
              ],
            ),
          ),
          if (word.detail != null)
            Text(
              word.detail!,
              style: AppTheme.latin(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _navy.withValues(alpha: 0.75),
              ),
            )
          else if (hasLevels)
            _LevelBars(level: word.level ?? 0, size: 18, stars: stars),
        ],
      ),
    );
    final onTap = onTapWord;
    if (onTap == null) return row;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => onTap(word.answer),
      child: row,
    );
  }
}

/// Filled bars out of [NewWordsPools.listLevelMax]; zero is outlined in soft red
/// so "never" reads as a value, not a locked row. [stars] draws ratings instead.
class _LevelBars extends StatelessWidget {
  const _LevelBars({
    required this.level,
    required this.size,
    this.stars = false,
  });

  final int level;
  final double size;
  final bool stars;

  static const _star = Color(0xFFFFC233);

  static const _on = Color(0xFF5CC4A6);
  static const _off = Color(0xFFE1E3E8);
  static const _zeroBorder = Color(0xFFF2B8B5);

  @override
  Widget build(BuildContext context) {
    if (stars) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var b = 0; b < NewWordsPools.listLevelMax; b++)
            Icon(
              b < level ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size + 4,
              color: b < level ? _star : _off,
            ),
        ],
      );
    }
    final zero = level <= 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var b = 0; b < NewWordsPools.listLevelMax; b++) ...[
          if (b > 0) const SizedBox(width: 4),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: zero ? AppColors.white : (b < level ? _on : _off),
              border: zero ? Border.all(color: _zeroBorder, width: 1.5) : null,
              borderRadius: BorderRadius.circular(size * 0.28),
            ),
          ),
        ],
      ],
    );
  }
}

class _ListContinueButton extends StatelessWidget {
  const _ListContinueButton({
    required this.label,
    required this.textStyle,
    required this.onTap,
  });

  final String label;
  final _TextStyleBuilder textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.bananaYellow,
          foregroundColor: const Color(0xFF1E3A5F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Text(
          label,
          style: textStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1E3A5F),
          ),
        ),
      ),
    );
  }
}

class _RecallChoiceRow extends StatelessWidget {
  const _RecallChoiceRow({
    required this.choices,
    required this.targetAnswer,
    required this.selectedIndex,
    required this.showAnswer,
    required this.isCorrect,
    this.onSelect,
  });

  final List<NewWordsItem> choices;
  final String targetAnswer;
  final int? selectedIndex;
  final bool showAnswer;
  final bool isCorrect;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < choices.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _RecallChoiceCard(
              item: choices[i],
              selected: selectedIndex == i,
              revealed: showAnswer &&
                  choices[i].answer.trim().toLowerCase() ==
                      targetAnswer.trim().toLowerCase(),
              missed: showAnswer &&
                  !isCorrect &&
                  selectedIndex == i &&
                  choices[i].answer.trim().toLowerCase() !=
                      targetAnswer.trim().toLowerCase(),
              onTap: onSelect == null ? null : () => onSelect!(i),
            ),
          ),
        ],
      ],
    );
  }
}

class _RecallChoiceCard extends StatelessWidget {
  const _RecallChoiceCard({
    required this.item,
    required this.selected,
    required this.revealed,
    required this.missed,
    this.onTap,
  });

  final NewWordsItem item;
  final bool selected;
  final bool revealed;
  final bool missed;
  final VoidCallback? onTap;

  static const _navy = Color(0xFF1E3A5F);

  @override
  Widget build(BuildContext context) {
    final border = revealed
        ? AppColors.accentGreen
        : missed
            ? const Color(0xFFE53935)
            : selected
                ? AppColors.homeCtaBrown
                : AppColors.cardBorder;
    final fill = revealed
        ? AppColors.accentGreen.withValues(alpha: 0.12)
        : missed
            ? const Color(0xFFE53935).withValues(alpha: 0.08)
            : selected
                ? AppColors.journeyProfileCard
                : AppColors.white;

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: border,
              width: selected || revealed || missed ? 1.5 : 1,
            ),
          ),
          child: Text(
            item.answer,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.latin(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
        ),
      ),
    );
  }
}

class _PhaseHeader extends StatelessWidget {
  const _PhaseHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  static const _navy = Color(0xFF1E3A5F);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.thai(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          if (subtitle.isNotEmpty)
            Text(
              subtitle,
              style: AppTheme.thai(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedGray,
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
