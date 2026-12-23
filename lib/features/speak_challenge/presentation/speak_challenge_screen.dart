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
import '../domain/speak_challenge_item.dart';
import '../domain/speak_challenge_match.dart';
import '../domain/speak_challenge_pools.dart';
import '../domain/speak_challenge_progress.dart';
import '../domain/speak_challenge_result.dart';

enum _SpeakStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal
}

/// Speak full English sentences from Thai / emoji / situation prompts.
class SpeakChallengeScreen extends ConsumerStatefulWidget {
  const SpeakChallengeScreen({
    super.key,
    required this.poolId,
  });

  final String poolId;

  @override
  ConsumerState<SpeakChallengeScreen> createState() =>
      _SpeakChallengeScreenState();
}

class _SpeakChallengeScreenState extends ConsumerState<SpeakChallengeScreen> {
  static const _maxFailsPerItem = 2;
  static const _purple = Color(0xFF6B4EFF);

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  int _failCount = 0;
  _SpeakStatus _status = _SpeakStatus.idle;
  String? _transcript;
  SpeakChallengeAnswerTier? _lastSuccessTier;
  Timer? _successAdvanceTimer;
  final _revealHold = RevealHold();
  bool _finishing = false;
  bool _sttSoftRetry = false;

  List<SpeakChallengeItem> _items = [];
  final List<SpeakChallengeRoundResult> _rounds = [];
  bool _loaded = false;
  MicSessionFlow? _micSession;

  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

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
      _items = SpeakChallengePools.deal(widget.poolId);
      _currentIndex = 0;
      _failCount = 0;
      _rounds.clear();
      _loaded = true;
    });
  }

  SpeakChallengeItem get _current => _items[_currentIndex];

  bool get _isLast => _currentIndex >= _items.length - 1;

  String get _typeLabel {
    switch (_current.type) {
      case SpeakChallengeType.thaiToEnglish:
        return 'Easy · Thai → English';
      case SpeakChallengeType.emojiToEnglish:
        return 'Emoji → English';
      case SpeakChallengeType.situation:
        return 'Situation';
      case SpeakChallengeType.mixed:
        return 'Mixed';
      case SpeakChallengeType.pastSimpleScene:
        return 'Past Simple · Vacation';
    }
  }

  String? get _gradingPromptEn {
    final item = _current;
    if (item.type == SpeakChallengeType.pastSimpleScene) {
      return item.sentenceHint?.trim();
    }
    if (item.type == SpeakChallengeType.situation) {
      final hint = item.sentenceHint?.trim();
      if (hint != null && hint.isNotEmpty) return hint;
    }
    return item.npcLineEn;
  }

  String? get _gradingPromptTh {
    final item = _current;
    if (item.type == SpeakChallengeType.pastSimpleScene) {
      final verbs = item.expectedVerbs?.trim();
      if (verbs == null || verbs.isEmpty) {
        return 'Must use past tense (verb form 2). Accept valid alternatives.';
      }
      return 'Expected verbs (past tense): $verbs. Must use past tense (verb form 2). Accept valid alternatives.';
    }
    return item.promptTh;
  }

  void _recordRound(
    SpeakChallengeRoundOutcome outcome, {
    SpeakChallengeAnswerTier tier = SpeakChallengeAnswerTier.perfect,
  }) {
    if (_rounds.length > _currentIndex) return;
    _rounds.add(
      SpeakChallengeRoundResult.fromItem(
        _current,
        outcome: outcome,
        tier: tier,
      ),
    );
  }

  Future<SpeakChallengeAnswerTier> _gradeUtterance(String transcript) async {
    var tier = evaluateSpeakChallengeAnswer(
      transcript,
      _current.answerEn,
      promptTh: _gradingPromptTh,
      promptEn: _gradingPromptEn,
      expectedVerbs: _current.expectedVerbs,
      requirePastTense: _current.type == SpeakChallengeType.pastSimpleScene,
    );
    if (tier.passes) return tier;

    final trimmed = transcript.trim();
    if (trimmed.isEmpty) return tier;

    try {
      final apiTier = await ref
          .read(miniGameRepositoryProvider)
          .evaluateSpeakChallengeUtterance(
            transcript: trimmed,
            targetEn: _current.answerEn,
            promptTh: _gradingPromptTh,
            promptEn: _gradingPromptEn,
          );
      if (apiTier != null) {
        tier = speakChallengeTierFromApi(apiTier);
      }
    } catch (e) {
      debugPrint('Speak challenge AI grade failed: $e');
    }
    return tier;
  }

  Future<void> _finishGame({required bool markComplete}) async {
    if (_finishing) return;
    _finishing = true;
    _successAdvanceTimer?.cancel();
    _revealHold.cancel();
    await ref.read(ttsServiceProvider).stop();

    if (markComplete) {
      final resultArgs = SpeakChallengeResultArgs(
        poolId: widget.poolId,
        rounds: List<SpeakChallengeRoundResult>.from(_rounds),
      );
      await ref
          .read(speakChallengeCompletedProvider.notifier)
          .markCompleted(widget.poolId);
      if (resultArgs.isPerfect) {
        await ref
            .read(speakChallengePerfectProvider.notifier)
            .markPerfect(widget.poolId);
      }
      if (!mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: widget.poolId,
        resultPath: '/learn/speak-challenge/${widget.poolId}/result',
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
    logMicPressed(ref, 'speak_challenge');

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
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
                expectedWords: _items.map((e) => e.answerEn),
                likelyPhrase: _current.answerEn,
              );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      final tier = await _gradeUtterance(transcript);

      if (tier.passes) {
        _recordRound(SpeakChallengeRoundOutcome.success, tier: tier);
        setState(() {
          _transcript = transcript;
          _lastSuccessTier = tier;
          _status = _SpeakStatus.success;
        });
        unawaited(_playSuccessSfx());
        unawaited(ref.read(ttsServiceProvider).speak(_current.answerEn));
        _scheduleAdvance(after: _SpeakStatus.success);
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
      _recordRound(SpeakChallengeRoundOutcome.revealed);
      setState(() {
        _failCount = nextFails;
        _transcript = transcript;
        _status = _SpeakStatus.reveal;
        _sttSoftRetry = false;
      });
      _scheduleAdvance(
        after: _SpeakStatus.reveal,
        speech: ref.read(ttsServiceProvider).speak(_current.answerEn),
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
                  'ไม่มีโจทย์สำหรับเกมนี้',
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
          if (item.type == SpeakChallengeType.pastSimpleScene)
            _buildPastSimpleSceneHeader()
          else if (SpeakChallengePools.packSubtitleFor(widget.poolId) != null)
            _buildPackHeader()
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '🗣️ Speak Challenge',
                style: AppTheme.latin(
                  fontSize: 13,
                  color: AppColors.mutedGray,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _typeLabel,
                style: AppTheme.latin(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _purple,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (item.type == SpeakChallengeType.situation)
            _buildSituationPrompt(item, showAnswer: showAnswer)
          else if (item.type == SpeakChallengeType.pastSimpleScene)
            _buildPastSimpleScenePrompt(item, showAnswer: showAnswer)
          else
            _buildStandardPrompt(item, showAnswer: showAnswer),
        ],
      ),
    );
  }

  Widget _buildPastSimpleSceneHeader() {
    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🎤 Speak Challenge',
            style: AppTheme.latin(
              fontSize: 13,
              color: AppColors.mutedGray,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Last Vacation',
            style: AppTheme.latin(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _purple,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Talk about what you did.',
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.mutedGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPackHeader() {
    final subtitle = SpeakChallengePools.packSubtitleFor(widget.poolId);
    final tagline = SpeakChallengePools.packTaglineFor(widget.poolId);
    final typeLabel = SpeakChallengePools.packTypeLabelFor(widget.poolId);
    final emoji = SpeakChallengePools.headerEmojiFor(widget.poolId);

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$emoji Speak Challenge',
            style: AppTheme.latin(
              fontSize: 13,
              color: AppColors.mutedGray,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTheme.latin(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _purple,
              ),
            ),
          ],
          if (typeLabel != null) ...[
            const SizedBox(height: 2),
            Text(
              typeLabel,
              style: AppTheme.latin(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _purple,
              ),
            ),
          ],
          if (tagline != null) ...[
            const SizedBox(height: 2),
            Text(
              tagline,
              style: AppTheme.latin(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStandardPrompt(
    SpeakChallengeItem item, {
    required bool showAnswer,
  }) {
    final emoji = item.displayEmoji;
    final th = item.promptTh?.trim() ?? '';

    return Column(
      children: [
        if (emoji.isNotEmpty) Text(emoji, style: const TextStyle(fontSize: 64)),
        if (emoji.isNotEmpty) const SizedBox(height: AppSpacing.md),
        if (th.isNotEmpty && !showAnswer) ...[
          Text(
            th,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'พูดเป็นภาษาอังกฤษ',
            style: AppTheme.thai(fontSize: 13, color: AppColors.mutedGray),
          ),
        ],
        if (item.type == SpeakChallengeType.emojiToEnglish && !showAnswer)
          Text(
            'พูดประโยคจากอิโมจิ',
            style: AppTheme.thai(fontSize: 14, color: AppColors.mutedGray),
          ),
        if (showAnswer) ...[
          Container(height: 1, color: AppColors.cardBorder),
          const SizedBox(height: AppSpacing.md),
          Text(
            item.answerEn,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
              height: 1.3,
            ),
          ),
          if (th.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              th,
              textAlign: TextAlign.center,
              style: AppTheme.thai(
                fontSize: 14,
                color: AppColors.mutedGray,
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildPastSimpleScenePrompt(
    SpeakChallengeItem item, {
    required bool showAnswer,
  }) {
    final emoji = item.displayEmoji;
    final hint = item.sentenceHint?.trim() ?? '';

    return Column(
      children: [
        if (emoji.isNotEmpty) Text(emoji, style: const TextStyle(fontSize: 56)),
        if (emoji.isNotEmpty) const SizedBox(height: AppSpacing.md),
        if (hint.isNotEmpty && !showAnswer) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F0FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'hint',
                  style: AppTheme.latin(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _purple,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hint,
                  style: AppTheme.latin(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (showAnswer) ...[
          Container(height: 1, color: AppColors.cardBorder),
          const SizedBox(height: AppSpacing.md),
          Text(
            item.answerEn,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.charcoal,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSituationPrompt(
    SpeakChallengeItem item, {
    required bool showAnswer,
  }) {
    final emoji = item.displayEmoji;
    final npc = item.npcName?.trim() ?? 'NPC';
    final line = item.npcLineEn?.trim() ?? '';
    final hint = item.sentenceHint?.trim() ?? '';

    return Column(
      children: [
        if (emoji.isNotEmpty) Text(emoji, style: const TextStyle(fontSize: 48)),
        if (emoji.isNotEmpty) const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F0FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                npc,
                style: AppTheme.thai(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _purple,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                line,
                style: AppTheme.latin(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.charcoal,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (hint.isNotEmpty && !showAnswer) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F0FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'hint',
                  style: AppTheme.latin(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _purple,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hint,
                  style: AppTheme.latin(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.charcoal,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          showAnswer
              ? item.answerEn
              : hint.isEmpty
                  ? 'คุณจะตอบว่าอย่างไร?'
                  : 'พูดประโยคให้ครบตาม hint',
          textAlign: TextAlign.center,
          style: showAnswer
              ? AppTheme.latin(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                )
              : AppTheme.thai(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
        ),
      ],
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
    return Column(
      children: [
        Text(
          'กดค้างเพื่อพูดประโยค',
          style: AppTheme.thai(fontSize: 15, color: Colors.white54),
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
            _lastSuccessTier == SpeakChallengeAnswerTier.closeEnough
                ? 'สื่อสารได้แล้ว!'
                : 'เยี่ยมมาก!',
            style: AppTheme.thai(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.accentGreen,
            ),
          ),
          if (_lastSuccessTier == SpeakChallengeAnswerTier.closeEnough) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'ใกล้เคียงมาก — ลองพูดเต็มประโยคในชีวิตจริงนะ',
              style: AppTheme.thai(fontSize: 13, color: Colors.white54),
              textAlign: TextAlign.center,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text('❌', style: TextStyle(fontSize: 22)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'คำตอบคือ',
            style: AppTheme.thai(fontSize: 14, color: Colors.white54),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _current.answerEn,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.bananaYellow,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'ฟังแล้วไปข้อถัดไปนะ',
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
              Text(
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
              label: Text('ลองใหม่', style: AppTheme.thai(fontSize: 14)),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.bananaYellow,
                minimumSize: const Size(48, 44),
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
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
