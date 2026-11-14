import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/app_error_reporter.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/spoken_count.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../../core/widgets/mixed_language_text.dart';
import '../../../domain/entities/entities.dart';
import '../../settings/domain/rate_app.dart';
import '../../speak_challenge/domain/speak_challenge_match.dart';
import '../domain/daily_speak_review.dart';
import '../domain/daily_speak_sentence.dart';

class DailySpeakScreen extends ConsumerStatefulWidget {
  const DailySpeakScreen({super.key});

  @override
  ConsumerState<DailySpeakScreen> createState() => _DailySpeakScreenState();
}

enum _SpeakStatus { idle, preparing, listening, evaluating, reviewed }

class _DailySpeakScreenState extends ConsumerState<DailySpeakScreen> {
  static const _maxSeconds = 30;
  static const _purple = Color(0xFF6B4EFF);

  DailySpeakSentence? _sentence;
  DailySpeakCoachAudio _coachAudio = const DailySpeakCoachAudio();
  bool _loadingSentence = true;
  String? _loadError;
  _SpeakStatus _status = _SpeakStatus.idle;
  int _secondsLeft = _maxSeconds;
  Timer? _countdown;
  Timer? _revealActionTimer;
  String? _error;
  bool _bookmarked = false;

  DailySpeakReview? _review;
  bool _revealAction = false;
  int _ttsRequestId = 0;
  int _listenGen = 0;
  DateTime? _preparingAt;
  MicSessionFlow? _micSession;

  MicSessionFlow get _micFlow => _micSession ??= MicSessionFlow(
        recorder: ref.read(audioRecordingServiceProvider),
        stt: ref.read(groqSttServiceProvider),
        playback: ref.read(audioPlaybackServiceProvider),
      );

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_loadTodaySentence());
      unawaited(ref.read(audioRecordingServiceProvider).warmUp());
    });
  }

  Future<void> _loadTodaySentence() async {
    setState(() {
      _loadingSentence = true;
      _loadError = null;
    });
    try {
      final today = await ref.read(dailySpeakRepositoryProvider).fetchToday();
      if (!mounted) return;
      await syncLocalDailySpeakCount(
        ref.read(sharedPreferencesProvider),
        today.dailySpeakCount,
      );
      setState(() {
        _sentence = today.sentence;
        _coachAudio = today.coachAudio;
        _loadingSentence = false;
      });
    } catch (e) {
      debugPrint('Daily speak today failed: $e');
      if (!mounted) return;
      setState(() {
        _loadingSentence = false;
        _loadError = 'โหลดประโยคไม่สำเร็จ — ลองใหม่อีกครั้ง';
      });
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _revealActionTimer?.cancel();
    _ttsRequestId++;
    unawaited(_container.read(audioPlaybackServiceProvider).stop());
    super.dispose();
  }

  bool get _canRetry {
    final review = _review;
    if (_status != _SpeakStatus.reviewed || review == null) return false;
    // Great → done. Everything else keeps the mic so learner can try again.
    return !review.isGreat;
  }

  bool get _canContinue {
    final review = _review;
    if (_status != _SpeakStatus.reviewed || review == null) return false;
    if (review.isGreat) return true;
    // Almost / rough: continue sits beside the mic (secondary), never replaces it.
    return review.isAlmost || review.isRough;
  }

  bool get _continueIsPrimary {
    final review = _review;
    if (review == null) return false;
    // Full-width primary CTA only when the attempt is already good.
    return review.isGreat;
  }

  HoldToSpeakMicPhase get _micPhase => holdToSpeakPhase(
        isPreparing: _status == _SpeakStatus.preparing,
        isListening: _status == _SpeakStatus.listening,
      );

  bool get _micEnabled =>
      _status != _SpeakStatus.evaluating &&
      (_status != _SpeakStatus.reviewed || _canRetry);

  Future<void> _playSample() async {
    final sentence = _sentence;
    if (sentence == null) return;
    await _speakEnglish(sentence.en);
  }

  Future<void> _playLine(String line) async {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return;
    await _speakWithDevice(trimmed);
  }

  Future<void> _speakWithDevice(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await ref.read(audioPlaybackServiceProvider).playTurn(
          textEn: trimmed,
          ttsModeOverride: TtsMode.device,
        );
  }

  Future<void> _speakEnglish(
    String text, {
    bool preferThaiDeviceVoice = false,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await ref.read(audioPlaybackServiceProvider).playTurn(
          textEn: trimmed,
          preferThaiDeviceVoice: preferThaiDeviceVoice,
          ttsModeOverride: TtsMode.device,
        );
  }

  /// Read coach tip (Thai), then model English line(s).
  /// Rough: auto-play only the first chunk; rest are tap-to-listen chips.
  Future<void> _playCoachingAudio(DailySpeakReview review) async {
    final requestId = ++_ttsRequestId;
    final playback = ref.read(audioPlaybackServiceProvider);

    final tip = _thaiTipForTts(review.bodyTh);
    final cachedUrl = switch (review.caseType) {
      DailySpeakReviewCase.great => _coachAudio.great,
      DailySpeakReviewCase.almost => _coachAudio.almost,
      DailySpeakReviewCase.rough => _coachAudio.rough,
      DailySpeakReviewCase.unclear => null,
    };
    if (tip.isNotEmpty) {
      if (!mounted || requestId != _ttsRequestId) return;
      if (_status != _SpeakStatus.reviewed) return;
      if (cachedUrl != null && cachedUrl.isNotEmpty) {
        await playback.playTurn(textEn: tip, audioUrl: cachedUrl);
      } else {
        await playback.playTurn(
          textEn: tip,
          preferThaiDeviceVoice: true,
          ttsModeOverride: TtsMode.device,
        );
      }
    }

    final linesToAutoPlay = review.isRough
        ? review.listenLines.take(1).toList()
        : review.listenLines;

    for (final line in linesToAutoPlay) {
      if (!mounted || requestId != _ttsRequestId) return;
      if (_status != _SpeakStatus.reviewed) return;
      await Future<void>.delayed(const Duration(milliseconds: 320));
      if (!mounted || requestId != _ttsRequestId) return;
      await playback.playTurn(
        textEn: line,
        ttsModeOverride: TtsMode.device,
      );
    }
  }

  /// Keep short English tokens (e.g. “just”) but drop a full quoted target line.
  String _thaiTipForTts(String body) {
    var text = body.trim().replaceAll('\n', ' ');
    // Remove long quoted English sentences (4+ words) — those play via chips.
    text = text.replaceAllMapped(
      RegExp(r'[“"]([^”"]+)[”"]'),
      (m) {
        final inner = m.group(1)?.trim() ?? '';
        final words = inner.split(RegExp(r'\s+'));
        final isMostlyEnglish =
            RegExp(r"^[A-Za-z0-9\s'’,.!?-]+$").hasMatch(inner);
        if (isMostlyEnglish && words.length >= 4) return '';
        return m.group(0)!;
      },
    );
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  void _startCountdown() {
    _countdown?.cancel();
    setState(() => _secondsLeft = _maxSeconds);
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        unawaited(_stopListening());
        return;
      }
      setState(() => _secondsLeft -= 1);
    });
  }

  void _scheduleRevealAction() {
    _revealActionTimer?.cancel();
    setState(() => _revealAction = false);
    _revealActionTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted || _status != _SpeakStatus.reviewed) return;
      setState(() => _revealAction = true);
    });
  }

  Future<void> _startListening() async {
    final sentence = _sentence;
    if (sentence == null) return;
    final stuckPreparing = _status == _SpeakStatus.preparing &&
        _preparingAt != null &&
        DateTime.now().difference(_preparingAt!) > const Duration(seconds: 2);
    if ((_status == _SpeakStatus.preparing && !stuckPreparing) ||
        _status == _SpeakStatus.listening ||
        _status == _SpeakStatus.evaluating) {
      return;
    }
    logMicPressed(ref, 'daily_speak');
    if (_status == _SpeakStatus.reviewed && !_canRetry) return;

    final gen = ++_listenGen;
    _ttsRequestId++;
    setState(() {
      _status = _SpeakStatus.preparing;
      _preparingAt = DateTime.now();
      _error = null;
      _revealAction = false;
    });

    final flow = _micFlow;
    try {
      final ok = await flow
          .begin(
            stopPlaybackFirst: true,
            onPhaseChanged: (phase) {
              if (!mounted || gen != _listenGen) return;
              setState(() {
                switch (phase) {
                  case MicSessionPhase.listening:
                    _status = _SpeakStatus.listening;
                    _preparingAt = null;
                  case MicSessionPhase.idle:
                    _status = _review != null
                        ? _SpeakStatus.reviewed
                        : _SpeakStatus.idle;
                    _secondsLeft = _maxSeconds;
                    _revealAction = _review != null;
                    _preparingAt = null;
                  case MicSessionPhase.preparing:
                    break;
                }
              });
              if (phase == MicSessionPhase.listening) {
                _startCountdown();
              }
            },
          )
          .timeout(const Duration(seconds: 4), onTimeout: () => false);
      if (gen != _listenGen || !mounted) return;
      if (!ok) {
        _countdown?.cancel();
        const message = 'เปิดไมค์ไม่สำเร็จ — ลองอีกครั้ง';
        AppErrorReporter.shown('daily_speak_mic', message: message);
        setState(() {
          _status = _review != null ? _SpeakStatus.reviewed : _SpeakStatus.idle;
          _secondsLeft = _maxSeconds;
          _error = message;
          _revealAction = _review != null;
          _preparingAt = null;
        });
        return;
      }
      if (flow.consumeReleasePending()) {
        await _stopListening();
      }
    } catch (_) {
      if (gen != _listenGen) return;
      _countdown?.cancel();
      if (mounted) {
        const message = 'เปิดไมค์ไม่สำเร็จ — ลองอีกครั้ง';
        AppErrorReporter.shown('daily_speak_mic', message: message);
        setState(() {
          _status = _review != null ? _SpeakStatus.reviewed : _SpeakStatus.idle;
          _secondsLeft = _maxSeconds;
          _error = message;
          _revealAction = _review != null;
          _preparingAt = null;
        });
      }
    }
  }

  Future<void> _stopListening() async {
    final sentence = _sentence;
    if (sentence == null) return;
    if (_status == _SpeakStatus.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _SpeakStatus.listening) return;
    _countdown?.cancel();
    setState(() => _status = _SpeakStatus.evaluating);

    try {
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
                prompt: GroqSttService.minimalSentencePrompt(sentence.en),
                likelyPhrase: sentence.en,
              );
      if (!mounted) return;
      if (transcript.trim().isEmpty) {
        _ignoreEmptyHold();
        return;
      }
      recordMinigameSpoken(ref, transcript);
      _applyReview(
        analyzeDailySpeakAttempt(
          transcript: transcript.trim(),
          targetEn: sentence.en,
          tier: evaluateSpeakChallengeAnswer(
            transcript.trim(),
            sentence.en,
            promptTh: sentence.th,
          ),
        ),
      );
    } on SttException catch (error) {
      if (!mounted) return;
      if (error.kind == 'no_speech') {
        _ignoreEmptyHold();
        return;
      }
      _applyReview(
        analyzeDailySpeakAttempt(
          transcript: '',
          targetEn: sentence.en,
          tier: SpeakChallengeAnswerTier.retry,
          sttFailed: true,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      _applyReview(
        analyzeDailySpeakAttempt(
          transcript: '',
          targetEn: sentence.en,
          tier: SpeakChallengeAnswerTier.retry,
          sttFailed: true,
        ),
      );
    }
  }

  void _applyReview(DailySpeakReview review) {
    setState(() {
      _review = review;
      _status = _SpeakStatus.reviewed;
      _secondsLeft = _maxSeconds;
      _error = null;
      _revealAction = false;
      _preparingAt = null;
    });
    _scheduleRevealAction();
    if (review.isGreat) {
      unawaited(ref.read(audioPlaybackServiceProvider).playSuccessSfx());
    }
    if (!review.isUnclear) {
      unawaited(_playCoachingAudio(review));
    }
  }

  void _ignoreEmptyHold() {
    _countdown?.cancel();
    if (!mounted) return;
    setState(() {
      _status = _review != null ? _SpeakStatus.reviewed : _SpeakStatus.idle;
      _secondsLeft = _maxSeconds;
      _error = null;
      _preparingAt = null;
      _revealAction = _review != null;
    });
  }

  void _continueToResult() {
    final sentence = _sentence;
    if (sentence == null) return;
    final review = _review;
    final transcript = review?.transcript.trim() ?? '';
    final tier = review?.tier ?? SpeakChallengeAnswerTier.retry;
    final feedback =
        review == null ? null : '${review.titleTh} ${review.bodyTh}'.trim();
    goFeedbackPromptOrResult(
      context,
      ref,
      prefs: ref.read(sharedPreferencesProvider),
      contentId: 'daily_speak',
      resultPath: '/daily-speak/result',
      extra: DailySpeakResultArgs(
        sentence: sentence,
        transcript: transcript,
        tier: tier,
        aiFeedback: feedback,
      ),
    );
  }

  void _toggleBookmark() {
    setState(() => _bookmarked = !_bookmarked);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _bookmarked ? 'บันทึกประโยคนี้แล้ว' : 'ยกเลิกการบันทึก',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _leaveWithoutCompleting() async {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/train');
    }
  }

  String get _helperText {
    if (_status == _SpeakStatus.preparing) return 'เตรียมไมค์…';
    if (_status == _SpeakStatus.listening) return 'กำลังฟัง…';
    if (_status == _SpeakStatus.evaluating) return 'กำลังฟัง…';
    if (_canRetry && _revealAction) return 'ลองพูดอีกครั้ง';
    return 'กดค้างเพื่อพูด';
  }

  @override
  Widget build(BuildContext context) {
    final streakDays = ref.watch(streakProvider).valueOrNull ?? 0;
    final sentence = _sentence;
    if (_loadingSentence || sentence == null) {
      return Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(
              child: Image(
                image: AssetImage('assets/images/daily_speak_bg.webp'),
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
            SafeArea(
              child: Center(
                child: _loadError == null
                    ? const CircularProgressIndicator(color: _purple)
                    : Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _loadError!,
                              textAlign: TextAlign.center,
                              style: AppTheme.thai(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.charcoal,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            FilledButton(
                              onPressed: _loadTodaySentence,
                              style: FilledButton.styleFrom(
                                backgroundColor: _purple,
                              ),
                              child: Text(
                                'ลองใหม่',
                                style: AppTheme.thai(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      );
    }

    final review = _review;
    final showActions = _status == _SpeakStatus.reviewed && _revealAction;
    final showContinue = showActions && _canContinue;
    final showMic =
        _status != _SpeakStatus.reviewed ? true : (showActions && _canRetry);
    final continuePrimary = showContinue && _continueIsPrimary;
    final continueSecondary = showContinue && !_continueIsPrimary;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(
            child: Image(
              image: AssetImage('assets/images/daily_speak_bg.webp'),
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20,
                        ),
                        color: AppColors.charcoal,
                        onPressed: () => unawaited(_leaveWithoutCompleting()),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _toggleBookmark,
                        icon: Icon(
                          _bookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: _purple,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight -
                              AppSpacing.sm -
                              AppSpacing.md,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _HeroHeader(),
                            const SizedBox(height: AppSpacing.md),
                            _PromptCard(
                              sentence: sentence,
                              onListen: _playSample,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _UserSpeakBubble(
                              status: _status,
                              review: review,
                            ),
                            if (review != null &&
                                _status == _SpeakStatus.reviewed) ...[
                              const SizedBox(height: AppSpacing.md),
                              _CoachingCard(
                                review: review,
                                reading: sentence.reading,
                                loading: false,
                                onPlayLine: _playLine,
                              ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: AppTheme.thai(
                                  fontSize: 13,
                                  color: AppColors.listeningRed,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: _StreakStrip(streakDays: streakDays),
              ),
              _BottomActionPanel(
                showContinuePrimary: continuePrimary,
                showContinueSecondary: continueSecondary,
                showMic: showMic && !continuePrimary,
                micPhase: _micPhase,
                micEnabled: _micEnabled,
                evaluating: _status == _SpeakStatus.evaluating,
                helperText: _helperText,
                onContinue: _continueToResult,
                onMicStart: () => unawaited(_startListening()),
                onMicEnd: () => unawaited(_stopListening()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  static const _navy = Color(0xFF2A2A6A);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.mic,
              size: 28,
              color: _navy,
            ),
            const SizedBox(width: 10),
            Text(
              'Speak Today',
              style: AppTheme.latin(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: _navy,
                height: 1.15,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'ฝึกพูดวันละประโยค เพื่อเรียกความมั่นใจ',
          textAlign: TextAlign.center,
          style: AppTheme.thai(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.mutedGray,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({
    required this.sentence,
    required this.onListen,
  });

  final DailySpeakSentence sentence;
  final VoidCallback onListen;

  static const _navy = Color(0xFF2A2A6A);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            sentence.en,
            textAlign: TextAlign.center,
            style: AppTheme.latin(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _navy,
              height: 1.3,
            ),
          ),
          if (sentence.reading != null &&
              sentence.reading!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              sentence.reading!,
              textAlign: TextAlign.center,
              style: AppTheme.thai(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.accentGreen,
                fontStyle: FontStyle.italic,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            sentence.th,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedGray,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: _ListenSampleButton(onTap: onListen),
          ),
          if (sentence.useWhen != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text('💡', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      sentence.useWhen!,
                      style: AppTheme.thai(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CoachingCard extends StatelessWidget {
  const _CoachingCard({
    required this.review,
    required this.loading,
    required this.onPlayLine,
    this.reading,
  });

  final DailySpeakReview review;
  final bool loading;
  final Future<void> Function(String line) onPlayLine;
  final String? reading;

  static const _purple = Color(0xFF6B4EFF);

  @override
  Widget build(BuildContext context) {
    final readingText = reading?.trim() ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3EFFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.titleTh,
                  style: AppTheme.thai(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              if (loading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _purple,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            review.bodyTh,
            style: AppTheme.thai(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.charcoal,
              height: 1.4,
            ),
          ),
          if (review.listenLines.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final line in review.listenLines) ...[
              Material(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => unawaited(onPlayLine(line)),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.volume_up_rounded,
                            size: 18,
                            color: _purple,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line,
                                style: AppTheme.latin(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _purple,
                                  height: 1.3,
                                ),
                              ),
                              if (readingText.isNotEmpty &&
                                  review.listenLines.length == 1) ...[
                                const SizedBox(height: 4),
                                Text(
                                  readingText,
                                  style: AppTheme.thai(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.accentGreen,
                                    fontStyle: FontStyle.italic,
                                    height: 1.3,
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
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _ListenSampleButton extends StatelessWidget {
  const _ListenSampleButton({required this.onTap});

  final VoidCallback onTap;

  static const _purple = Color(0xFF6B4EFF);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF0E8FF),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.volume_up_rounded, color: _purple, size: 14),
              const SizedBox(width: 4),
              Text(
                'ฟังตัวอย่าง',
                style: AppTheme.thai(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _purple,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// User slot bubble — same visual language as chat session user bubbles.
class _UserSpeakBubble extends StatelessWidget {
  const _UserSpeakBubble({
    required this.status,
    required this.review,
  });

  final _SpeakStatus status;
  final DailySpeakReview? review;

  @override
  Widget build(BuildContext context) {
    if (status == _SpeakStatus.reviewed && review != null) {
      if (review!.isUnclear || review!.transcript.isEmpty) {
        return _UserSpeakBubbleShell(
          backgroundColor: AppColors.chatHoldToSpeakBubble,
          borderColor: AppColors.accentGreen.withValues(alpha: 0.30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🎙️ คุณพูดว่า',
                style: AppTheme.thai(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mutedGray,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '— ยังจับเสียงไม่ชัด —',
                style: AppTheme.thai(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedGray,
                ),
              ),
            ],
          ),
        );
      }

      return _UserSpeakBubbleShell(
        backgroundColor: AppColors.chatUserBubble,
        child: _UserTranscriptContent(text: review!.transcript),
      );
    }

    return switch (status) {
      _SpeakStatus.idle => _UserSpeakBubbleShell(
          backgroundColor: AppColors.chatHoldToSpeakBubble,
          borderColor: AppColors.accentGreen.withValues(alpha: 0.30),
          child: const _HoldToSpeakContent(),
        ),
      _SpeakStatus.preparing => const _UserSpeakBubbleShell(
          backgroundColor: AppColors.chatUserBubble,
          child: _UserListeningContent(
            label: 'เตรียมไมค์…',
          ),
        ),
      _SpeakStatus.listening => const _UserSpeakBubbleShell(
          backgroundColor: AppColors.chatUserBubble,
          child: _UserListeningContent(
            label: 'กำลังฟังคุณพูด...',
          ),
        ),
      _SpeakStatus.evaluating => const _UserSpeakBubbleShell(
          backgroundColor: AppColors.chatUserBubble,
          child: _UserListeningContent(
            label: 'กำลังวิเคราะห์สิ่งที่คุณพูด...',
          ),
        ),
      _SpeakStatus.reviewed => _UserSpeakBubbleShell(
          backgroundColor: AppColors.chatHoldToSpeakBubble,
          borderColor: AppColors.accentGreen.withValues(alpha: 0.30),
          child: const _HoldToSpeakContent(),
        ),
    };
  }
}

class _UserSpeakBubbleShell extends StatelessWidget {
  const _UserSpeakBubbleShell({
    required this.backgroundColor,
    required this.child,
    this.borderColor,
  });

  final Color backgroundColor;
  final Color? borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _HoldToSpeakContent extends StatelessWidget {
  const _HoldToSpeakContent();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(
          Icons.mic_none_rounded,
          size: 22,
          color: AppColors.accentGreen,
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            'แตะปุ่มไมค์ค้างไว้เพื่อพูด',
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoal,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Icon(
          Icons.graphic_eq,
          size: 22,
          color: AppColors.accentGreen.withValues(alpha: 0.55),
        ),
      ],
    );
  }
}

class _UserListeningContent extends StatelessWidget {
  const _UserListeningContent({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.thai(
            fontSize: 17,
            fontWeight: FontWeight.w500,
            color: AppColors.mutedGray.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const _LoadingDots(),
      ],
    );
  }
}

class _UserTranscriptContent extends StatelessWidget {
  const _UserTranscriptContent({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '🎙️ คุณพูดว่า',
          style: AppTheme.thai(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.mutedGray,
          ),
        ),
        const SizedBox(height: 6),
        MixedLanguageText(
          text: '“$text”',
          style: AppTheme.content(
            text: text,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.charcoal,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _LoadingDots extends StatefulWidget {
  const _LoadingDots();

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final t = (_controller.value + index * 0.2) % 1.0;
            final opacity =
                0.35 + (0.65 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0));
            return Padding(
              padding: EdgeInsets.only(right: index < 2 ? 6 : 0),
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.accentGreen,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

class _BottomActionPanel extends StatelessWidget {
  const _BottomActionPanel({
    required this.showContinuePrimary,
    required this.showContinueSecondary,
    required this.showMic,
    required this.micPhase,
    required this.micEnabled,
    required this.evaluating,
    required this.helperText,
    required this.onContinue,
    required this.onMicStart,
    required this.onMicEnd,
  });

  final bool showContinuePrimary;
  final bool showContinueSecondary;
  final bool showMic;
  final HoldToSpeakMicPhase micPhase;
  final bool micEnabled;
  final bool evaluating;
  final String helperText;
  final VoidCallback onContinue;
  final VoidCallback onMicStart;
  final VoidCallback onMicEnd;

  static const _navy = Color(0xFF2A2A6A);
  static const _purple = Color(0xFF6B4EFF);

  Widget _micControl() {
    if (evaluating) {
      return const SizedBox(
        width: 84,
        height: 84,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _purple,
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
      );
    }
    return HoldToSpeakMicButton(
      size: 84,
      idleColor: _purple,
      phase: micPhase,
      enabled: micEnabled,
      onLongPressStart: onMicStart,
      onLongPressEnd: onMicEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: showContinuePrimary
              ? SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: onContinue,
                    style: FilledButton.styleFrom(
                      backgroundColor: _purple,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      'ไปต่อ',
                      style: AppTheme.thai(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showMic && showContinueSecondary)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Expanded(child: SizedBox.shrink()),
                          _micControl(),
                          Expanded(
                            child: Center(
                              child: TextButton(
                                onPressed: onContinue,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                                child: Text(
                                  'ไปต่อ →',
                                  style: AppTheme.thai(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: _purple,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    else if (showMic)
                      _micControl()
                    else if (showContinueSecondary)
                      Center(
                        child: TextButton(
                          onPressed: onContinue,
                          child: Text(
                            'ไปต่อ →',
                            style: AppTheme.thai(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _purple,
                            ),
                          ),
                        ),
                      ),
                    if (showMic) const SizedBox(height: 6),
                    if (showMic)
                      Text(
                        helperText,
                        style: AppTheme.thai(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _navy,
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _StreakStrip extends StatelessWidget {
  const _StreakStrip({required this.streakDays});

  final int streakDays;

  static const _navy = Color(0xFF2A2A6A);
  static const _slotCount = 7;

  @override
  Widget build(BuildContext context) {
    final days = math.max(streakDays, 0);
    final filled = math.min(days, _slotCount);
    final title = days <= 0 ? 'เริ่ม streak วันนี้เลย!' : '$days วันต่อเนื่อง';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 0, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('🔥', style: AppTheme.emoji(18)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: AppTheme.thai(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _WeekProgressTrack(
                    filledCount: filled,
                    slotCount: _slotCount,
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(10, 8, 8, 8),
            child: _LuckyBoxDay(),
          ),
        ],
      ),
    );
  }
}

class _WeekProgressTrack extends StatelessWidget {
  const _WeekProgressTrack({
    required this.filledCount,
    this.slotCount = 7,
  });

  final int filledCount;
  final int slotCount;

  static const _circleSize = 20.0;
  static const _haloSize = 28.0;
  static const _yellow = Color(0xFFFFC107);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final slotWidth = constraints.maxWidth / slotCount;
        final trackHeight = _haloSize;

        return SizedBox(
          height: trackHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < slotCount - 1; i++)
                Positioned(
                  left: slotWidth * i + slotWidth / 2 + _circleSize / 2,
                  top: (trackHeight - 2) / 2,
                  width: math.max(slotWidth - _circleSize, 0),
                  height: 2,
                  child: ColoredBox(
                    color:
                        i + 1 < filledCount ? _yellow : const Color(0xFFD0D0D0),
                  ),
                ),
              for (var i = 0; i < slotCount; i++)
                Positioned(
                  left: slotWidth * i + (slotWidth - _circleSize) / 2,
                  top: (trackHeight - _circleSize) / 2,
                  width: _circleSize,
                  height: _circleSize,
                  child: _DayCircle(
                    dayNumber: i + 1,
                    filled: i < filledCount,
                    emphasized: false,
                    size: _circleSize,
                    haloSize: _haloSize,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DayCircle extends StatelessWidget {
  const _DayCircle({
    required this.dayNumber,
    required this.filled,
    this.emphasized = false,
    this.size = 20,
    this.haloSize = 28,
  });

  final int dayNumber;
  final bool filled;
  final bool emphasized;
  final double size;
  final double haloSize;

  static const _yellow = Color(0xFFFFC107);
  static const _purple = Color(0xFF6B4EFF);
  static const _checkBrown = Color(0xFF5D4037);
  static const _halo = Color(0xFFE8E0FF);

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return Container(
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: _yellow,
        ),
        child: const CustomPaint(
          size: Size(10, 10),
          painter: _ThickCheckPainter(color: _checkBrown, strokeWidth: 2.2),
        ),
      );
    }

    if (emphasized) {
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned(
              left: (size - haloSize) / 2,
              top: (size - haloSize) / 2,
              width: haloSize,
              height: haloSize,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _halo,
                ),
              ),
            ),
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white,
                border: Border.all(color: _purple, width: 2),
              ),
              child: Text(
                '$dayNumber',
                style: AppTheme.latin(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: _purple,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.white,
        border: Border.all(color: _purple, width: 1.5),
      ),
      child: Text(
        '$dayNumber',
        style: AppTheme.latin(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: _purple,
        ),
      ),
    );
  }
}

class _ThickCheckPainter extends CustomPainter {
  const _ThickCheckPainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.12, size.height * 0.52)
      ..lineTo(size.width * 0.38, size.height * 0.78)
      ..lineTo(size.width * 0.88, size.height * 0.22);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ThickCheckPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
  }
}

class _LuckyBoxDay extends StatelessWidget {
  const _LuckyBoxDay();

  static const _bg = Color(0xFFF3EFFF);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: Image.asset(
              'assets/images/daily_speak/lucky_box_icon.webp',
              width: 58,
              height: 58,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Text(
                '🎁',
                style: TextStyle(fontSize: 40),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Lucky box',
            style: AppTheme.latin(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.mutedGray,
            ),
          ),
        ],
      ),
    );
  }
}
