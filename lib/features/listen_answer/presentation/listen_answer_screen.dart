import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/reveal_hold.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/audio_playback_service.dart' show AudioPlaybackPhase;
import '../../../core/services/gemini_tts_voices.dart';
import '../../../core/services/tts_style_prompt.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/spoken_count.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../../domain/entities/entities.dart'
    show MiniGameRewardResult, TtsMode;
import '../../emoji_speak/domain/emoji_speak_match.dart';
import '../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../../learn/learn_navigation.dart';
import '../../minigames/presentation/minigame_result_view.dart';
import '../../ui_v2/domain/ui_v2_game_result_copy.dart';
import '../../ui_v2/domain/ui_version.dart';
import '../../ui_v2/presentation/ui_v2_game_celebration.dart';
import '../../ui_v2/presentation/ui_v2_game_flow.dart';
import '../../ui_v2/presentation/ui_v2_game_result.dart';
import '../../ui_v2/presentation/ui_v2_game_share.dart';
import '../domain/listen_up_progress.dart';
import 'listen_up_stage.dart';

/// Listen Up: one short clip per question. Story Bites: one clip, three questions.
enum ListenAnswerMode { listenUp, storyBites }

class _Question {
  const _Question({
    required this.audioText,
    required this.prompt,
    required this.answerEn,
    required this.acceptedAnswers,
    required this.hints,
    this.speaker,
    this.promptTh,
  });

  final String audioText;
  final String? speaker;
  final String prompt;

  /// Thai translation shown under an English [prompt].
  final String? promptTh;
  final String answerEn;
  final List<String> acceptedAnswers;
  final List<String> hints;
}

List<String> _strings(Object? raw) => (raw as List<dynamic>? ?? const [])
    .map((e) => e.toString())
    .where((e) => e.trim().isNotEmpty)
    .toList(growable: false);

/// "Capy: Hi! …" → "Hi! …" so TTS does not read the speaker label.
String _spokenScript(String script) =>
    script.replaceFirst(RegExp(r'^[A-Z][\w .]{0,24}:\s+'), '');

const _wrongRed = Color(0xFFE53935);

enum _Status {
  idle,
  preparing,
  listening,
  evaluating,
  correct,
  wrong,
  revealed
}

class ListenAnswerScreen extends ConsumerStatefulWidget {
  const ListenAnswerScreen({
    super.key,
    required this.poolId,
    required this.mode,
  });

  final String poolId;
  final ListenAnswerMode mode;

  @override
  ConsumerState<ListenAnswerScreen> createState() => _ListenAnswerScreenState();
}

class _ListenAnswerScreenState extends ConsumerState<ListenAnswerScreen> {
  static const _maxAttempts = 2;
  static const _correctFeedbackDelay = Duration(milliseconds: 1850);
  static const _revealFeedbackDelay = Duration(milliseconds: 3850);

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _bgmPlayer = AudioPlayer();
  final List<bool> _outcomes = [];
  MiniGameRewardResult? _rewards;
  Timer? _advanceTimer;
  final _revealHold = RevealHold();
  bool _loading = true;
  String? _error;
  String _titleEn = '';
  String _titleTh = '';
  String? _speaker;
  String? _imageUrl;
  List<_Question> _questions = const [];

  int _index = 0;
  int _correct = 0;
  int _hintsUsed = 0;
  int _hintLevel = 0;
  int _attempts = 0;
  bool _listenedOnce = false;
  bool _speaking = false;

  /// Clip still loading (Listen Up stage shows the loading pill, not the wave).
  bool _audioLoading = false;
  bool _finishing = false;
  bool _done = false;
  String? _transcript;
  _Status _status = _Status.idle;
  final Stopwatch _playClock = Stopwatch();
  UiV2GameResultCopy? _v2Copy;
  bool _leaving = false;
  bool _rewardsSettled = false;

  bool _useV2({bool watch = false}) => uiV2GameIntroApplies(
        version: watch
            ? ref.watch(uiVersionProvider)
            : ref.read(uiVersionProvider),
        itemId: widget.poolId,
        kind: _isStory
            ? FoundationNodeType.storyBites
            : FoundationNodeType.listenUp,
        path: uiV2OwningPath(
          widget.poolId,
          foundation: (watch
                  ? ref.watch(foundationV2PathProvider)
                  : ref.read(foundationV2PathProvider))
              .valueOrNull,
          adventure: (watch
                  ? ref.watch(adventureA2PathProvider)
                  : ref.read(adventureA2PathProvider))
              .valueOrNull,
        ),
      );

  MicSessionFlow? _micSession;
  MicSessionFlow get _micFlow => _micSession ??= miniGameMicFlow(ref);

  bool get _isStory => widget.mode == ListenAnswerMode.storyBites;
  _Question get _current => _questions[_index];

  /// `ref` throws inside [dispose]; keep the container for cleanup.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _playClock.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_load());
      warmUpMiniGameMic(ref);
    });
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _revealHold.cancel();
    unawaited(_sfxPlayer.dispose());
    unawaited(_bgmPlayer.dispose());
    unawaited(_container.read(audioPlaybackServiceProvider).stop());
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      if (_isStory) {
        final charged = await _chargeFirstPlay(
          '/mini-games/story-bites/${widget.poolId}/start',
        );
        if (!charged || !mounted) return;
      }
      final path = _isStory
          ? '/mini-games/story-bites/${widget.poolId}/deal'
          : '/mini-games/listen-up/${widget.poolId}/deal';
      final data = (await dio.get<Map<String, dynamic>>(path)).data ?? {};
      final script = data['script'] as String? ?? '';
      final rawItems =
          (_isStory ? data['questions'] : data['items']) as List<dynamic>? ??
              const [];
      final questions = rawItems
          .whereType<Map<String, dynamic>>()
          .map(
            (q) => _Question(
              audioText: _spokenScript(
                _isStory ? script : q['audioText'] as String? ?? '',
              ),
              speaker: q['speaker'] as String?,
              prompt: (_isStory
                      ? q['questionEn']
                      : q['questionEn'] ?? q['questionTh']) as String? ??
                  '',
              promptTh: _isStory || q['questionEn'] == null
                  ? null
                  : q['questionTh'] as String?,
              answerEn: q['answerEn'] as String? ?? '',
              acceptedAnswers: _strings(q['acceptedAnswers']),
              hints: _strings(q['hints']),
            ),
          )
          .where((q) => q.audioText.isNotEmpty && q.answerEn.isNotEmpty)
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _titleEn = data['titleEn'] as String? ?? '';
        _titleTh = data['titleTh'] as String? ?? '';
        _speaker = data['speaker'] as String?;
        _imageUrl = data['imageUrl'] as String?;
        _questions = questions;
        _loading = false;
      });
      if (questions.isNotEmpty) unawaited(_play());
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message ?? e.toString();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  /// Story Bites has no intro, so the first open spends 1 banana here.
  Future<bool> _chargeFirstPlay(String path) async {
    try {
      await ref.read(dioProvider).post<void>(path);
      await ref.refresh(userProfileProvider.future);
      return true;
    } on DioException catch (e) {
      if (!mounted) return false;
      setState(() => _loading = false);
      if (e.response?.statusCode == 400) {
        unawaited(showOutOfBananasSheet(context, cost: 1));
        if (context.canPop()) context.pop();
      } else {
        setState(() => _error = e.message ?? e.toString());
      }
      return false;
    }
  }

  Future<void> _play() async {
    if (_questions.isEmpty) return;
    final playback = ref.read(audioPlaybackServiceProvider);
    await playback.stop();
    if (!mounted) return;
    setState(() {
      _speaking = true;
      _audioLoading = true;
    });
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    try {
      await playback.playTurn(
        textEn: _current.audioText,
        ttsModeOverride: TtsMode.cloudGrpc,
        ttsVoiceOverride: _voiceFor(_isStory ? _speaker : _current.speaker),
        ttsPromptOverride: _promptFor(_isStory ? _speaker : _current.speaker),
        onComplete: finish,
        onTtsError: (_) => finish(),
        onPhaseChanged: (phase) {
          if (!mounted) return;
          final loading = phase == AudioPlaybackPhase.loadingTts;
          if (loading != _audioLoading) setState(() => _audioLoading = loading);
        },
      );
      await done.future.timeout(const Duration(seconds: 30), onTimeout: () {});
    } catch (e) {
      debugPrint('Listen & answer TTS failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _speaking = false;
      _audioLoading = false;
      _listenedOnce = true;
    });
  }

  /// Gemini voice on Cloud TTS per NPC; announcements use John's clear voice.
  static String _voiceFor(String? speaker) {
    switch (speaker) {
      case null:
      case 'Teacher John':
        return GeminiTtsVoices.john;
      case 'Teacher Bee':
        return GeminiTtsVoices.teacherDefault;
      case 'Nina':
      case 'DJ Coco':
        return GeminiTtsVoices.femaleNpc;
    }
    return GeminiTtsVoices.forNamedSpeaker(speaker) ?? GeminiTtsVoices.maleNpc;
  }

  static String? _promptFor(String? speaker) {
    switch (speaker) {
      case 'May':
        return TtsStylePrompt.may;
      case 'Max':
        return TtsStylePrompt.max;
      default:
        return null;
    }
  }

  /// Listen Up hint: one tap reveals the full clip script.
  void _showScript() {
    if (_hintLevel > 0) return;
    setState(() {
      _hintLevel = 1;
      _hintsUsed += 1;
    });
  }

  void _showHint() {
    if (_hintLevel >= _current.hints.length) return;
    setState(() {
      _hintLevel += 1;
      _hintsUsed += 1;
    });
  }

  Future<void> _startListening() async {
    if (_status != _Status.idle && _status != _Status.wrong) return;
    logMicPressed(ref, widget.mode.name);
    unawaited(ref.read(audioPlaybackServiceProvider).stop());
    setState(() {
      _status = _Status.preparing;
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
                _status = _Status.listening;
              case MicSessionPhase.idle:
                if (_status == _Status.listening ||
                    _status == _Status.preparing) {
                  _status = _Status.idle;
                }
              case MicSessionPhase.preparing:
                break;
            }
          });
        },
      );
      if (!ok || !mounted) return;
      if (flow.consumeReleasePending()) await _stopListening();
    } catch (_) {
      if (mounted) setState(() => _status = _Status.idle);
    }
  }

  Future<void> _stopListening() async {
    if (_status == _Status.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _Status.listening) return;
    setState(() => _status = _Status.evaluating);
    try {
      final q = _current;
      final transcript =
          await ref.read(groqSttServiceProvider).stopAndTranscribe(
        expectedWords: {q.answerEn, ...q.acceptedAnswers},
        likelyPhrase: q.answerEn,
      );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);
      final passed = matchesEmojiSpeakAccepted(
        transcript,
        answer: q.answerEn,
        acceptedAnswers: q.acceptedAnswers,
      );
      setState(() {
        _transcript = transcript;
        _attempts += 1;
        if (passed) {
          _correct += 1;
          _status = _Status.correct;
        } else {
          _status =
              _attempts >= _maxAttempts ? _Status.revealed : _Status.wrong;
        }
      });
      if (_status == _Status.correct || _status == _Status.revealed) {
        _outcomes.add(passed);
      }
      if (!_isStory) _giveListenUpFeedback(passed);
    } on SttException catch (e) {
      if (!mounted) return;
      setState(() {
        _transcript = e.message;
        _status = _Status.wrong;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = _Status.wrong);
    }
  }

  /// Say It feedback: success sound / warning haptic, speak the answer, auto-advance.
  void _giveListenUpFeedback(bool passed) {
    if (passed) {
      unawaited(playCorrectSuccessSfx(_sfxPlayer));
    } else {
      playWrongWarningHaptic();
    }
    if (_status == _Status.wrong) return;
    final speech = ref.read(ttsServiceProvider).speak(_current.answerEn);
    final after = _status;
    void done() {
      if (mounted && _status == after) unawaited(_next());
    }

    _advanceTimer?.cancel();
    if (!passed) {
      _revealHold.start(
        speech: speech,
        then: done,
        minimum: _revealFeedbackDelay,
      );
      return;
    }
    unawaited(speech);
    _advanceTimer = Timer(_correctFeedbackDelay, done);
  }

  Future<void> _next() async {
    _advanceTimer?.cancel();
    _revealHold.cancel();
    if (_index + 1 >= _questions.length) {
      await _finish();
      return;
    }
    setState(() {
      _index += 1;
      _attempts = 0;
      _hintLevel = 0;
      _transcript = null;
      _status = _Status.idle;
    });
    if (!_isStory) unawaited(_play());
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    try {
      final rewards = await ref.read(miniGameRepositoryProvider).complete(
            widget.poolId,
            correctCount: _correct,
            totalCount: _questions.length,
            hintsUsed: _hintsUsed,
          );
      if (mounted) setState(() => _rewards = rewards);
      await rememberUiV2GameBadges(ref);
      await refreshLearnPaths(ref);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      debugPrint('Listen & answer complete failed: $e');
    }
    if (mounted) setState(() => _rewardsSettled = true);
    if (!_isStory && _questions.isNotEmpty && _correct == _questions.length) {
      await ref
          .read(listenUpPerfectProvider.notifier)
          .markPerfect(poolId: widget.poolId);
    }
    if (!mounted) return;
    setState(() {
      _finishing = false;
      _done = true;
    });
    if (!_useV2()) unawaited(_playResultBgm());
  }

  Future<void> _playV2DingOnce() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(AssetSource('audio/lesson_result_ding.wav'));
    } catch (e) {
      debugPrint('Listen result ding failed: $e');
    }
  }

  Future<void> _continueV2() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    if (!mounted) return;
    continueAfterUiV2Game(
      context,
      ref,
      contentId: widget.poolId,
      streak: _rewards?.streak,
      nextRoute: learnPathRouteAfter(widget.poolId) ?? '/train',
    );
  }

  Widget _buildV2(ContentLocale locale) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final total = _questions.length;
    final unit = en ? 'questions' : 'ข้อ';
    final copy = _v2Copy ??= takeUiV2GameResultCopy(
      prefs: ref.read(sharedPreferencesProvider),
      tier: uiV2GameTierFor(correct: _correct, total: total),
      locale: locale,
      unit: unit,
    );
    final gameName = _isStory ? 'Story Talk' : 'Listen Up';
    return UiV2GameCelebrationGate(
      celebrate: true,
      locale: locale,
      correct: _correct,
      total: total,
      rewards: uiV2GameCelebrationRewards(_rewards),
      rewardsSettled: _rewardsSettled,
      onResultShown: () => unawaited(_playV2DingOnce()),
      result: Scaffold(
      backgroundColor: const Color(0xFFFFFCF8),
      body: UiV2GameResultBody(
        locale: locale,
        gameName: gameName,
        unit: unit,
        correct: _correct,
        total: total,
        elapsedSec: _playClock.elapsed.inSeconds,
        copy: copy,
        misses: [
          for (var i = 0; i < _questions.length; i++)
            if (!(i < _outcomes.length && _outcomes[i]))
              UiV2GameMiss(
                text: _questions[i].answerEn,
                translation: _questions[i].promptTh ?? _questions[i].prompt,
              ),
        ],
        leaving: _leaving,
        onContinue: _continueV2,
        onReplay: () => context.go(
          _isStory
              ? '/learn/story-bites/${widget.poolId}'
              : '/learn/listen-up/${widget.poolId}/intro',
        ),
        onSpeak: (text) => unawaited(ref.read(ttsServiceProvider).speak(text)),
        onShare: (origin) => unawaited(
          shareUiV2GameResult(
            context: context,
            locale: locale,
            sharePositionOrigin: origin,
            data: UiV2GameShareData(
              copy: copy,
              gameName: gameName,
              correct: _correct,
              total: total,
              english: en,
            ),
          ),
        ),
      ),
    ),
    );
  }

  Future<void> _playResultBgm() async {
    try {
      await _bgmPlayer.setReleaseMode(ReleaseMode.release);
      await _bgmPlayer.play(
        AssetSource('audio/intro_result_bgm.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('Listen & answer result BGM failed: $e');
    }
  }

  void _continueAfterResult() {
    final next = learnPathRouteAfter(widget.poolId);
    if (next != null) {
      goLearnPathRoute(context, next);
      return;
    }
    context.pop();
  }

  Widget _buildResult(bool en) {
    if (_useV2(watch: true)) {
      return _buildV2(ref.watch(contentLocaleProvider));
    }
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final total = _questions.length;
    final perfect = !_isStory &&
        ((total > 0 && _correct == total) ||
            ref.watch(listenUpPerfectProvider).contains(widget.poolId));
    return MinigameResultView(
      theme: MinigameResultTheme.listenUp,
      correct: _correct,
      total: total,
      perfect: perfect,
      textStyle: textStyle,
      subtitle: _correct == total
          ? (en ? 'You got every answer!' : 'ตอบถูกทุกข้อเลย!')
          : (en
              ? 'You got $_correct out of $total'
              : 'ตอบถูก $_correct จาก $total ข้อ'),
      xpEarned: _rewards?.xpEarned ?? 0,
      seedsEarned: _rewards?.seedsEarned ?? 0,
      detailsTitle: en ? 'Your answers' : 'คำตอบของคุณ',
      details: Column(
        children: [
          for (var i = 0; i < _questions.length; i++)
            MinigameResultRow(
              success: i < _outcomes.length && _outcomes[i],
              text: _questions[i].answerEn,
              subtext: _questions[i].promptTh ?? _questions[i].prompt,
            ),
        ],
      ),
      playAgainLabel: en ? 'Play Again' : 'เล่นอีกครั้ง',
      onPlayAgain: () => context.go(
        _isStory
            ? '/learn/story-bites/${widget.poolId}'
            : '/learn/listen-up/${widget.poolId}/intro',
      ),
      primaryLabel: en ? 'Continue Learning' : 'เรียนต่อ',
      onPrimary: _continueAfterResult,
    );
  }

  @override
  Widget build(BuildContext context) {
    final en =
        ContentLocaleResolver.isEnglish(ref.watch(contentLocaleProvider));
    final title = en || _titleTh.isEmpty ? _titleEn : _titleTh;
    final fallbackTitle = _isStory ? 'Story Talk' : 'Listen Up';
    final page = _done
        ? KeyedSubtree(
            key: const ValueKey('listen-result'),
            child: _buildResult(en),
          )
        : !_isStory && !_loading && _error == null && _questions.isNotEmpty
            ? KeyedSubtree(
                key: const ValueKey('listen-play'),
                child:
                    _buildListenUp(en, title.isEmpty ? fallbackTitle : title),
              )
            : KeyedSubtree(
                key: const ValueKey('listen-other'),
                child: _buildListenFallback(en, title, fallbackTitle),
              );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.center,
        children: [
          ...previous,
          if (current != null) current,
        ],
      ),
      transitionBuilder: (child, animation) {
        final incomingResult = child.key == const ValueKey('listen-result');
        if (incomingResult) {
          return FadeTransition(opacity: animation, child: child);
        }
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1).animate(animation),
            child: child,
          ),
        );
      },
      child: page,
    );
  }

  Widget _buildListenFallback(bool en, String title, String fallbackTitle) {
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        title: Text(
          title.isEmpty ? fallbackTitle : title,
          style: AppTheme.thai(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null || _questions.isEmpty
                ? _ErrorView(
                    english: en,
                    onRetry: _load,
                  )
                : _buildQuestion(en),
      ),
    );
  }

  bool get _canSpeak =>
      _listenedOnce &&
      (_status == _Status.idle ||
          _status == _Status.preparing ||
          _status == _Status.listening ||
          _status == _Status.wrong);

  /// Lesson-style layout: scene on top, question + learner bubble, mic below.
  Widget _buildListenUp(bool en, String title) {
    final q = _current;
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final answered = _status == _Status.correct || _status == _Status.revealed;
    return Scaffold(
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
              child: _ListenUpHeader(
                step: _index + 1,
                total: _questions.length,
                onBack: () => context.pop(),
              ),
            ),
            Center(child: _TitleChip(label: title, textStyle: textStyle)),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: [
                    Flexible(
                      flex: 5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.charcoal.withValues(alpha: 0.12),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: ListenUpStage(
                            speaker: q.speaker,
                            speaking: _speaking && !_audioLoading,
                            loading: _audioLoading,
                            english: en,
                            onReplay: _play,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Flexible(
                      flex: 4,
                      child: _ListenUpPanel(
                        children: [
                          _QuestionCard(
                            status: switch (_status) {
                              _Status.correct => true,
                              _Status.wrong || _Status.revealed => false,
                              _ => null,
                            },
                            prompt: q.prompt,
                            promptTh: q.promptTh,
                            answer: answered ? q.answerEn : null,
                            note: _status == _Status.wrong
                                ? (en
                                    ? 'Not quite — play again and try.'
                                    : 'ยังไม่ใช่ ฟังอีกครั้งแล้วลองใหม่')
                                : null,
                            script: _hintLevel > 0 && !answered
                                ? q.audioText
                                : null,
                            textStyle: textStyle,
                            onSpeakAnswer: answered
                                ? () => unawaited(
                                      ref
                                          .read(ttsServiceProvider)
                                          .speak(q.answerEn),
                                    )
                                : null,
                          ),
                          if ((_status == _Status.correct ||
                                  _status == _Status.wrong ||
                                  _status == _Status.revealed) &&
                              (_transcript ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            Center(
                              child: _HeardPill(
                                text: _transcript!.trim(),
                                success: _status == _Status.correct,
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
            Container(
              color: AppColors.creamBackground,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_status != _Status.correct &&
                      _status != _Status.revealed) ...[
                    _HintPill(
                      label: ContentLocaleResolver.sayItAskHint(
                        ref.watch(contentLocaleProvider),
                      ),
                      textStyle: textStyle,
                      enabled: _listenedOnce &&
                          _hintLevel == 0 &&
                          (_status == _Status.idle || _status == _Status.wrong),
                      onTap: _showScript,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (_status == _Status.evaluating)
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
                        isPreparing: _status == _Status.preparing,
                        isListening: _status == _Status.listening,
                      ),
                      enabled: _canSpeak,
                      onLongPressStart: () => unawaited(_startListening()),
                      onLongPressEnd: () => unawaited(_stopListening()),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    _status == _Status.evaluating
                        ? (en ? 'Checking...' : 'กำลังตรวจ...')
                        : _status == _Status.listening
                            ? (en ? 'Listening...' : 'กำลังฟัง...')
                            : !_listenedOnce
                                ? (en ? 'Listen first' : 'ฟังเสียงก่อนนะ')
                                : ContentLocaleResolver.sayItTapToSpeak(
                                    ref.watch(contentLocaleProvider),
                                  ),
                    style: textStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: _ListenUpHeader._navy,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestion(bool en) {
    final q = _current;
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final canSpeak = _canSpeak;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          '${_index + 1}/${_questions.length}',
          style: AppTheme.latin(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        _ListenCard(
          speaker: _speaker,
          imageUrl: _imageUrl,
          speaking: _speaking,
          english: en,
          onPlay: _speaking ? null : _play,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          q.prompt,
          textAlign: TextAlign.center,
          style: (_isStory ? AppTheme.latin : AppTheme.thai)(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (_hintLevel > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '💡 ${q.hints[_hintLevel - 1]}',
            textAlign: TextAlign.center,
            style: AppTheme.latin(fontSize: 16, color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (_transcript != null && _transcript!.trim().isNotEmpty)
          Text(
            '“${_transcript!.trim()}”',
            textAlign: TextAlign.center,
            style: AppTheme.latin(fontSize: 15),
          ),
        if (_status == _Status.correct)
          _Feedback(
            ok: true,
            text: en ? 'Correct!' : 'ถูกต้อง!',
            answer: q.answerEn,
          ),
        if (_status == _Status.wrong)
          _Feedback(
            ok: false,
            text: en
                ? 'Not quite — listen again and try.'
                : 'ยังไม่ใช่ ฟังอีกครั้งแล้วลองใหม่',
          ),
        if (_status == _Status.revealed)
          _Feedback(
            ok: false,
            text: en ? 'The answer is:' : 'คำตอบคือ:',
            answer: q.answerEn,
          ),
        const SizedBox(height: AppSpacing.lg),
        if (_status == _Status.correct || _status == _Status.revealed)
          FilledButton(
            onPressed: _finishing ? null : _next,
            child: Text(
              _index + 1 >= _questions.length
                  ? (en ? 'Finish' : 'จบ')
                  : (en ? 'Next' : 'ข้อต่อไป'),
              style: textStyle(fontSize: 16, color: AppColors.white),
            ),
          )
        else ...[
          Center(
            child: HoldToSpeakMicButton(
              size: 84,
              idleColor: AppColors.bananaYellow,
              phase: holdToSpeakPhase(
                isPreparing: _status == _Status.preparing,
                isListening: _status == _Status.listening,
              ),
              enabled: canSpeak,
              onLongPressStart: () => unawaited(_startListening()),
              onLongPressEnd: () => unawaited(_stopListening()),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            !_listenedOnce
                ? (en ? 'Listen first' : 'ฟังก่อนนะ')
                : _status == _Status.evaluating
                    ? (en ? 'Checking...' : 'กำลังตรวจ...')
                    : (en ? 'Hold to answer' : 'กดค้างเพื่อตอบ'),
            textAlign: TextAlign.center,
            style: textStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          if (_hintLevel < q.hints.length)
            TextButton(
              onPressed: _showHint,
              child: Text(
                en ? '💡 Hint' : '💡 ตัวช่วย',
                style: textStyle(fontSize: 15),
              ),
            ),
        ],
      ],
    );
  }
}

/// Cream sheet that overlaps the scene, like the lesson transcript panel.
class _ListenUpPanel extends StatelessWidget {
  const _ListenUpPanel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// Same top bar as Say It (back, step / total, segmented progress), minus lives.
class _ListenUpHeader extends StatelessWidget {
  const _ListenUpHeader({
    required this.step,
    required this.total,
    required this.onBack,
  });

  final int step;
  final int total;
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
        const SizedBox(width: sideWidth),
      ],
    );
  }
}

/// Say It's hint pill without the hints-left badge (Listen Up has one hint).
class _HintPill extends StatelessWidget {
  const _HintPill({
    required this.label,
    required this.textStyle,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) textStyle;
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
                const Text('💡', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: textStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _ListenUpHeader._navy,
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

class _TitleChip extends StatelessWidget {
  const _TitleChip({required this.label, required this.textStyle});

  final String label;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) textStyle;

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
          Text('🎧', style: AppTheme.emoji(14)),
          const SizedBox(width: 6),
          Text(
            label,
            style: textStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _ListenUpHeader._navy,
            ),
          ),
        ],
      ),
    );
  }
}

/// Question card styled like Say It's prompt card: badge, question,
/// yellow divider, then the answer once revealed.
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.status,
    required this.prompt,
    required this.promptTh,
    required this.answer,
    required this.note,
    required this.script,
    required this.textStyle,
    required this.onSpeakAnswer,
  });

  /// true = correct, false = wrong / revealed, null = not answered yet.
  final bool? status;
  final String prompt;
  final String? promptTh;
  final String? answer;
  final String? note;
  final String? script;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final VoidCallback? onSpeakAnswer;

  static const _navy = Color(0xFF1E3A5F);

  @override
  Widget build(BuildContext context) {
    final answerColor = status == true ? AppColors.accentGreen : _wrongRed;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 40),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status != null) ...[
                  _ResultBadge(ok: status!),
                  const SizedBox(height: 12),
                ],
                Text(
                  prompt,
                  textAlign: TextAlign.center,
                  style: (promptTh == null ? AppTheme.thai : AppTheme.latin)(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                    height: 1.3,
                  ),
                ),
                if (promptTh != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    promptTh!,
                    textAlign: TextAlign.center,
                    style: AppTheme.thai(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
                if (answer != null) ...[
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
                    answer!.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: AppTheme.latin(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: answerColor,
                    ),
                  ),
                ],
                if (note != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    note!,
                    textAlign: TextAlign.center,
                    style: textStyle(
                      fontSize: 13,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
                if (script != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '💡 “$script”',
                    textAlign: TextAlign.center,
                    style: AppTheme.latin(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            width: 40,
            height: 40,
            child: onSpeakAnswer == null
                ? null
                : IconButton(
                    onPressed: onSpeakAnswer,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    icon: const Icon(Icons.volume_up_rounded, size: 24),
                    color: _navy,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ListenCard extends StatelessWidget {
  const _ListenCard({
    required this.speaker,
    required this.imageUrl,
    required this.speaking,
    required this.english,
    required this.onPlay,
  });

  final String? speaker;
  final String? imageUrl;
  final bool speaking;
  final bool english;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          if (image != null && image.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.network(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (speaker != null && speaker!.isNotEmpty) ...[
            Text(
              speaker!,
              style: AppTheme.latin(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          IconButton.filled(
            iconSize: 40,
            onPressed: onPlay,
            icon: Icon(
              speaking ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            speaking
                ? (english ? 'Playing…' : 'กำลังเล่น…')
                : (english ? 'Tap to listen again' : 'แตะเพื่อฟังอีกครั้ง'),
            style: (english ? AppTheme.latin : AppTheme.thai)(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.ok, required this.text, this.answer});

  final bool ok;
  final String text;
  final String? answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        children: [
          Text(
            '${ok ? '✅' : '🤔'} $text',
            textAlign: TextAlign.center,
            style: AppTheme.thai(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          if (answer != null)
            Text(
              answer!,
              textAlign: TextAlign.center,
              style: AppTheme.latin(fontSize: 18, fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.english, required this.onRetry});

  final bool english;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            english ? 'Could not load this activity.' : 'โหลดกิจกรรมไม่สำเร็จ',
            style: (english ? AppTheme.latin : AppTheme.thai)(fontSize: 15),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(english ? 'Try again' : 'ลองใหม่'),
          ),
        ],
      ),
    );
  }
}

class _ResultBadge extends StatelessWidget {
  const _ResultBadge({required this.ok});

  final bool ok;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ok ? AppColors.accentGreen : _wrongRed,
        shape: BoxShape.circle,
      ),
      child: Icon(
        ok ? Icons.check_rounded : Icons.close_rounded,
        size: 22,
        color: AppColors.white,
      ),
    );
  }
}

/// What the learner said, as in Say It.
class _HeardPill extends StatelessWidget {
  const _HeardPill({required this.text, required this.success});

  final String text;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.accentGreen : _wrongRed;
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
