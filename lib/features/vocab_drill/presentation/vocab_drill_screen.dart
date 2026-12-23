import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/reveal_hold.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/spoken_count.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/entities.dart';
import '../../mission_intro/mission_start.dart';
import '../../settings/domain/rate_app.dart';
import '../domain/vocab_drill_match.dart';

enum _DrillStatus {
  idle,
  playing,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal
}

class VocabDrillScreen extends ConsumerStatefulWidget {
  const VocabDrillScreen({
    super.key,
    this.simulationId,
    this.lessonId,
    this.words,
    this.isWarmUp = false,
    this.isDailyMission = false,
    this.focusWord,
    this.focusMeaningTh,
  }) : assert(
          words != null || simulationId != null,
          'Provide words or simulationId',
        );

  /// Mission / warm-up drills load words from this simulation.
  final String? simulationId;

  /// When set, finishing (or closing) navigates to the lesson result screen.
  final String? lessonId;

  /// Explicit word list (e.g. pronunciation end-of-lesson drill).
  final List<VocabDrillWord>? words;

  final bool isWarmUp;
  final bool isDailyMission;

  /// When set (e.g. from Mission History Words to Improve), start on this word.
  final String? focusWord;

  /// Thai meaning for [focusWord] when the mission has no drill pack.
  final String? focusMeaningTh;

  @override
  ConsumerState<VocabDrillScreen> createState() => _VocabDrillScreenState();
}

class _VocabDrillScreenState extends ConsumerState<VocabDrillScreen> {
  static const _maxFailsPerWord = 3;

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  int _failCount = 0;
  _DrillStatus _status = _DrillStatus.idle;
  String? _transcript;
  bool _enteringMission = false;
  bool _sttSoftRetry = false;
  Timer? _successAdvanceTimer;
  final _revealHold = RevealHold();

  /// Failed attempts this drill (any word). Zero = eligible for Perfect Drill.
  int _mistakeCount = 0;

  List<VocabDrillWord> _words = [];
  bool _loaded = false;

  MicSessionFlow? _micSession;
  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadWords();
      warmUpMiniGameMic(ref);
    });
  }

  @override
  void dispose() {
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }

  Future<void> _loadWords() async {
    final focus = widget.focusWord?.trim();
    final List<VocabDrillWord> words;

    final provided = widget.words;
    if (provided != null) {
      words = List<VocabDrillWord>.from(provided);
      if (focus == null || focus.isEmpty) {
        words.shuffle();
      }
    } else {
      final simulationId = widget.simulationId;
      if (simulationId == null) {
        if (!mounted) return;
        setState(() {
          _words = const [];
          _loaded = true;
        });
        return;
      }

      final simulation =
          await ref.read(simulationByIdProvider(simulationId).future);
      if (!mounted) return;

      if (focus != null && focus.isNotEmpty) {
        // Single-word practice from Mission History — finish pops back.
        final match = simulation.vocabDrill.where(
          (w) => w.word.toLowerCase() == focus.toLowerCase(),
        );
        words = [
          match.isNotEmpty
              ? match.first
              : VocabDrillWord(
                  word: focus,
                  pronunciation: '',
                  meaningTh: widget.focusMeaningTh ?? '',
                ),
        ];
      } else {
        words = List<VocabDrillWord>.from(simulation.vocabDrill);
      }
    }

    if (focus != null && focus.isNotEmpty && provided != null) {
      final match = words.where(
        (w) => w.word.toLowerCase() == focus.toLowerCase(),
      );
      final focused = match.isNotEmpty
          ? match.first
          : VocabDrillWord(
              word: focus,
              pronunciation: '',
              meaningTh: widget.focusMeaningTh ?? '',
            );
      setState(() {
        _words = [focused];
        _currentIndex = 0;
        _loaded = true;
      });
      return;
    }

    setState(() {
      _words = words;
      _currentIndex = 0;
      _loaded = true;
    });
  }

  VocabDrillWord get _currentWord => _words[_currentIndex];

  bool get _isLastWord => _currentIndex >= _words.length - 1;

  Future<void> _finishDrill() async {
    if (_enteringMission) return;
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    await ref.read(ttsServiceProvider).stop();
    if (!mounted) return;

    await _reportPerfectDrillIfEarned();

    final lessonId = widget.lessonId;
    if (lessonId != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      final sessionId = ref.read(pendingLessonSessionIdProvider);
      context.go(
        lessonRatingOrResultLocation(
          prefs: prefs,
          lessonId: lessonId,
          sessionId: sessionId,
        ),
      );
      return;
    }

    if (!widget.isWarmUp) {
      context.pop();
      return;
    }

    final simulationId = widget.simulationId;
    if (simulationId == null) {
      context.pop();
      return;
    }

    setState(() => _enteringMission = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    try {
      await openCutsceneOrMission(
        context: context,
        ref: ref,
        simulationId: simulationId,
        isDailyMission: widget.isDailyMission,
        replaceRoute: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _enteringMission = false);
      showMissionStartError(context, ref, e);
    }
  }

  /// Full multi-word drills with zero mistakes unlock Perfect Drill.
  Future<void> _reportPerfectDrillIfEarned() async {
    final focus = widget.focusWord?.trim();
    final isSingleFocus =
        focus != null && focus.isNotEmpty && _words.length <= 1;
    if (isSingleFocus || _mistakeCount > 0 || _words.length < 2) return;

    try {
      await ref.read(achievementRepositoryProvider).recordPerfectVocabDrill();
      ref.invalidate(achievementsProvider);
    } catch (_) {
      // Non-fatal — drill completion still proceeds.
    }
  }

  void _leaveDrill() {
    final lessonId = widget.lessonId;
    if (lessonId != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      final sessionId = ref.read(pendingLessonSessionIdProvider);
      context.go(
        lessonRatingOrResultLocation(
          prefs: prefs,
          lessonId: lessonId,
          sessionId: sessionId,
        ),
      );
      return;
    }
    context.pop();
  }

  Future<void> _playWord() async {
    if (_status == _DrillStatus.playing ||
        _status == _DrillStatus.preparing ||
        _status == _DrillStatus.listening) {
      return;
    }
    setState(() => _status = _DrillStatus.playing);

    final tts = ref.read(ttsServiceProvider);
    await tts.speak(
      _currentWord.word,
      onComplete: () {
        if (mounted) setState(() => _status = _DrillStatus.idle);
      },
    );
  }

  Future<void> _startListening() async {
    if (_status == _DrillStatus.preparing ||
        _status == _DrillStatus.listening ||
        _status == _DrillStatus.playing ||
        _status == _DrillStatus.success ||
        _status == _DrillStatus.reveal) {
      return;
    }
    logMicPressed(ref, 'vocab_drill');

    setState(() {
      _status = _DrillStatus.preparing;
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
                _status = _DrillStatus.listening;
              case MicSessionPhase.idle:
                _status = _DrillStatus.idle;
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
      if (mounted) setState(() => _status = _DrillStatus.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _DrillStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _DrillStatus.listening) return;
    setState(() => _status = _DrillStatus.evaluating);

    try {
      final expected = expectedSentencesForVocabTarget(
        _currentWord.word,
        authored: _currentWord.expectedSentences,
      );
      final likely = expected.firstWhere(
        (s) => s.trim().contains(' '),
        orElse: () => _currentWord.word,
      );
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
        expectedWords: {
          ..._words.map((w) => w.word),
          ...expected,
        },
        likelyPhrase: likely,
      );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      final passed = vocabDrillTranscriptMatches(
        transcript: transcript,
        target: _currentWord.word,
        expectedSentences: expected,
      );

      if (passed) {
        setState(() {
          _transcript = transcript;
          _status = _DrillStatus.success;
        });
        unawaited(_playSuccessSfx());
        _scheduleAdvance(after: _DrillStatus.success);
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

  /// STT / mic failures must not consume a fail turn or Perfect Drill.
  void _handleSttError({String? message}) {
    setState(() {
      _transcript = message ?? 'ไม่ได้ยินเสียง — ลองพูดอีกครั้ง';
      _status = _DrillStatus.retry;
      _sttSoftRetry = true;
    });
  }

  void _handleMiss({String? transcript}) {
    playWrongWarningHaptic();
    final nextFails = _failCount + 1;
    _mistakeCount++;

    if (nextFails >= _maxFailsPerWord) {
      setState(() {
        _failCount = nextFails;
        _transcript = transcript;
        _status = _DrillStatus.reveal;
        _sttSoftRetry = false;
      });
      _scheduleAdvance(
        after: _DrillStatus.reveal,
        speech: _playWordForReveal(),
      );
      return;
    }

    setState(() {
      _failCount = nextFails;
      _transcript = transcript;
      _status = _DrillStatus.retry;
      _sttSoftRetry = false;
    });
  }

  Future<void> _playWordForReveal() async {
    try {
      await ref.read(ttsServiceProvider).speak(_currentWord.word);
    } catch (_) {}
  }

  void _scheduleAdvance({
    required _DrillStatus after,
    int delayMs = 900,
    Future<void>? speech,
  }) {
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    void done() {
      if (!mounted || _status != after) return;
      _advanceAfterSuccess();
    }

    if (speech != null) {
      _revealHold.start(speech: speech, then: done);
      return;
    }
    _successAdvanceTimer = Timer(Duration(milliseconds: delayMs), done);
  }

  void _advanceAfterSuccess() {
    if (_isLastWord) {
      unawaited(_finishDrill());
      return;
    }
    setState(() {
      _currentIndex++;
      _failCount = 0;
      _status = _DrillStatus.idle;
      _transcript = null;
      _sttSoftRetry = false;
    });
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  void _nextWord() {
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    if (_isLastWord) {
      unawaited(_finishDrill());
      return;
    }
    setState(() {
      _currentIndex++;
      _failCount = 0;
      _status = _DrillStatus.idle;
      _transcript = null;
      _sttSoftRetry = false;
    });
  }

  void _retryWord() {
    setState(() {
      _status = _DrillStatus.idle;
      _transcript = null;
      _sttSoftRetry = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A1A1A),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_words.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF1A1A1A),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'ไม่มีคำศัพท์สำหรับภารกิจนี้',
                  style: AppTheme.thai(fontSize: 16, color: Colors.white70),
                ),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: () => unawaited(_finishDrill()),
                  child: Text(
                    widget.lessonId != null
                        ? 'ไปหน้าสรุป'
                        : widget.isWarmUp
                            ? 'เริ่มภารกิจ'
                            : 'กลับ',
                    style: AppTheme.thai(
                      fontSize: 16,
                      color: AppColors.bananaYellow,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildWordCard(),
                              const SizedBox(height: AppSpacing.xl),
                              _buildInteractionArea(),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                _buildBottomActions(),
              ],
            ),
          ),
          if (_enteringMission) const _WarmupCompleteOverlay(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _leaveDrill,
            icon: const Icon(Icons.close, color: Colors.white70),
          ),
          const Spacer(),
          Text(
            '${_currentIndex + 1} / ${_words.length}',
            style: AppTheme.latin(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWordCard() {
    final word = _currentWord;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Pronunciation',
                style: AppTheme.latin(
                  fontSize: 13,
                  color: AppColors.mutedGray,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _status == _DrillStatus.listening ||
                        _status == _DrillStatus.preparing ||
                        _status == _DrillStatus.success ||
                        _status == _DrillStatus.reveal
                    ? null
                    : _playWord,
                icon: Icon(
                  _status == _DrillStatus.playing
                      ? Icons.volume_up_rounded
                      : Icons.play_circle_fill_rounded,
                  color: _status == _DrillStatus.playing
                      ? AppColors.accentGreen
                      : AppColors.charcoal,
                  size: 32,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            word.word,
            style: AppTheme.latin(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            height: 1,
            color: AppColors.cardBorder,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            word.pronunciation,
            style: AppTheme.thai(
              fontSize: 16,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            word.meaningTh,
            style: AppTheme.thai(
              fontSize: 14,
              color: AppColors.mutedGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractionArea() {
    switch (_status) {
      case _DrillStatus.idle:
      case _DrillStatus.playing:
      case _DrillStatus.preparing:
      case _DrillStatus.listening:
        return _buildMicHoldArea();
      case _DrillStatus.evaluating:
        return _buildEvaluatingState();
      case _DrillStatus.success:
        return _buildSuccessState();
      case _DrillStatus.retry:
        return _buildRetryState();
      case _DrillStatus.reveal:
        return _buildRevealState();
    }
  }

  /// Idle / preparing / listening share one layout so the mic never jumps.
  Widget _buildMicHoldArea() {
    final holding =
        _status == _DrillStatus.preparing || _status == _DrillStatus.listening;
    final hint = _status == _DrillStatus.listening
        ? 'Listening...'
        : _status == _DrillStatus.preparing
            ? 'Hold to speak'
            : 'กดค้างเพื่อพูดตาม';

    return Column(
      children: [
        SizedBox(
          height: 22,
          child: Text(
            hint,
            textAlign: TextAlign.center,
            style: holding
                ? AppTheme.latin(fontSize: 15, color: Colors.white70)
                : AppTheme.thai(fontSize: 15, color: Colors.white54),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        // Keep a stable hit/layout box; ripple rings overflow outside.
        SizedBox(
          width: 72,
          height: 72,
          child: Center(child: _buildMicButton()),
        ),
      ],
    );
  }

  Widget _buildMicButton() {
    return HoldToSpeakMicButton(
      phase: holdToSpeakPhase(
        isPreparing: _status == _DrillStatus.preparing,
        isListening: _status == _DrillStatus.listening,
      ),
      onLongPressStart: () => unawaited(_startListening()),
      onLongPressEnd: () => unawaited(_stopListening()),
    );
  }

  Widget _buildEvaluatingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.bananaYellow,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'กำลังประเมิน...',
            style: AppTheme.thai(fontSize: 15, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.accentGreen.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 36,
              color: AppColors.accentGreen,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'เยี่ยมมาก!',
            style: AppTheme.thai(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.accentGreen,
            ),
          ),
          if (_transcript != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '"$_transcript"',
              style: AppTheme.latin(fontSize: 14, color: Colors.white54),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRetryState() {
    final remaining = _maxFailsPerWord - _failCount;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2A2A),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                _sttSoftRetry
                    ? 'ไม่ได้ยินเสียง ลองอีกครั้งนะ'
                    : 'ลองอีกครั้งนะ 😊',
                style: AppTheme.thai(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.bananaYellow,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _sttSoftRetry
                    ? 'ยังไม่นับเป็นครั้งที่พลาด'
                    : 'พลาดได้อีก $remaining ครั้ง',
                style: AppTheme.thai(fontSize: 13, color: Colors.white54),
              ),
              if (_transcript != null && !_sttSoftRetry) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '"$_transcript"',
                  style: AppTheme.latin(fontSize: 14, color: Colors.white54),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton.icon(
              onPressed: _retryWord,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(
                'ลองใหม่',
                style: AppTheme.thai(fontSize: 14),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.bananaYellow,
              ),
            ),
            if (!_sttSoftRetry) ...[
              const SizedBox(width: AppSpacing.md),
              TextButton.icon(
                onPressed: _nextWord,
                icon: const Icon(Icons.skip_next, size: 18),
                label: Text(
                  _isLastWord
                      ? (widget.isWarmUp ? 'เริ่มภารกิจ' : 'เสร็จสิ้น')
                      : 'ข้ามไป',
                  style: AppTheme.thai(fontSize: 14),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white54,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildRevealState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            'ฟังคำนี้อีกครั้งนะ',
            style: AppTheme.thai(fontSize: 14, color: Colors.white54),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _currentWord.word,
            style: AppTheme.latin(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.bananaYellow,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'ไปคำถัดไปแล้ว',
            style: AppTheme.thai(fontSize: 14, color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    if (!widget.isWarmUp) {
      return const SizedBox(height: AppSpacing.lg);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: TextButton(
        onPressed: _enteringMission ? null : () => unawaited(_finishDrill()),
        child: Text(
          'ข้าม',
          style: AppTheme.thai(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white54,
          ),
        ),
      ),
    );
  }
}

class _WarmupCompleteOverlay extends StatelessWidget {
  const _WarmupCompleteOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.72),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.bananaYellow,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Warm-up Complete',
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Starting Mission...',
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                    fontSize: 16,
                    color: Colors.white70,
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
