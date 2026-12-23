import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/reveal_hold.dart';
import '../../../core/feedback/correct_success_feedback.dart';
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
import '../../settings/domain/rate_app.dart';
import '../data/explain_it_providers.dart';
import '../domain/explain_it_item.dart';
import '../domain/explain_it_pools.dart';
import '../domain/explain_it_progress.dart';
import '../domain/explain_it_result.dart';
import '../domain/explain_it_score.dart';
import '../domain/explain_it_topics.dart';

enum _ExplainItStatus {
  idle,
  preparing,
  listening,
  evaluating,
  success,
  retry,
  reveal,
}

/// Emoji target → explain in English (Explain It).
class ExplainItScreen extends ConsumerStatefulWidget {
  const ExplainItScreen({
    super.key,
    required this.topicId,
  });

  final String topicId;

  @override
  ConsumerState<ExplainItScreen> createState() => _ExplainItScreenState();
}

class _ExplainItScreenState extends ConsumerState<ExplainItScreen> {
  static const _navy = Color(0xFF1E3A5F);
  static const _feedbackDelay = Duration(milliseconds: 850);
  static const _correctFeedbackDelay = Duration(milliseconds: 1850);
  static const _wrongFeedbackDelay = Duration(milliseconds: 2850);

  final AudioPlayer _sfxPlayer = AudioPlayer();
  int _currentIndex = 0;
  bool _hintVisible = false;
  _ExplainItStatus _status = _ExplainItStatus.idle;
  String? _transcript;
  ExplainItScore? _lastScore;
  Timer? _advanceTimer;
  final _revealHold = RevealHold();

  /// The current item was missed once and is being tried again.
  bool _secondTry = false;

  /// What was heard on that miss, until the mic opens again.
  String? _missHeard;
  bool _finishing = false;

  List<ExplainItItem> _items = [];
  final List<ExplainItRoundResult> _rounds = [];
  bool _loaded = false;
  MicSessionFlow? _micSession;

  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  ExplainItTopic? get _topic => ExplainItTopics.byId(widget.topicId);

  @override
  void initState() {
    super.initState();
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
    final items = await ref.read(explainItRepositoryProvider).fetchDeal(
          widget.topicId,
        );
    if (!mounted) return;
    setState(() {
      _items = items;
      _currentIndex = 0;
      _hintVisible = false;
      _rounds.clear();
      _loaded = true;
      _status = _ExplainItStatus.idle;
    });
  }

  ExplainItItem get _current => _items[_currentIndex];

  bool get _isLast => _currentIndex >= _items.length - 1;

  bool get _busy =>
      _status == _ExplainItStatus.evaluating ||
      _status == _ExplainItStatus.success ||
      _status == _ExplainItStatus.reveal;

  void _recordRound({
    required ExplainItScore score,
    required String transcript,
  }) {
    if (_rounds.length > _currentIndex) return;
    _rounds.add(
      ExplainItRoundResult(
        itemId: _current.id,
        emoji: _current.emoji,
        exampleDescriptionEn: _current.exampleDescriptionEn,
        score: score,
        transcript: transcript,
      ),
    );
  }

  Future<void> _markDiscovered(String itemId) async {
    await ref.read(explainItDiscoveredProvider.notifier).markDiscovered(
          topicId: widget.topicId,
          itemId: itemId,
        );
  }

  Future<void> _finishGame({required bool markComplete}) async {
    if (_finishing) return;
    _finishing = true;
    _advanceTimer?.cancel();
    _revealHold.cancel();
    await ref.read(ttsServiceProvider).stop();

    if (markComplete) {
      final isChallenge = ExplainItTopics.isChallenge(widget.topicId);
      final correct = _rounds.where((r) => r.success).length;
      final dealCount = isChallenge
          ? ExplainItTopics.challengeDealCount
          : ExplainItPools.dealCount;
      if (!isChallenge &&
          correct == dealCount &&
          _rounds.length == dealCount &&
          _items.length == dealCount) {
        await ref.read(explainItPerfectProvider.notifier).markPerfect(
              topicId: widget.topicId,
            );
      }
      if (!mounted) return;
      goFeedbackPromptOrResult(
        context,
        ref,
        prefs: ref.read(sharedPreferencesProvider),
        contentId: widget.topicId,
        resultPath: '/games/explain-it/${widget.topicId}/result',
        extra: ExplainItResultArgs(
          topicId: widget.topicId,
          rounds: List<ExplainItRoundResult>.from(_rounds),
        ),
      );
      return;
    }

    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/games/explain-it');
    }
  }

  void _leave() => unawaited(_finishGame(markComplete: false));

  Future<void> _playSuccessSfx() => playCorrectSuccessSfx(_sfxPlayer);

  void _scheduleAdvance({
    required _ExplainItStatus after,
    Duration? delay,
  }) {
    _advanceTimer?.cancel();
    _advanceTimer = Timer(delay ?? _feedbackDelay, () {
      if (!mounted || _status != after) return;
      _advance();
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
      _hintVisible = false;
      _transcript = null;
      _lastScore = null;
      _status = _ExplainItStatus.idle;
    });
  }

  void _onHint() {
    if (_hintVisible || _busy) return;
    setState(() => _hintVisible = true);
  }

  Future<void> _startListening() async {
    if (_busy ||
        _status == _ExplainItStatus.preparing ||
        _status == _ExplainItStatus.listening) {
      return;
    }
    logMicPressed(ref, 'explain_it');

    setState(() {
      _status = _ExplainItStatus.preparing;
      _missHeard = null;
      _transcript = null;
      _lastScore = null;
    });

    final flow = _micFlow;
    try {
      final ok = await flow.begin(
        onPhaseChanged: (phase) {
          if (!mounted) return;
          setState(() {
            switch (phase) {
              case MicSessionPhase.listening:
                _status = _ExplainItStatus.listening;
              case MicSessionPhase.idle:
                if (_status == _ExplainItStatus.listening ||
                    _status == _ExplainItStatus.preparing) {
                  _status = _ExplainItStatus.idle;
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
      if (mounted) setState(() => _status = _ExplainItStatus.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _ExplainItStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _ExplainItStatus.listening) return;
    setState(() => _status = _ExplainItStatus.evaluating);

    try {
      final transcript = await ref
          .read(groqSttServiceProvider)
          .stopAndTranscribe(
            prompt: 'The learner is describing an everyday object in English.',
          );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);

      final score = await ref.read(explainItRepositoryProvider).evaluate(
            transcript: transcript,
            item: _current,
          );

      if (!mounted) return;

      if (score.passes) {
        _recordRound(score: score, transcript: transcript);
        unawaited(_markDiscovered(_current.id));
        setState(() {
          _transcript = transcript;
          _lastScore = score;
          _missHeard = null;
          _status = _ExplainItStatus.success;
        });
        unawaited(_playSuccessSfx());
        unawaited(
          ref.read(ttsServiceProvider).speak(_current.exampleDescriptionEn),
        );
        _scheduleAdvance(
          after: _ExplainItStatus.success,
          delay: _correctFeedbackDelay,
        );
        return;
      }

      _handleMiss(transcript: transcript, score: score);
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
      _status = _ExplainItStatus.retry;
    });
  }

  void _handleMiss(
      {required String transcript, required ExplainItScore score}) {
    playWrongWarningHaptic();

    _recordRound(score: score, transcript: transcript);
    // First miss: try again with no example shown. The first score is the one
    // that counts. Challenge has a leaderboard, so it stays one try.
    if (!_secondTry && !ExplainItTopics.isChallenge(widget.topicId)) {
      final locale = ref.read(contentLocaleProvider);
      final message = secondTryMessage(
        english: ContentLocaleResolver.isEnglish(locale),
      );
      setState(() {
        _secondTry = true;
        _missHeard = transcript;
        _transcript = score.saidTargetWord
            ? '${ContentLocaleResolver.explainItSaidTargetWord(locale)}\n$message'
            : message;
        _lastScore = score;
        _status = _ExplainItStatus.retry;
      });
      return;
    }
    unawaited(_markDiscovered(_current.id));
    setState(() {
      _transcript = transcript;
      _lastScore = score;
      _missHeard = null;
      _status = _ExplainItStatus.reveal;
    });
    _advanceTimer?.cancel();
    _revealHold.start(
      speech: ref
          .read(ttsServiceProvider)
          .speak(_current.exampleDescriptionEn),
      minimum: _wrongFeedbackDelay,
      then: () {
        if (!mounted || _status != _ExplainItStatus.reveal) return;
        _advance();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final topic = _topic;
    final showScoreDebug = settingsDebugVisible(
      ref.watch(settingsDebugUnlockedProvider),
    );

    if (!_loaded) {
      return const Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_items.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          child: Center(
            child: Text(
              ContentLocaleResolver.settingsComingSoon(locale),
              style: textStyle(fontSize: 16, color: AppColors.mutedGray),
            ),
          ),
        ),
      );
    }

    final total = _items.length;
    final step = _currentIndex + 1;

    return RevealTapArea(
      hold: _revealHold,
      active: _status == _ExplainItStatus.reveal,
      child: Scaffold(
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
                score: _rounds.fold<int>(0, (sum, r) => sum + r.score.total),
                segmentStates: [
                  for (var i = 0; i < total; i++)
                    if (i < _rounds.length)
                      (_rounds[i].success
                          ? _SegmentState.passed
                          : _SegmentState.partial)
                    else if (i == _currentIndex)
                      _SegmentState.current
                    else
                      _SegmentState.upcoming,
                ],
                locale: locale,
                textStyle: textStyle,
                onBack: _leave,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Column(
                  children: [
                    Center(
                      child: _TopicChip(
                        emoji: topic?.emoji ??
                            (ExplainItTopics.isChallenge(widget.topicId)
                                ? '⚡'
                                : '🎲'),
                        label: topic?.tagEn ??
                            (ExplainItTopics.isChallenge(widget.topicId)
                                ? 'CHALLENGE'
                                : 'TOPIC'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: _TargetCard(
                        emoji: _current.emoji,
                        targetEn: _current.targetEn,
                        exampleDescriptionEn: _current.exampleDescriptionEn,
                        score: _lastScore,
                        isCorrect: _status == _ExplainItStatus.success,
                        isWrong: _status == _ExplainItStatus.reveal,
                        hintVisible: _hintVisible,
                        locale: locale,
                        softError: _status == _ExplainItStatus.retry
                            ? _transcript
                            : null,
                        textStyle: textStyle,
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
                    if ((_status == _ExplainItStatus.success ||
                            _status == _ExplainItStatus.reveal) &&
                        (_transcript ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: _HeardPill(
                          text: _transcript!.trim(),
                          score: _lastScore?.total,
                          success: _status == _ExplainItStatus.success,
                          saidTargetWord: _lastScore?.saidTargetWord ?? false,
                        ),
                      ),
                    ],
                    if (showScoreDebug && _lastScore != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: _ExplainItScoreDebugPanel(
                          score: _lastScore!,
                          transcript: _transcript ?? '',
                          targetEn: _current.targetEn,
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
                  Visibility(
                    visible: _status != _ExplainItStatus.success &&
                        _status != _ExplainItStatus.reveal,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: _HintButton(
                      locale: locale,
                      textStyle: textStyle,
                      enabled: !_busy && !_hintVisible,
                      onTap: _onHint,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_status == _ExplainItStatus.evaluating)
                    const SizedBox(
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
                  else
                    HoldToSpeakMicButton(
                      size: 84,
                      idleColor: AppColors.bananaYellow,
                      phase: holdToSpeakPhase(
                        isPreparing: _status == _ExplainItStatus.preparing,
                        isListening: _status == _ExplainItStatus.listening,
                      ),
                      enabled: !_busy &&
                          (_status == _ExplainItStatus.idle ||
                              _status == _ExplainItStatus.preparing ||
                              _status == _ExplainItStatus.listening ||
                              _status == _ExplainItStatus.retry),
                      onLongPressStart: () => unawaited(_startListening()),
                      onLongPressEnd: () => unawaited(_stopListening()),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    _status == _ExplainItStatus.evaluating
                        ? ContentLocaleResolver.explainItChecking(locale)
                        : _status == _ExplainItStatus.listening
                            ? (en ? 'Listening...' : 'กำลังฟัง...')
                            : _status == _ExplainItStatus.reveal
                                ? tapToContinueLabel(english: en)
                                : ContentLocaleResolver.explainItTapToSpeak(locale),
                    style: textStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: _navy,
                    ),
                  ),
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

enum _SegmentState { passed, partial, current, upcoming }

class _PlayHeader extends StatelessWidget {
  const _PlayHeader({
    required this.step,
    required this.total,
    required this.score,
    required this.segmentStates,
    required this.locale,
    required this.textStyle,
    required this.onBack,
  });

  final int step;
  final int total;
  final int score;
  final List<_SegmentState> segmentStates;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final VoidCallback onBack;

  static const _navy = Color(0xFF1E3A5F);
  static const _passed = Color(0xFF2ECC71);
  static const _partial = Color(0xFFFFB300);
  static const _current = Color(0xFFE91E8C);
  static const _upcoming = Color(0xFF9E9E9E);

  Color _colorFor(_SegmentState state) {
    switch (state) {
      case _SegmentState.passed:
        return _passed;
      case _SegmentState.partial:
        return _partial;
      case _SegmentState.current:
        return _current;
      case _SegmentState.upcoming:
        return _upcoming;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: onBack,
              style: IconButton.styleFrom(
                foregroundColor: _navy,
                minimumSize: const Size(40, 40),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 26),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    for (var i = 0; i < segmentStates.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: _colorFor(segmentStates[i]),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  ContentLocaleResolver.explainItQuestionOf(
                    locale,
                    step,
                    total,
                  ),
                  style: textStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
              ),
              Text(
                ContentLocaleResolver.explainItScoreLabel(locale, score),
                style: textStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _navy,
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

class _TargetCard extends StatelessWidget {
  const _TargetCard({
    required this.emoji,
    required this.targetEn,
    required this.exampleDescriptionEn,
    required this.score,
    required this.isCorrect,
    required this.isWrong,
    required this.hintVisible,
    required this.locale,
    required this.softError,
    required this.textStyle,
  });

  final String emoji;
  final String targetEn;
  final String exampleDescriptionEn;
  final ExplainItScore? score;
  final bool isCorrect;
  final bool isWrong;
  final bool hintVisible;
  final ContentLocale locale;
  final String? softError;
  final _TextStyleBuilder textStyle;

  static const _navy = Color(0xFF1E3A5F);
  static const _forbiddenRed = Color(0xFFE53935);

  Color _feedbackColor() {
    if (isCorrect) return AppColors.accentGreen;
    if (score?.saidTargetWord ?? false) return _forbiddenRed;
    return AppColors.scoreOrange;
  }

  @override
  Widget build(BuildContext context) {
    final showFeedback = isCorrect || isWrong;
    final feedbackColor = _feedbackColor();

    return Container(
      width: double.infinity,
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCorrect
                  ? AppColors.accentGreen
                  : isWrong
                      ? feedbackColor
                      : AppColors.bananaYellow,
              shape: BoxShape.circle,
            ),
            child: isCorrect
                ? const Icon(
                    Icons.check_rounded,
                    size: 22,
                    color: AppColors.white,
                  )
                : isWrong
                    ? const Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: AppColors.white,
                      )
                    : Text(
                        'EN',
                        style: AppTheme.latin(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: _navy,
                        ),
                      ),
          ),
          const SizedBox(height: 16),
          Text(emoji, style: AppTheme.emoji(72)),
          const SizedBox(height: 10),
          Text(
            targetEn,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: _navy,
              height: 1.1,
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
          if (showFeedback && score != null) ...[
            Text(
              score!.saidTargetWord
                  ? ContentLocaleResolver.explainItSaidTargetWord(locale)
                  : '${score!.total}',
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: score!.saidTargetWord ? 14 : 22,
                fontWeight: FontWeight.w900,
                color: feedbackColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              exampleDescriptionEn,
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color:
                    isCorrect ? AppColors.accentGreen : AppColors.scoreOrange,
                height: 1.3,
              ),
            ),
          ] else ...[
            Text(
              ContentLocaleResolver.explainItExplainWithoutWord(
                targetEn,
                locale,
              ),
              textAlign: TextAlign.center,
              style: textStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
                height: 1.35,
              ),
            ),
            if (hintVisible) ...[
              const SizedBox(height: 16),
              Text(
                ContentLocaleResolver.explainItHintText(locale),
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                  height: 1.35,
                ),
              ),
            ],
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
    );
  }
}

class _HeardPill extends StatelessWidget {
  const _HeardPill({
    required this.text,
    required this.success,
    this.score,
    this.saidTargetWord = false,
  });

  final String text;
  final bool success;
  final int? score;
  final bool saidTargetWord;

  @override
  Widget build(BuildContext context) {
    final color = success
        ? AppColors.accentGreen
        : saidTargetWord
            ? const Color(0xFFE53935)
            : AppColors.scoreOrange;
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
          if (score != null) ...[
            Text(
              '$score',
              style: AppTheme.latin(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              ' · ',
              style: AppTheme.latin(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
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
    required this.enabled,
    required this.onTap,
  });

  final ContentLocale locale;
  final _TextStyleBuilder textStyle;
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
                    ContentLocaleResolver.explainItAskTip(locale),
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
      ),
    );
  }
}

class _ExplainItScoreDebugPanel extends StatelessWidget {
  const _ExplainItScoreDebugPanel({
    required this.score,
    required this.transcript,
    required this.targetEn,
  });

  final ExplainItScore score;
  final String transcript;
  final String targetEn;

  @override
  Widget build(BuildContext context) {
    final source = score.source ?? 'unknown';
    final isAi = score.usedAi;
    final sourceLabel = isAi
        ? 'Gemini AI'
        : source == 'local_fallback'
            ? 'Local fallback (API failed)'
            : source == 'local_stub' || source == 'mock'
                ? 'Local stub (NOT AI)'
                : source;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF475569)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isAi ? Icons.auto_awesome : Icons.bug_report,
                  size: 16,
                  color:
                      isAi ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
                ),
                const SizedBox(width: 6),
                Text(
                  'Score debug',
                  style: AppTheme.latin(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isAi
                        ? const Color(0xFF065F46)
                        : const Color(0xFF92400E),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    sourceLabel,
                    style: AppTheme.latin(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _debugRow(
                'Total', '${score.total} (pass ≥ ${ExplainItScore.passScore})'),
            _debugRow('Clarity', '${score.clarity}'),
            _debugRow('Useful clues', '${score.usefulClues}'),
            _debugRow('Communication', '${score.communication}'),
            _debugRow('Said target', score.saidTargetWord ? 'YES ✗' : 'no'),
            _debugRow('Target', targetEn),
            if (transcript.trim().isNotEmpty)
              _debugRow('Transcript', transcript.trim()),
            if (score.scoringDetail != null && score.scoringDetail!.isNotEmpty)
              _debugRow('Detail', score.scoringDetail!),
          ],
        ),
      ),
    );
  }

  Widget _debugRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: AppTheme.latin(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTheme.latin(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
