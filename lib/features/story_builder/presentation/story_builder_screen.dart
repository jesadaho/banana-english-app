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
import '../domain/story_builder_item.dart';
import '../domain/story_builder_match.dart';
import '../domain/story_builder_pools.dart';
import '../domain/story_builder_progress.dart';
import '../domain/story_builder_result.dart';

enum _StoryStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal
}

class StoryBuilderScreen extends ConsumerStatefulWidget {
  const StoryBuilderScreen({super.key, required this.poolId});

  final String poolId;

  @override
  ConsumerState<StoryBuilderScreen> createState() => _StoryBuilderScreenState();
}

class _StoryBuilderScreenState extends ConsumerState<StoryBuilderScreen> {
  static const _maxFailsPerItem = 2;
  static const _purple = Color(0xFF6B4EFF);

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  int _failCount = 0;
  _StoryStatus _status = _StoryStatus.idle;
  String? _transcript;
  StoryBuilderAnswerTier? _lastSuccessTier;
  Timer? _successAdvanceTimer;
  final _revealHold = RevealHold();
  bool _finishing = false;
  bool _sttSoftRetry = false;

  List<StoryBuilderItem> _items = [];
  final List<StoryBuilderRoundResult> _rounds = [];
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
      _items = StoryBuilderPools.deal(widget.poolId);
      _currentIndex = 0;
      _failCount = 0;
      _rounds.clear();
      _loaded = true;
    });
  }

  StoryBuilderItem get _current => _items[_currentIndex];

  bool get _isLast => _currentIndex >= _items.length - 1;

  bool get _showSampleHint =>
      _currentIndex == 0 && (_current.sampleHint?.trim().isNotEmpty ?? false);

  void _recordRound(
    StoryBuilderRoundOutcome outcome, {
    StoryBuilderAnswerTier tier = StoryBuilderAnswerTier.perfect,
  }) {
    if (_rounds.length > _currentIndex) return;
    _rounds.add(
      StoryBuilderRoundResult.fromItem(
        _current,
        outcome: outcome,
        tier: tier,
      ),
    );
  }

  Future<StoryBuilderAnswerTier> _gradeUtterance(String transcript) async {
    var tier = evaluateStoryBuilderAnswer(
      transcript,
      _current.emoji,
      _current.answerEn,
      freeStory: _current.isFreeStory,
    );
    if (tier.passes) return tier;

    final trimmed = transcript.trim();
    if (trimmed.isEmpty) return tier;

    try {
      final apiTier = await ref
          .read(miniGameRepositoryProvider)
          .evaluateStoryBuilderUtterance(
            transcript: trimmed,
            emojiSet: _current.emoji,
            targetEn: _current.answerEn,
          );
      if (apiTier != null) {
        tier = StoryBuilderAnswerTierX.fromApi(apiTier);
      }
    } catch (e) {
      debugPrint('Story builder AI grade failed: $e');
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
      final resultArgs = StoryBuilderResultArgs(
        poolId: widget.poolId,
        rounds: List<StoryBuilderRoundResult>.from(_rounds),
      );
      await ref
          .read(storyBuilderCompletedProvider.notifier)
          .markCompleted(widget.poolId);
      if (resultArgs.isPerfect) {
        await ref
            .read(storyBuilderPerfectProvider.notifier)
            .markPerfect(widget.poolId);
      }
      if (!mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: widget.poolId,
        resultPath: '/learn/story-builder/${widget.poolId}/result',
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

  void _leaveGame() => unawaited(_finishGame(markComplete: false));

  Future<void> _startListening() async {
    if (_status == _StoryStatus.preparing ||
        _status == _StoryStatus.listening ||
        _status == _StoryStatus.success ||
        _status == _StoryStatus.reveal) {
      return;
    }
    logMicPressed(ref, 'story_builder');

    setState(() {
      _status = _StoryStatus.preparing;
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
                _status = _StoryStatus.listening;
              case MicSessionPhase.idle:
                _status = _StoryStatus.idle;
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
      if (mounted) setState(() => _status = _StoryStatus.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _StoryStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _StoryStatus.listening) return;
    setState(() => _status = _StoryStatus.evaluating);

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
        _recordRound(StoryBuilderRoundOutcome.success, tier: tier);
        setState(() {
          _transcript = transcript;
          _lastSuccessTier = tier;
          _status = _StoryStatus.success;
        });
        unawaited(_playSuccessSfx());
        if (!_current.isFreeStory) {
          unawaited(ref.read(ttsServiceProvider).speak(_current.answerEn));
        }
        _scheduleAdvance(after: _StoryStatus.success);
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
      _status = _StoryStatus.retry;
      _sttSoftRetry = true;
    });
  }

  void _handleMiss({String? transcript}) {
    playWrongWarningHaptic();
    final nextFails = _failCount + 1;
    if (nextFails >= _maxFailsPerItem) {
      _recordRound(StoryBuilderRoundOutcome.revealed);
      setState(() {
        _failCount = nextFails;
        _transcript = transcript;
        _status = _StoryStatus.reveal;
        _sttSoftRetry = false;
      });
      _scheduleAdvance(
        after: _StoryStatus.reveal,
        speech: ref.read(ttsServiceProvider).speak(_current.answerEn),
      );
      return;
    }

    setState(() {
      _failCount = nextFails;
      _transcript = transcript;
      _status = _StoryStatus.retry;
      _sttSoftRetry = false;
    });
  }

  void _scheduleAdvance({
    required _StoryStatus after,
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
      _status = _StoryStatus.idle;
      _transcript = null;
      _lastSuccessTier = null;
      _sttSoftRetry = false;
    });
  }

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  void _retryItem() {
    setState(() {
      _status = _StoryStatus.idle;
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
      _status = _StoryStatus.idle;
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
            child: Text(
              'ไม่มีโจทย์สำหรับเกมนี้',
              style: AppTheme.thai(fontSize: 16, color: Colors.white70),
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
            _buildTopBar(),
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

  Widget _buildTopBar() {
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
        _status == _StoryStatus.success || _status == _StoryStatus.reveal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '🧩 Story Builder',
            style: AppTheme.latin(fontSize: 13, color: AppColors.mutedGray),
          ),
          const SizedBox(height: 4),
          Text(
            StoryBuilderPools.promptEnFor(widget.poolId),
            style: AppTheme.latin(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _purple,
              height: 1.35,
            ),
          ),
          if (_current.storyTitle?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 4),
            Text(
              _current.storyTitle!.trim(),
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _buildPictureSequence(item),
          if (_showSampleHint && !showAnswer) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F0FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sample hint',
                    style: AppTheme.latin(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _purple,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _current.sampleHint!.trim(),
                    style: AppTheme.latin(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.charcoal,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (showAnswer &&
              !(_status == _StoryStatus.success && item.isFreeStory)) ...[
            const SizedBox(height: AppSpacing.md),
            Container(height: 1, color: AppColors.cardBorder),
            const SizedBox(height: AppSpacing.md),
            Text(
              item.isFreeStory && _status == _StoryStatus.reveal
                  ? 'Free story — tell your favorite memory!'
                  : item.answerEn,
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
      ),
    );
  }

  Widget _buildPictureSequence(StoryBuilderItem item) {
    final sequence = item.emoji.trim();
    if (!item.hasArrowSequence) {
      return Text(
        sequence,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 52, height: 1.2),
      );
    }

    final frames = sequence
        .split('→')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList(growable: false);

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 10,
      children: [
        for (var i = 0; i < frames.length; i++) ...[
          if (i > 0)
            Text(
              '→',
              style: AppTheme.latin(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
              ),
            ),
          Text(
            frames[i],
            style: TextStyle(
              fontSize: frames[i].length > 3 ? 40 : 44,
              height: 1.1,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInteractionArea() {
    switch (_status) {
      case _StoryStatus.idle:
        return _buildMicPrompt();
      case _StoryStatus.preparing:
        return _buildMicPrompt();
      case _StoryStatus.listening:
        return _buildListeningState();
      case _StoryStatus.evaluating:
        return _buildEvaluatingState();
      case _StoryStatus.success:
        return _buildSuccessState();
      case _StoryStatus.retry:
        return _buildRetryState();
      case _StoryStatus.reveal:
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
        isPreparing: _status == _StoryStatus.preparing,
        isListening: _status == _StoryStatus.listening,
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
            _lastSuccessTier == StoryBuilderAnswerTier.closeEnough
                ? 'สื่อสารได้แล้ว!'
                : 'เยี่ยมมาก!',
            style: AppTheme.thai(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.accentGreen,
            ),
          ),
          if (_lastSuccessTier == StoryBuilderAnswerTier.closeEnough) ...[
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
