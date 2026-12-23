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
import '../../settings/domain/rate_app.dart';
import '../domain/word_choice_item.dart';
import '../domain/word_choice_match.dart';
import '../domain/word_choice_pools.dart';
import '../domain/word_choice_progress.dart';
import '../domain/word_choice_result.dart';

enum _SpeakStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal
}

/// Prompt + choices + speak guide; say the full sentence (e.g. Pizza is delicious).
class WordChoiceScreen extends ConsumerStatefulWidget {
  const WordChoiceScreen({
    super.key,
    required this.poolId,
  });

  final String poolId;

  @override
  ConsumerState<WordChoiceScreen> createState() => _WordChoiceScreenState();
}

class _WordChoiceScreenState extends ConsumerState<WordChoiceScreen> {
  static const _maxFailsPerItem = 2;

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  int _failCount = 0;
  _SpeakStatus _status = _SpeakStatus.idle;
  String? _transcript;
  WordChoiceAnswerTier? _lastSuccessTier;
  bool _sttSoftRetry = false;
  Timer? _successAdvanceTimer;
  final _revealHold = RevealHold();
  bool _finishing = false;
  bool _loaded = false;

  MicSessionFlow? _micSession;
  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  List<WordChoiceItem> _items = [];
  final List<WordChoiceRoundResult> _rounds = [];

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
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    unawaited(_sfxPlayer.dispose());
    super.dispose();
  }

  void _dealItems() {
    setState(() {
      _items = WordChoicePools.deal(widget.poolId)
          .map(
            (item) => WordChoiceItem(
              emoji: item.emoji,
              promptKind: item.promptKind,
              aboutPronoun: item.aboutPronoun,
              customPrompt: item.customPrompt,
              left: item.left,
              right: item.right,
              todaySentence: item.todaySentence,
              yesterdayHint: item.yesterdayHint,
              speakGuide: item.speakGuide,
              options: List<WordChoiceOption>.from(item.options)..shuffle(),
            ),
          )
          .toList();
      _currentIndex = 0;
      _failCount = 0;
      _rounds.clear();
      _loaded = true;
    });
  }

  WordChoiceItem get _current => _items[_currentIndex];

  bool get _isLast => _currentIndex >= _items.length - 1;

  String get _answer => _current.answerSentence;

  String _micPromptText(WordChoiceItem item, bool showAnswer) {
    if (item.promptKind == WordChoicePromptKind.pastSimpleYesterday ||
        item.promptKind == WordChoicePromptKind.firstTimeFeeling) {
      if (showAnswer) return item.answerSentence;
      final hint = item.yesterdayHint?.trim();
      if (hint != null && hint.isNotEmpty) return 'hint : $hint';
      return item.speakGuide;
    }
    return showAnswer ? item.answerSentence : item.speakGuide;
  }

  void _recordRound(
    WordChoiceRoundOutcome outcome, {
    WordChoiceAnswerTier tier = WordChoiceAnswerTier.perfect,
  }) {
    if (_rounds.length > _currentIndex) return;
    _rounds.add(
      WordChoiceRoundResult.fromItem(
        _current,
        outcome: outcome,
        tier: tier,
      ),
    );
  }

  Future<void> _finishGame({required bool markComplete}) async {
    if (_finishing) return;
    _finishing = true;
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    await ref.read(ttsServiceProvider).stop();

    if (markComplete) {
      final resultArgs = WordChoiceResultArgs(
        poolId: widget.poolId,
        rounds: List<WordChoiceRoundResult>.from(_rounds),
      );
      await ref
          .read(wordChoiceCompletedProvider.notifier)
          .markCompleted(widget.poolId);
      if (resultArgs.isPerfect) {
        await ref
            .read(wordChoicePerfectProvider.notifier)
            .markPerfect(widget.poolId);
      }
      if (!mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: widget.poolId,
        resultPath: '/learn/word-choice/${widget.poolId}/result',
        extra: resultArgs,
      );
      return;
    }

    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/learn/everyday-english');
    }
  }

  void _leaveGame() {
    unawaited(_finishGame(markComplete: false));
  }

  Future<void> _startListening() async {
    if (_status == _SpeakStatus.preparing ||
        _status == _SpeakStatus.listening ||
        _status == _SpeakStatus.success ||
        _status == _SpeakStatus.reveal) {
      return;
    }
    logMicPressed(ref, 'word_choice');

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
                _status = _SpeakStatus.idle;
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
      final optionLabels =
          _current.options.map((o) => o.label).toList(growable: false);
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
        expectedWords: [
          ...optionLabels,
          ..._items.map((e) => e.answerSentence),
        ],
        likelyPhrase: _answer,
      );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      final tier = evaluateWordChoiceAnswer(transcript, _current);

      if (tier.passes) {
        _recordRound(WordChoiceRoundOutcome.success, tier: tier);
        final spokenAnswer = answerSentenceForTranscript(transcript, _current);
        setState(() {
          _transcript = transcript;
          _lastSuccessTier = tier;
          _status = _SpeakStatus.success;
        });
        unawaited(_playSuccessSfx());
        // Always model the full sentence (especially helpful after Good).
        unawaited(ref.read(ttsServiceProvider).speak(spokenAnswer));
        _scheduleAdvance(
          after: _SpeakStatus.success,
          delayMs: tier == WordChoiceAnswerTier.good ? 1800 : 1100,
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

  /// STT / mic failures must not consume a fail turn.
  void _handleSttError({String? message}) {
    setState(() {
      _transcript = message ?? 'ไม่ได้ยินเสียง — ลองพูดอีกครั้ง';
      _status = _SpeakStatus.retry;
      _sttSoftRetry = true;
    });
  }

  void _handleMiss({String? transcript}) {
    playWrongWarningHaptic();
    final nextFails = _failCount + 1;
    if (nextFails >= _maxFailsPerItem) {
      _recordRound(WordChoiceRoundOutcome.revealed);
      setState(() {
        _failCount = nextFails;
        _transcript = transcript;
        _status = _SpeakStatus.reveal;
        _sttSoftRetry = false;
      });
      _scheduleAdvance(
        after: _SpeakStatus.reveal,
        speech: ref.read(ttsServiceProvider).speak(_answer),
      );
      return;
    }

    setState(() {
      _failCount = nextFails;
      _transcript = transcript;
      _status = _SpeakStatus.retry;
      _sttSoftRetry = false;
    });
  }

  void _scheduleAdvance({
    required _SpeakStatus after,
    int delayMs = 1100,
    Future<void>? speech,
  }) {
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
    _successAdvanceTimer = Timer(Duration(milliseconds: delayMs), done);
  }

  void _advanceToNext({required bool markCompleteIfLast}) {
    if (_isLast) {
      unawaited(_finishGame(markComplete: markCompleteIfLast));
      return;
    }
    setState(() {
      _currentIndex++;
      _failCount = 0;
      _status = _SpeakStatus.idle;
      _transcript = null;
      _lastSuccessTier = null;
      _sttSoftRetry = false;
    });
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  void _retryItem() {
    setState(() {
      _status = _SpeakStatus.idle;
      _transcript = null;
      _lastSuccessTier = null;
      _sttSoftRetry = false;
    });
  }

  void _nextItem() {
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    if (_isLast) {
      unawaited(_finishGame(markComplete: false));
      return;
    }
    setState(() {
      _currentIndex++;
      _failCount = 0;
      _status = _SpeakStatus.idle;
      _transcript = null;
      _lastSuccessTier = null;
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

    if (_items.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF1A1A1A),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'ไม่มีคำสำหรับเกมนี้',
                  style: AppTheme.thai(fontSize: 16, color: Colors.white70),
                ),
                const SizedBox(height: AppSpacing.md),
                TextButton(
                  onPressed: _leaveGame,
                  child: Text(
                    'กลับ',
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
      body: SafeArea(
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
                          _buildCard(),
                          const SizedBox(height: AppSpacing.xl),
                          _buildInteractionArea(),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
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
            onPressed: _leaveGame,
            icon: const Icon(Icons.close, color: Colors.white70),
          ),
          const Spacer(),
          Text(
            '${_currentIndex + 1} / ${_items.length}',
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

  Widget _buildCard() {
    final item = _current;
    final showAnswer =
        _status == _SpeakStatus.success || _status == _SpeakStatus.reveal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _buildPackHeader(),
          ),
          const SizedBox(height: AppSpacing.md),
          if (item.promptKind == WordChoicePromptKind.pastSimpleYesterday)
            _PastSimplePrompt(
              todaySentence: item.todaySentence ?? '',
              sceneEmoji: item.emoji,
            )
          else if (item.promptKind == WordChoicePromptKind.firstTimeFeeling)
            _FirstTimeFeelingPrompt(
              sceneEmoji: item.emoji,
              situationLabel: item.situationLabel ?? item.prompt,
            )
          else ...[
            if (item.promptKind != WordChoicePromptKind.compareIt) ...[
              Text(
                item.prompt,
                textAlign: TextAlign.center,
                style: AppTheme.latin(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (item.hasCompareVisuals)
              _CompareVisual(left: item.left!, right: item.right!)
            else
              Text(
                item.emoji,
                style: const TextStyle(fontSize: 64),
              ),
          ],
          const SizedBox(height: AppSpacing.md),
          Container(height: 1, color: AppColors.cardBorder),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (item.promptKind != WordChoicePromptKind.pastSimpleYesterday &&
                  item.promptKind != WordChoicePromptKind.firstTimeFeeling)
                const Text('🎤', style: TextStyle(fontSize: 18)),
              if (item.promptKind != WordChoicePromptKind.pastSimpleYesterday &&
                  item.promptKind != WordChoicePromptKind.firstTimeFeeling)
                const SizedBox(width: 8),
              Flexible(
                child: (item.promptKind ==
                                WordChoicePromptKind.pastSimpleYesterday ||
                            item.promptKind ==
                                WordChoicePromptKind.firstTimeFeeling) &&
                        !showAnswer
                    ? _PastSimpleHintLine(hint: item.yesterdayHint ?? '')
                    : Text(
                        _micPromptText(item, showAnswer),
                        textAlign: TextAlign.center,
                        style: AppTheme.latin(
                          fontSize: showAnswer ? 20 : 18,
                          fontWeight: FontWeight.w800,
                          color: showAnswer
                              ? const Color(0xFF2E9E5B)
                              : AppColors.charcoal,
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < item.options.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _OptionCard(
                    option: item.options[i],
                    highlighted: showAnswer && item.options[i].isCorrect,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInteractionArea() {
    switch (_status) {
      case _SpeakStatus.idle:
        return _buildMicPrompt();
      case _SpeakStatus.preparing:
        return _buildMicPrompt();
      case _SpeakStatus.listening:
        return _buildListeningState();
      case _SpeakStatus.evaluating:
        return _buildEvaluatingState();
      case _SpeakStatus.success:
        return _buildSuccessState();
      case _SpeakStatus.retry:
        return _buildRetryState();
      case _SpeakStatus.reveal:
        return _buildRevealState();
    }
  }

  Widget _buildMicPrompt() {
    final isTieredPrompt =
        _current.promptKind == WordChoicePromptKind.pastSimpleYesterday ||
            _current.promptKind == WordChoicePromptKind.firstTimeFeeling;

    return Column(
      children: [
        Text(
          isTieredPrompt
              ? 'พูดคำเดียว = Good · พูดทั้งประโยค = Perfect'
              : 'กดค้างเพื่อพูดคำตอบ',
          style: AppTheme.thai(fontSize: 15, color: Colors.white54),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        _buildMicButton(),
      ],
    );
  }

  Widget _buildMicButton() {
    return HoldToSpeakMicButton(
      phase: holdToSpeakPhase(
        isPreparing: _status == _SpeakStatus.preparing,
        isListening: _status == _SpeakStatus.listening,
      ),
      onLongPressStart: () => unawaited(_startListening()),
      onLongPressEnd: () => unawaited(_stopListening()),
    );
  }

  Widget _buildListeningState() {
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
              const Icon(Icons.mic, color: AppColors.listeningRed, size: 24),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Listening...',
                style: AppTheme.latin(fontSize: 15, color: Colors.white70),
              ),
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                backgroundColor: Colors.white12,
                color: AppColors.listeningRed,
                borderRadius: BorderRadius.circular(2),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _buildMicButton(),
      ],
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
    final isGood = _lastSuccessTier == WordChoiceAnswerTier.good;
    final accent = isGood ? const Color(0xFFE6A800) : AppColors.accentGreen;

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
              color: accent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: isGood
                ? const Center(
                    child: Text('👍', style: TextStyle(fontSize: 28)),
                  )
                : Icon(
                    Icons.check_rounded,
                    size: 36,
                    color: accent,
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isGood ? 'Good!' : 'Perfect!',
            style: AppTheme.latin(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          if (isGood) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _current.answerSentence,
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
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

  Widget _buildRevealState() {
    final correct = _current.correctOption;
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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.listeningRed.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('❌', style: TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'คำตอบคือ',
            style: AppTheme.thai(fontSize: 14, color: Colors.white54),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${correct.emoji} ${_current.answerSentence}',
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.bananaYellow,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'ฟังแล้วไปคำถัดไปนะ',
            style: AppTheme.thai(fontSize: 14, color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget _buildRetryState() {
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
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _sttSoftRetry ? '🎙️' : '❌',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      _sttSoftRetry
                          ? 'ไม่ได้ยินเสียง ลองอีกครั้งนะ'
                          : 'ยังไม่ถูก ลองอีกครั้งนะ',
                      style: AppTheme.thai(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.bananaYellow,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _sttSoftRetry
                    ? 'ยังไม่นับเป็นครั้งที่พลาด'
                    : 'พลาดได้อีก ${_maxFailsPerItem - _failCount} ครั้ง',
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
              onPressed: _retryItem,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(
                'ลองใหม่',
                style: AppTheme.thai(fontSize: 14),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.bananaYellow,
                minimumSize: const Size(48, 44),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
            ),
            if (!_sttSoftRetry) ...[
              const SizedBox(width: AppSpacing.md),
              TextButton.icon(
                onPressed: _nextItem,
                icon: const Icon(Icons.skip_next, size: 18),
                label: Text(
                  _isLast ? 'ออก' : 'ข้ามไป',
                  style: AppTheme.thai(fontSize: 14),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white54,
                  minimumSize: const Size(48, 44),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildPackHeader() {
    final title = WordChoicePools.packTitleFor(widget.poolId);
    final subtitle = WordChoicePools.packSubtitleFor(widget.poolId);
    final tagline = WordChoicePools.packTaglineFor(widget.poolId);
    final emoji = WordChoicePools.headerEmojiFor(widget.poolId);
    final labelStyle = AppTheme.latin(
      fontSize: 13,
      color: AppColors.mutedGray,
    );
    final subtitleStyle = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.charcoal,
    );
    final taglineStyle = AppTheme.latin(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.mutedGray,
    );

    if (subtitle != null || tagline != null) {
      return SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$emoji $title', style: labelStyle),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle, style: subtitleStyle),
            ],
            if (tagline != null) ...[
              const SizedBox(height: 2),
              Text(tagline, style: taglineStyle),
            ],
          ],
        ),
      );
    }

    return Text('$emoji $title', style: labelStyle);
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.option,
    required this.highlighted,
  });

  final WordChoiceOption option;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFFE8F8EF) : const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? const Color(0xFF2E9E5B) : AppColors.cardBorder,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          if (option.emoji.isNotEmpty) ...[
            Text(option.emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 8),
          ],
          Text(
            option.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
              height: 1.2,
            ),
          ),
          if (highlighted) ...[
            const SizedBox(height: 6),
            const Icon(
              Icons.check_circle_rounded,
              size: 18,
              color: Color(0xFF2E9E5B),
            ),
          ],
        ],
      ),
    );
  }
}

class _PastSimplePrompt extends StatelessWidget {
  const _PastSimplePrompt({
    required this.todaySentence,
    required this.sceneEmoji,
  });

  final String todaySentence;
  final String sceneEmoji;

  static const _yesterdayBlank = '?';

  @override
  Widget build(BuildContext context) {
    final lineStyle = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.charcoal,
      height: 1.4,
    );
    final labelStyle = AppTheme.latin(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.mutedGray,
    );
    final blankStyle = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.accentGreen,
      letterSpacing: 1.2,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Today → Yesterday', style: labelStyle),
        const SizedBox(height: AppSpacing.sm),
        if (sceneEmoji.isNotEmpty) ...[
          Text(sceneEmoji,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 48)),
          const SizedBox(height: AppSpacing.sm),
        ],
        RichText(
          text: TextSpan(
            style: lineStyle,
            children: [
              TextSpan(text: 'Today: ', style: labelStyle),
              TextSpan(text: todaySentence),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        RichText(
          text: TextSpan(
            style: lineStyle,
            children: [
              TextSpan(text: 'Yesterday : ', style: labelStyle),
              TextSpan(text: _yesterdayBlank, style: blankStyle),
            ],
          ),
        ),
      ],
    );
  }
}

class _FirstTimeFeelingPrompt extends StatelessWidget {
  const _FirstTimeFeelingPrompt({
    required this.sceneEmoji,
    required this.situationLabel,
  });

  final String sceneEmoji;
  final String situationLabel;

  @override
  Widget build(BuildContext context) {
    final situationStyle = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.charcoal,
      height: 1.35,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sceneEmoji.isNotEmpty) ...[
          Text(
            sceneEmoji,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 56),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(
          situationLabel,
          textAlign: TextAlign.center,
          style: situationStyle,
        ),
      ],
    );
  }
}

class _PastSimpleHintLine extends StatelessWidget {
  const _PastSimpleHintLine({required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context) {
    const blank = '___';
    final lineStyle = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.charcoal,
    );
    final blankStyle = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: AppColors.accentGreen,
    );
    final labelStyle = AppTheme.latin(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.mutedGray,
    );

    final parts = hint.split(blank);
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: lineStyle,
        children: [
          TextSpan(text: 'hint : ', style: labelStyle),
          if (parts.length == 1) TextSpan(text: hint),
          for (var i = 0; i < parts.length; i++) ...[
            if (parts[i].isNotEmpty) TextSpan(text: parts[i]),
            if (i < parts.length - 1) TextSpan(text: blank, style: blankStyle),
          ],
        ],
      ),
    );
  }
}

class _CompareVisual extends StatelessWidget {
  const _CompareVisual({
    required this.left,
    required this.right,
  });

  final WordChoiceCompareSide left;
  final WordChoiceCompareSide right;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _CompareSideView(side: left)),
        Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: Text(
            'vs',
            style: AppTheme.latin(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.mutedGray,
            ),
          ),
        ),
        Expanded(child: _CompareSideView(side: right)),
      ],
    );
  }
}

class _CompareSideView extends StatelessWidget {
  const _CompareSideView({required this.side});

  final WordChoiceCompareSide side;

  static const _baseEmojiSize = 52.0;

  @override
  Widget build(BuildContext context) {
    final size = _baseEmojiSize * side.scale.clamp(0.7, 1.6);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _baseEmojiSize * 1.6,
          child: Center(
            child: Text(
              side.emoji,
              style: TextStyle(fontSize: size, height: 1),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        if (side.caption != null) ...[
          const SizedBox(height: 4),
          Text(
            side.caption!,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
        ],
      ],
    );
  }
}
