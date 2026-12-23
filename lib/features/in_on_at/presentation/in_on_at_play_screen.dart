import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/reveal_hold.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/minigame_miss_queue.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/spoken_count.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../settings/domain/rate_app.dart';
import '../../tap_mode/tap_answer_board.dart';
import '../../tap_mode/tap_mode.dart';
import '../data/in_on_at_repository.dart';
import '../domain/in_on_at_content.dart';
import '../domain/in_on_at_item.dart';
import '../domain/in_on_at_match.dart';
import 'in_on_at_start.dart';
import 'widgets/in_on_at_triangle.dart';

enum _Status { idle, preparing, listening, evaluating, success, retry, reveal }

/// Say the right preposition: `___ July.` → "in July".
///
/// Flow, timings and hearts follow Say It in English; the card carries the
/// triangle, and only in / on / at is judged ([evaluateInOnAt]).
class InOnAtPlayScreen extends ConsumerStatefulWidget {
  const InOnAtPlayScreen({super.key, required this.topicId});

  final String topicId;

  @override
  ConsumerState<InOnAtPlayScreen> createState() => _InOnAtPlayScreenState();
}

class _InOnAtPlayScreenState extends ConsumerState<InOnAtPlayScreen> {
  static const _correctDelay = Duration(milliseconds: 1850);
  static const _wrongDelay = Duration(milliseconds: 3850);

  final AudioPlayer _sfx = AudioPlayer();
  final List<InOnAtRoundResult> _rounds = [];
  final Set<String> _requeued = {};
  List<InOnAtItem> _items = [];
  int _index = 0;
  int _lives = InOnAtContent.maxLives;
  _Status _status = _Status.idle;
  String? _transcript;
  String? _heardPrep;
  bool _loaded = false;
  bool _finishing = false;
  Timer? _advanceTimer;
  final _revealHold = RevealHold();

  /// The current item was missed once and is being tried again.
  bool _secondTry = false;

  /// What was heard on that miss, until the mic opens again.
  String? _missHeard;
  MicSessionFlow? _micSession;
  int _discoveredBefore = 0;

  // ─── Tap Mode ("ไม่สะดวกพูด"): this node only, starts spoken ─────────
  bool _tapOn = false;
  String _tapBuilt = '';
  int _tapBuiltIndex = -1;
  bool get _tapAllowed => ref.watch(tapModeAvailableProvider);
  bool get _tapMode => _tapAllowed && _tapOn;

  MicSessionFlow get _mic => _micSession ??= miniGameMicFlow(ref);
  InOnAtItem get _current => _items[_index];
  bool get _isLast => _index >= _items.length - 1;
  bool get _busy =>
      _status == _Status.evaluating ||
      _status == _Status.success ||
      _status == _Status.reveal;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      warmUpMiniGameMic(ref);
      unawaited(_load());
    });
  }

  @override
  void dispose() {
    _revealHold.cancel();
    _advanceTimer?.cancel();
    unawaited(_sfx.dispose());
    super.dispose();
  }

  Future<void> _load() async {
    _discoveredBefore = ref
        .read(inOnAtProgressProvider)
        .discoveredCount(widget.topicId);
    final items = await ref
        .read(inOnAtRepositoryProvider)
        .fetchDeal(widget.topicId, count: InOnAtContent.dealCount);
    if (!mounted) return;
    setState(() {
      _items = List<InOnAtItem>.from(items);
      _loaded = true;
    });
    unawaited(
      ref.read(analyticsServiceProvider).log('in_on_at_started', {
        'topic': widget.topicId,
        'count': items.length,
      }),
    );
  }

  // ─── Speech ───────────────────────────────────────────────────────────

  Future<void> _speakWord() =>
      ref.read(ttsServiceProvider).speak(_current.word);

  Future<void> _speakAnswer() => ref
      .read(ttsServiceProvider)
      .speak(
        _current.topic == InOnAtContent.place
            ? _current.filledSentence
            : _current.answerPhrase,
      );

  Future<void> _startListening() async {
    if (_busy || _status == _Status.preparing || _status == _Status.listening) {
      return;
    }
    logMicPressed(ref, 'in_on_at');
    setState(() {
      _status = _Status.preparing;
      _missHeard = null;
      _transcript = null;
    });
    final flow = _mic;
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
      _mic.noteReleaseWhilePreparing();
      return;
    }
    if (_status != _Status.listening) return;
    setState(() => _status = _Status.evaluating);

    try {
      final transcript = await ref
          .read(groqSttServiceProvider)
          .stopAndTranscribe(
            expectedWords: ['in', 'on', 'at', ..._current.word.split(' ')],
            likelyPhrase: _current.answerPhrase,
          );
      if (!mounted) return;
      recordMinigameSpoken(ref, transcript);
      final verdict = evaluateInOnAt(transcript, _current);
      _logAnswer(verdict);
      if (verdict.kind != InOnAtVerdictKind.noPreposition) {
        reportAnswerMode(
          ref.read,
          kind: AnswerKind.inOnAt,
          tapped: false,
          correct: verdict.kind == InOnAtVerdictKind.correct,
          contentId: widget.topicId,
        );
      }
      switch (verdict.kind) {
        case InOnAtVerdictKind.correct:
          _onCorrect(transcript);
        case InOnAtVerdictKind.wrong:
          _onWrong(transcript, verdict.heardPrep);
        case InOnAtVerdictKind.noPreposition:
          setState(() {
            _transcript = 'ไม่ได้ยิน in / on / at ลองพูดอีกครั้ง';
            _status = _Status.retry;
          });
      }
    } on SttException catch (e) {
      if (!mounted) return;
      setState(() {
        _transcript = e.message;
        _status = _Status.retry;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _transcript = 'ไม่ได้ยินเสียง — ลองพูดอีกครั้ง';
        _status = _Status.retry;
      });
    }
  }

  /// in / on / at + the item's word, shuffled (stable per item).
  List<String> _chipsFor(InOnAtItem item) {
    final chips = ['in', 'on', 'at', item.word];
    final seed = item.id.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff);
    for (var i = chips.length - 1; i > 0; i--) {
      final j = (seed + i * 17) % (i + 1);
      final t = chips[i];
      chips[i] = chips[j];
      chips[j] = t;
    }
    return chips;
  }

  void _toggleTapMode() {
    final on = !_tapOn;
    setState(() {
      _tapOn = on;
      if (_status == _Status.retry) {
        _status = _Status.idle;
        _transcript = null;
      }
    });
    unawaited(ref.read(analyticsServiceProvider).log('tap_mode_toggle', {
      'screen': 'in_on_at',
      'on': on ? 'true' : 'false',
    }));
  }

  /// "ตรวจคำตอบ": exact "in July" (no speech fuzziness). A missing word or
  /// wrong order is a free retry; only a wrong preposition costs a heart.
  void _checkTapAnswer() {
    if (_busy || _tapBuiltIndex != _index) return;
    final built = _tapBuilt.trim();
    if (built.isEmpty) return;
    final verdict = evaluateInOnAt(built, _current);
    final exact = tapKey(built) == tapKey(_current.answerPhrase);
    if (verdict.kind == InOnAtVerdictKind.noPreposition ||
        (verdict.kind == InOnAtVerdictKind.correct && !exact)) {
      setState(() {
        _transcript = verdict.kind == InOnAtVerdictKind.noPreposition
            ? 'เลือก in / on / at ด้วยนะ'
            : 'เรียงให้ครบ: in / on / at แล้วตามด้วยคำ';
        _status = _Status.retry;
      });
      return;
    }
    _logAnswer(verdict, tapped: true);
    reportAnswerMode(
      ref.read,
      kind: AnswerKind.inOnAt,
      tapped: true,
      correct: verdict.kind == InOnAtVerdictKind.correct,
      contentId: widget.topicId,
    );
    if (verdict.kind == InOnAtVerdictKind.correct) {
      _onCorrect(built);
    } else {
      _onWrong(built, verdict.heardPrep);
    }
  }

  void _logAnswer(InOnAtVerdict verdict, {bool tapped = false}) {
    unawaited(
      ref.read(analyticsServiceProvider).log('in_on_at_answered', {
        'topic': widget.topicId,
        'item_id': _current.id,
        'answer': _current.answer,
        'heard_prep': verdict.heardPrep ?? 'none',
        'correct': verdict.kind == InOnAtVerdictKind.correct,
        'trap': _current.trap,
        'level': _current.level,
        'mode': tapped ? 'tap' : 'speak',
      }),
    );
  }

  // ─── Round flow ───────────────────────────────────────────────────────

  void _record({required bool success, String? heardPrep}) {
    // Requeued misses are answered again but only count once.
    if (_rounds.any((r) => r.item.id == _current.id)) return;
    _rounds.add(
      InOnAtRoundResult(item: _current, success: success, heardPrep: heardPrep),
    );
  }

  void _onCorrect(String transcript) {
    _record(success: true);
    setState(() {
      _missHeard = null;
      _transcript = transcript;
      _heardPrep = _current.answer;
      _status = _Status.success;
    });
    unawaited(playCorrectSuccessSfx(_sfx));
    unawaited(_speakAnswer());
    _schedule(_correctDelay, () => _advance());
  }

  void _onWrong(String transcript, String? heardPrep) {
    playWrongWarningHaptic();
    _record(success: false, heardPrep: heardPrep);
    // First miss: try again with no answer shown and no heart lost. The round
    // still counts as missed, so Perfect means right the first time.
    if (!_secondTry) {
      setState(() {
        _secondTry = true;
        _missHeard = transcript;
        _tapBuilt = '';
        _transcript = secondTryMessage(
          english: ContentLocaleResolver.isEnglish(
            ref.read(contentLocaleProvider),
          ),
        );
        _status = _Status.retry;
      });
      return;
    }
    final nextLives = (_lives - 1).clamp(0, InOnAtContent.maxLives);
    if (nextLives > 0) {
      appendMissedItemForRetry(
        items: _items,
        currentIndex: _index,
        alreadyRequeued: _requeued,
        keyOf: (item) => item.id,
      );
    }
    setState(() {
      _lives = nextLives;
      _missHeard = null;
      _transcript = transcript;
      _heardPrep = heardPrep;
      _status = _Status.reveal;
    });
    _advanceTimer?.cancel();
    _revealHold.start(
      speech: _speakAnswer(),
      minimum: _wrongDelay,
      then: () {
        if (!mounted) return;
        if (nextLives <= 0) {
          unawaited(_finish(markComplete: true));
        } else {
          _advance();
        }
      },
    );
  }

  void _schedule(Duration delay, VoidCallback action) {
    _advanceTimer?.cancel();
    _advanceTimer = Timer(delay, () {
      if (mounted) action();
    });
  }

  void _advance() {
    if (_isLast) {
      unawaited(_finish(markComplete: true));
      return;
    }
    setState(() {
      _index += 1;
      _secondTry = false;
      _missHeard = null;
      _tapBuilt = '';
      _transcript = null;
      _heardPrep = null;
      _status = _Status.idle;
    });
  }

  Future<void> _finish({required bool markComplete}) async {
    if (_finishing) return;
    _finishing = true;
    _revealHold.cancel();
    _advanceTimer?.cancel();
    await ref.read(ttsServiceProvider).stop();

    if (!markComplete) {
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(InOnAtRoutes.hub);
      }
      return;
    }

    await ref
        .read(inOnAtProgressProvider.notifier)
        .recordRound(topicId: widget.topicId, rounds: _rounds);
    unawaited(
      ref.read(analyticsServiceProvider).log('in_on_at_completed', {
        'topic': widget.topicId,
        'score': _rounds.where((r) => r.success).length,
        'total': _rounds.length,
        'lives_left': _lives,
        'ended_early': _lives <= 0,
      }),
    );
    if (!mounted) return;
    goFeedbackPromptOrResult(
      context,
      ref,
      prefs: ref.read(sharedPreferencesProvider),
      contentId: widget.topicId,
      resultPath: InOnAtRoutes.result(widget.topicId),
      extra: InOnAtResultArgs(
        topicId: widget.topicId,
        rounds: List<InOnAtRoundResult>.from(_rounds),
        discoveredBefore: _discoveredBefore,
      ),
    );
  }

  // ─── UI ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);

    if (!_loaded) {
      return const Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }
    if (_items.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.creamBackground,
        body: SafeArea(
          child: Center(
            child: TextButton(
              onPressed: () => context.go(InOnAtRoutes.hub),
              child: Text(en ? 'No questions — go back' : 'ไม่มีโจทย์ — กลับ'),
            ),
          ),
        ),
      );
    }

    final item = _current;
    final copy = InOnAtTierCopy.forItem(item);
    final answered = _status == _Status.success || _status == _Status.reveal;
    final step = (_index + 1).clamp(1, InOnAtContent.dealCount);
    final topic = InOnAtContent.topicById(widget.topicId);

    return RevealTapArea(
      hold: _revealHold,
      active: _status == _Status.reveal,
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
                total: InOnAtContent.dealCount,
                lives: _lives,
                onBack: () => unawaited(_finish(markComplete: false)),
              ),
            ),
            _TopicChip(
              label: 'IN · ON · AT · ${(topic?.titleEn ?? '').toUpperCase()}',
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  children: [
                    _PromptCard(
                      english: en,
                      item: item,
                      copy: copy,
                      status: _status,
                      softError: _status == _Status.retry ? _transcript : null,
                      onSpeak: () =>
                          unawaited(answered ? _speakAnswer() : _speakWord()),
                    ),
                    if ((_missHeard ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _HeardPill(text: _missHeard!.trim(), success: false),
                    ],
                    if (answered && (_transcript ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _HeardPill(
                        text: _transcript!.trim(),
                        success: _status == _Status.success,
                      ),
                    ],
                    if (_status == _Status.reveal && _heardPrep != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${_tapOn ? 'คุณเลือก' : 'คุณพูด'} $_heardPrep',
                          style: AppTheme.thai(
                            fontSize: 12,
                            color: AppColors.mutedGray,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_tapMode) ...[
                    TapAnswerBoard(
                      key: ValueKey('in-on-at-tap-$_index-${item.id}-$_secondTry'),
                      chips: _chipsFor(item),
                      enabled: !_busy,
                      onChanged: (text) => setState(() {
                        _tapBuilt = text;
                        _tapBuiltIndex = _index;
                        if (_status == _Status.retry) _status = _Status.idle;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TapModeCheckBar(
                      onCheck: !_busy &&
                              _tapBuiltIndex == _index &&
                              _tapBuilt.trim().isNotEmpty
                          ? _checkTapAnswer
                          : null,
                      onBackToSpeaking: _toggleTapMode,
                    ),
                  ] else ...[
                    TapModeSpeakBar(
                      onTapMode: _tapAllowed ? _toggleTapMode : null,
                      toggleEnabled: !_busy &&
                          _status != _Status.listening &&
                          _status != _Status.preparing,
                      mic: _status == _Status.evaluating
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
                        isPreparing: _status == _Status.preparing,
                        isListening: _status == _Status.listening,
                      ),
                      enabled: !_busy,
                      onLongPressStart: () => unawaited(_startListening()),
                      onLongPressEnd: () => unawaited(_stopListening()),
                    ),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    switch (_status) {
                      _Status.evaluating => en ? 'Checking...' : 'กำลังตรวจ...',
                      _Status.listening => en ? 'Listening...' : 'กำลังฟัง...',
                      _Status.reveal => tapToContinueLabel(english: en),
                      _ => ContentLocaleResolver.sayItTapToSpeak(locale),
                    },
                    style: AppTheme.thai(
                      fontSize: 15,
                      color: InOnAtColors.navy,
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
    required this.onBack,
  });

  final int step;
  final int total;
  final int lives;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    const side = 80.0;
    return Row(
      children: [
        SizedBox(
          width: side,
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              style: IconButton.styleFrom(
                foregroundColor: InOnAtColors.navy,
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
                  color: InOnAtColors.navy,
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
          width: side,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              for (var i = 0; i < InOnAtContent.maxLives; i++)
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
  const _TopicChip({required this.label});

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
          const Icon(
            Icons.change_history_rounded,
            size: 14,
            color: InOnAtColors.navy,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTheme.latin(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: InOnAtColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  const _PromptCard({
    required this.english,
    required this.item,
    required this.copy,
    required this.status,
    required this.softError,
    required this.onSpeak,
  });

  final bool english;
  final InOnAtItem item;
  final InOnAtTierCopy copy;
  final _Status status;
  final String? softError;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final isCorrect = status == _Status.success;
    final isWrong = status == _Status.reveal;
    final answered = isCorrect || isWrong;
    final isPlace = item.topic == InOnAtContent.place;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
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
              const SizedBox(width: 44),
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isCorrect
                            ? AppColors.accentGreen
                            : isWrong
                            ? InOnAtColors.wrong
                            : AppColors.bananaYellow,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isCorrect
                            ? Icons.check_rounded
                            : isWrong
                            ? Icons.close_rounded
                            : (isPlace
                                  ? Icons.place_rounded
                                  : Icons.schedule_rounded),
                        size: 26,
                        color: answered ? AppColors.white : AppColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      item.prompt,
                      textAlign: TextAlign.center,
                      style: AppTheme.latin(
                        fontSize: isPlace ? 22 : 28,
                        fontWeight: FontWeight.w800,
                        color: InOnAtColors.navy,
                        height: 1.25,
                      ),
                    ),
                    if (item.promptTh.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        item.promptTh,
                        textAlign: TextAlign.center,
                        style: AppTheme.thai(
                          fontSize: isPlace ? 15 : 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedGray,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      answered
                          ? item.answerPhrase.toUpperCase()
                          : (english
                                ? 'Say the phrase with in, on or at'
                                : 'พูดวลีโดยใช้ in, on หรือ at'),
                      textAlign: TextAlign.center,
                      style:
                          (answered || english
                          ? AppTheme.latin
                          : AppTheme.thai)(
                            fontSize: answered ? 18 : 14,
                            fontWeight: FontWeight.w800,
                            color: isCorrect
                                ? InOnAtColors.correct
                                : isWrong
                                ? InOnAtColors.wrong
                                : AppColors.mutedGray,
                          ),
                    ),
                    if (softError != null && softError!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        softError!,
                        textAlign: TextAlign.center,
                        style: AppTheme.thai(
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
                  onPressed: onSpeak,
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.volume_up_rounded, size: 26),
                  color: InOnAtColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InOnAtTriangle(copy: copy, highlight: answered ? item.answer : null),
          if (answered) ...[
            const SizedBox(height: 12),
            Text(
              item.reasonTh,
              textAlign: TextAlign.center,
              style: AppTheme.thai(fontSize: 14, color: AppColors.mutedGray),
            ),
          ],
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
    final color = success ? AppColors.accentGreen : InOnAtColors.wrong;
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
