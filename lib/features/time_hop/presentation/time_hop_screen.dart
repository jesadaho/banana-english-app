import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/reveal_hold.dart';
import '../../../core/config/content_locale.dart';
import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/spoken_count.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../../../domain/entities/entities.dart' show MiniGameRewardResult;
import '../../minigames/presentation/minigame_result_view.dart';
import '../domain/time_hop_content.dart';

/// Time Hop colours (design: Word Cards top bar, purple = the slot you answer).
abstract final class _C {
  static const bg = Color(0xFFF7F4EF);
  static const ink = Color(0xFF2E2E2E);
  static const muted = Color(0xFF6B6B6B);
  static const purple = Color(0xFF6366F1);
  static const purpleSoft = Color(0xFFEEF0FF);
  static const yellow = Color(0xFFFFD93D);
  static const yellowSoft = Color(0xFFFFF6D6);
  static const green = Color(0xFF66BB6A);
  static const greenSoft = Color(0xFFEAF6EA);
  static const greenInk = Color(0xFF2E7D32);
  static const red = Color(0xFFE53935);
  static const redSoft = Color(0xFFFDECEA);
  static const line = Color(0xFFE6E1D8);
}

enum _Phase { listen, play, done }

enum _Mic { idle, preparing, listening, checking }

class TimeHopScreen extends ConsumerStatefulWidget {
  const TimeHopScreen({super.key});

  @override
  ConsumerState<TimeHopScreen> createState() => _TimeHopScreenState();
}

class _TimeHopScreenState extends ConsumerState<TimeHopScreen> {
  final _rng = math.Random();
  late final List<TimeHopQuestion> _questions = TimeHopContent.deal(_rng);
  final AudioPlayer _song = AudioPlayer();

  /// Correct ding and the result jingle (same assets as the other games).
  final AudioPlayer _sfx = AudioPlayer();

  _Phase _phase = _Phase.listen;
  int _index = 0;

  /// Which time slot of the guided question we are on.
  int _step = 0;
  final Map<TimeHopSlot, String> _answered = {};
  final Map<TimeHopSlot, bool> _slotOk = {};

  // Speak mode.
  _Mic _mic = _Mic.idle;
  MicSessionFlow? _flow;
  String? _heard;
  String? _sttError;
  /// Question list: follows the feedback card so it is never cut off by
  /// the mic panel.
  final ScrollController _qScroll = ScrollController();
  String? _scrolledFeedback;

  int _misses = 0;
  bool? _lastCorrect;
  bool _questionFailed = false;
  final List<bool> _outcomes = [];
  int _correct = 0;

  // Hearts like Say It: a slot revealed after two misses, or with
  // "ขอเฉลย", costs one. Out of hearts ends the game.
  static const _maxLives = 3;
  int _lives = _maxLives;
  int _hintsUsed = 0;

  // Listen step.
  bool _singing = false;

  /// Tapped play, audio not audible yet (buffering the recording).
  bool _songLoading = false;
  int _lyricLine = -1;
  // Transcript-style lyrics (same as clip transcript): TH toggle + follow.
  int _scrolledLine = -1;
  final Map<int, GlobalKey> _lyricKeys = {};
  int _songRun = 0;
  StreamSubscription<Duration>? _songPosSub;
  StreamSubscription<void>? _songDoneSub;

  MiniGameRewardResult? _rewards;
  Timer? _advance;
  final _revealHold = RevealHold();

  TimeHopQuestion get _q => _questions[_index];
  TimeHopSlot get _slot => _q.slots[_step];

  MicSessionFlow get _micFlow => _flow ??= miniGameMicFlow(ref);

  List<TimeHopLyricCue> get _lyrics => TimeHopContent.songLyrics;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(analyticsServiceProvider).log('time_hop_started'));
    // Prime the recorder so the first hold turns red quickly.
    warmUpMiniGameMic(ref);
  }

  @override
  void dispose() {
    _revealHold.cancel();
    _advance?.cancel();
    _qScroll.dispose();
    unawaited(_sfx.dispose());
    _songRun++;
    unawaited(_songPosSub?.cancel());
    unawaited(_songDoneSub?.cancel());
    unawaited(_song.dispose());
    // Don't touch providers here — ref is already disposed.
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Listen step

  int _cueIndexFor(Duration pos) {
    final ms = pos.inMilliseconds;
    var idx = 0;
    for (var i = 0; i < _lyrics.length; i++) {
      if (ms >= _lyrics[i].startMs) idx = i;
    }
    return idx;
  }

  Future<void> _toggleSong() async {
    if (_singing) {
      await _stopSong();
      return;
    }
    final run = ++_songRun;
    setState(() {
      _singing = true;
      _songLoading = true;
      _lyricLine = 0;
    });
    final url = TimeHopContent.songUrl;
    if (url != null) {
      await _songPosSub?.cancel();
      await _songDoneSub?.cancel();
      _songPosSub = _song.onPositionChanged.listen((pos) {
        if (run != _songRun || !mounted) return;
        if (_songLoading && pos > Duration.zero) {
          setState(() => _songLoading = false);
        }
        final idx = _cueIndexFor(pos);
        if (idx != _lyricLine) setState(() => _lyricLine = idx);
      });
      _songDoneSub = _song.onPlayerComplete.listen((_) {
        if (run != _songRun || !mounted) return;
        setState(() {
          _singing = false;
          _songLoading = false;
          _lyricLine = -1;
        });
      });
      try {
        await _song.play(UrlSource(url));
      } catch (_) {
        if (run == _songRun && mounted) {
          setState(() {
            _singing = false;
            _songLoading = false;
            _lyricLine = -1;
          });
        }
      }
    } else {
      // No recording yet: read the chant line by line.
      if (mounted) setState(() => _songLoading = false);
      final tts = ref.read(ttsServiceProvider);
      for (var i = 0; i < _lyrics.length; i++) {
        if (run != _songRun || !mounted) return;
        setState(() => _lyricLine = i);
        final done = Completer<void>();
        await tts.speak(_lyrics[i].en, onComplete: () {
          if (!done.isCompleted) done.complete();
        });
        await done.future.timeout(const Duration(seconds: 8), onTimeout: () {});
      }
      if (run == _songRun && mounted) {
        setState(() {
          _singing = false;
          _lyricLine = -1;
        });
      }
    }
  }

  Future<void> _stopSong() async {
    _songRun++;
    await _songPosSub?.cancel();
    await _songDoneSub?.cancel();
    _songPosSub = null;
    _songDoneSub = null;
    await _song.stop();
    await ref.read(ttsServiceProvider).stop();
    if (mounted) {
      setState(() {
        _singing = false;
        _songLoading = false;
        _lyricLine = -1;
      });
    }
  }

  Future<void> _start() async {
    await _stopSong();
    await _beginPlay();
  }

  Future<void> _beginPlay() async {
    await ref.read(ttsServiceProvider).stop();
    if (!mounted) return;
    setState(() => _phase = _Phase.play);
    _setupQuestion();
  }

  /// "ดูหลัก" during play: the same verb × time table as the song screen.
  void _showTableSheet() {
    unawaited(showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: _C.bg,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => const Padding(
        padding: EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [_TenseTipCard(collapsible: false)],
        ),
      ),
    ));
  }

  // ---------------------------------------------------------------------------
  // Questions

  void _setupQuestion() {
    if (_qScroll.hasClients) _qScroll.jumpTo(0);
    _answered.clear();
    _slotOk.clear();
    _step = 0;
    _misses = 0;
    _questionFailed = false;
    _setupStep();
  }

  void _setupStep() {
    _heard = null;
    _sttError = null;
    _lastCorrect = null;
  }

  void _slotCorrect() {
    // Ding + success haptic, like In · On · At / Listen Up.
    unawaited(playCorrectSuccessSfx(_sfx));
    unawaited(ref
        .read(ttsServiceProvider)
        .speak(_q.verb.answerFor(_slot, _q.subject)));
    setState(() {
      _lastCorrect = true;
      _answered[_slot] = _q.verb.answerFor(_slot, _q.subject);
      _slotOk[_slot] = true;
    });
    _scheduleNext();
  }

  void _revealSlot({bool hint = false}) {
    if (hint) {
      _hintsUsed++;
      // "ขอเฉลย" costs a heart, same as missing twice.
      _lives = (_lives - 1).clamp(0, _maxLives);
    }
    _questionFailed = true;
    final speech = ref
        .read(ttsServiceProvider)
        .speak(_q.verb.answerFor(_slot, _q.subject));
    setState(() {
      _lastCorrect = false;
      _answered[_slot] = _q.verb.answerFor(_slot, _q.subject);
      _slotOk[_slot] = false;
    });
    _advance?.cancel();
    _revealHold.start(speech: speech, then: _next);
  }

  void _scheduleNext() {
    _advance?.cancel();
    _advance = Timer(const Duration(milliseconds: 850), _next);
  }

  void _next() {
    if (!mounted) return;
    if (_lives <= 0) {
      // Out of hearts: this question counts as missed, then results.
      _outcomes.add(false);
      unawaited(_finish());
      return;
    }
    if (_step + 1 < _q.slots.length) {
      setState(() {
        _step++;
        _misses = 0;
        _setupStep();
      });
      return;
    }
    final ok = !_questionFailed;
    _outcomes.add(ok);
    if (ok) _correct++;
    if (_index + 1 >= _questions.length) {
      unawaited(_finish());
      return;
    }
    setState(() {
      _index++;
      _setupQuestion();
    });
  }

  Future<void> _micDown() async {
    if (_mic != _Mic.idle || _answered[_slot] != null) return;
    logMicPressed(ref, 'time_hop');
    setState(() {
      _mic = _Mic.preparing;
      _heard = null;
      _sttError = null;
    });
    final flow = _micFlow;
    try {
      final ok = await flow.begin(onPhaseChanged: (phase) {
        if (!mounted) return;
        setState(() {
          _mic = switch (phase) {
            MicSessionPhase.listening => _Mic.listening,
            MicSessionPhase.preparing => _Mic.preparing,
            MicSessionPhase.idle => _Mic.idle,
          };
        });
      });
      if (!ok || !mounted) return;
      if (flow.consumeReleasePending()) await _micUp();
    } catch (_) {
      if (mounted) {
        setState(() {
          _mic = _Mic.idle;
          _sttError = 'เปิดไมค์ไม่สำเร็จ ลองอีกครั้ง';
        });
      }
    }
  }

  Future<void> _micUp() async {
    if (_mic == _Mic.preparing) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (_mic != _Mic.listening) return;
    setState(() => _mic = _Mic.checking);
    String text = '';
    try {
      text = await ref.read(groqSttServiceProvider).stopAndTranscribe(
            expectedWords: TimeHopContent.expectedWords(_q.verb, _q.subject),
            likelyPhrase: _q.verb.answerFor(_slot, _q.subject),
          );
    } catch (_) {
      if (mounted) {
        setState(() {
          _mic = _Mic.idle;
          _sttError = 'ตรวจเสียงไม่สำเร็จ ลองพูดอีกครั้ง';
        });
      }
      return;
    }
    if (!mounted) return;
    recordMinigameSpoken(ref, text);
    setState(() => _mic = _Mic.idle);
    if (text.trim().isEmpty) {
      setState(() => _sttError = 'ไม่ได้ยินเสียง ลองพูดอีกครั้ง');
      return;
    }
    if (TimeHopContent.matches(text, _q.verb, _slot, _q.subject)) {
      _slotCorrect();
      return;
    }
    playWrongWarningHaptic();
    if (++_misses >= 2) {
      setState(() => _lives = (_lives - 1).clamp(0, _maxLives));
      _revealSlot();
      return;
    }
    setState(() {
      _heard = text.trim();
      _lastCorrect = false;
    });
  }

  Future<void> _finish() async {
    setState(() => _phase = _Phase.done);
    unawaited(_playResultJingle());
    try {
      final rewards = await ref.read(miniGameRepositoryProvider).complete(
            TimeHopContent.gameId,
            correctCount: _correct,
            totalCount: _questions.length,
            hintsUsed: _hintsUsed,
          );
      if (mounted) setState(() => _rewards = rewards);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      debugPrint('Time Hop complete failed: $e');
    }
  }

  /// Result screen music, once (same clip as the Say It / Listen Up results).
  Future<void> _playResultJingle() async {
    try {
      await _stopSong();
      await _sfx.stop();
      await _sfx.setReleaseMode(ReleaseMode.release);
      await _sfx.play(
        AssetSource('audio/intro_result_bgm.mp3'),
        volume: 0.85,
      );
    } catch (e) {
      debugPrint('Time Hop result jingle failed: $e');
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/games');
    }
  }

  // ---------------------------------------------------------------------------
  // UI

  @override
  Widget build(BuildContext context) {
    final en =
        ContentLocaleResolver.isEnglish(ref.watch(contentLocaleProvider));
    if (_phase == _Phase.done) return Scaffold(body: _result(en));
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: Column(
          children: [
            if (_phase == _Phase.play) _topBar(),
            Expanded(
                child: switch (_phase) {
              _Phase.listen => _listen(en),
              _ => _question(en),
            }),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    const navy = Color(0xFF1E3A5F);
    const sideWidth = 72.0;
    final total = _questions.length;
    final step = (_index + 1).clamp(1, total);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          SizedBox(
            width: sideWidth,
            child: Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'ปิด',
                onPressed: _close,
                style: IconButton.styleFrom(
                  foregroundColor: navy,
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
                    color: navy,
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
                                  ? _C.yellow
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
            child: Semantics(
              label: 'หัวใจเหลือ $_lives จาก $_maxLives',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (var i = 0; i < _maxLives; i++)
                    Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 2),
                      child: Icon(
                        Icons.favorite_rounded,
                        size: 22,
                        color: i < _lives
                            ? const Color(0xFFE53935)
                            : const Color(0xFFE0E0E0),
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

  Widget _listen(bool en) {
    // Keep the playing line in view, like the clip transcript.
    if (_lyricLine >= 0 && _lyricLine != _scrolledLine) {
      _scrolledLine = _lyricLine;
      final line = _lyricLine;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _lyricKeys[line]?.currentContext;
        if (ctx != null && mounted) {
          Scrollable.ensureVisible(
            ctx,
            alignment: 0.3,
            duration: const Duration(milliseconds: 250),
          );
        }
      });
    } else if (_lyricLine < 0) {
      _scrolledLine = -1;
    }
    return Column(
      children: [
        // Flush to the top edge like the clip player's video; back button
        // floats on the image.
        Stack(
          children: [
            _SongCard(
            singing: _singing,
            loading: _songLoading,
            onToggle: _toggleSong,
            progress: _lyricLine < 0 ? 0 : (_lyricLine + 1) / _lyrics.length,
          ),
            Positioned(
              top: 8,
              left: 8,
              child: Semantics(
                button: true,
                label: 'กลับ',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _close,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: Color(0xF2FFFFFF),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 6,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chevron_left_rounded,
                      size: 28,
                      color: _C.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 2, bottom: 16),
            itemCount: _lyrics.length + 1,
            itemBuilder: (context, row) {
              // Row 0: the four time-form tips (tap to open examples).
              if (row == 0) {
                // Verb × time table above the lyrics.
                return const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _TenseTipCard(),
                );
              }
              final i = row - 1;
              final now = i == _lyricLine;
              final past = _lyricLine >= 0 && i < _lyricLine;
              return Container(
                key: _lyricKeys.putIfAbsent(i, GlobalKey.new),
                decoration: BoxDecoration(
                  color: now ? const Color(0xFFFCF1C8) : Colors.transparent,
                  border: Border(
                    left: BorderSide(
                      color: now ? _C.yellow : Colors.transparent,
                      width: 4,
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _lyrics[i].en,
                      style: AppTheme.latin(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                        color: now
                            ? const Color(0xFF4A342A)
                            : past
                                ? const Color(0xFF7A6E66)
                                : const Color(0xFF3B2A20),
                      ),
                    ),
                    if (_lyrics[i].th.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _lyrics[i].th,
                          style: AppTheme.thai(
                            fontSize: 14,
                            color: now
                                ? const Color(0xFF8C7A62)
                                : const Color(0xFF8E857C),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        Container(
          color: _C.bg,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _toggleSong,
                  icon: Icon(
                      _singing ? Icons.stop_rounded : Icons.play_arrow_rounded),
                  label: Text(_singing ? 'หยุด' : 'ฟังเพลง',
                      style: AppTheme.thai(
                          fontSize: 15, fontWeight: FontWeight.w800)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _C.ink,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    side: const BorderSide(color: _C.line, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _start,
                  style: FilledButton.styleFrom(
                    backgroundColor: _C.yellow,
                    foregroundColor: _C.ink,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text('เริ่มเลย →',
                      style: AppTheme.thai(
                          fontSize: 15, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _question(bool en) {
    final verb = _q.verb;
    // New feedback (right / wrong / revealed): scroll so the card is fully
    // visible above the mic panel.
    final feedbackKey = _lastCorrect == null
        ? null
        : '$_index:$_step:$_misses:$_lastCorrect:${_answered[_slot] != null}';
    if (feedbackKey != null && feedbackKey != _scrolledFeedback) {
      _scrolledFeedback = feedbackKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_qScroll.hasClients) return;
        unawaited(_qScroll.animateTo(
          _qScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ));
      });
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _qScroll,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: _C.purpleSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'ข้อ ${_index + 1} · ${verb.base}${_q.slots.length > 1 ? ' · ${_step + 1}/3' : ''}',
                    style: AppTheme.thai(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _C.purple),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'อ่านประโยคภาษาไทย แล้วพูดเป็นภาษาอังกฤษ',
                textAlign: TextAlign.center,
                style: AppTheme.thai(fontSize: 14, color: _C.muted),
              ),
              const SizedBox(height: 12),
              Column(
                    children: [
                      _BaseCard(verb: verb, subject: _q.subject),
                      for (final slot in TimeHopSlot.values)
                        _SlotCard(
                          slot: slot,
                          verb: verb,
                          subject: _q.subject,
                          asked: _q.slots.contains(slot),
                          active: _q.slots[_step] == slot &&
                              _answered[slot] == null,
                          answer: _answered[slot],
                          correct: _slotOk[slot] ?? true,
                          number: TimeHopSlot.values.indexOf(slot) + 1,
                          last: slot == TimeHopSlot.values.last,
                        ),
                    ],
                  ),
              if (_lastCorrect != null) ...[
                const SizedBox(height: 4),
                _Feedback(
                  correct: _lastCorrect!,
                  heard: _heard,
                  rule: _slot.ruleTh(verb),
                  revealed: _answered[_slot] != null && _lastCorrect == false,
                ),
              ],
            ],
          ),
        ),
        _speakPanel(),
      ],
    );
  }

  Widget _speakPanel() {
    final locked = _answered[_slot] != null;
    final caption = _mic == _Mic.listening
        ? 'กำลังฟัง…'
        : _mic == _Mic.checking
            ? 'กำลังตรวจ…'
            : _lastCorrect == true
                ? 'ถูกต้อง! กำลังไปต่อ…'
                : locked
                    ? 'เฉลยแล้ว กำลังไปต่อ…'
                    : _sttError ?? 'แตะค้างเพื่อพูด';
    return Container(
      color: _C.bg,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Same layout as Say It: help pills above the mic.
          Visibility(
            visible: !locked,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _HelpPill(
                  emoji: '📖',
                  label: 'ดูหลัก',
                  onTap: _mic != _Mic.idle ? null : _showTableSheet,
                ),
                const SizedBox(width: 10),
                _HelpPill(
                  emoji: '💡',
                  label: 'ขอเฉลย',
                  onTap: locked || _mic != _Mic.idle
                      ? null
                      : () => _revealSlot(hint: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_mic == _Mic.checking)
            const SizedBox(
              width: 84,
              height: 84,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _C.yellow,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(26),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else
            HoldToSpeakMicButton(
              size: 84,
              idleColor: _C.yellow,
              phase: holdToSpeakPhase(
                isPreparing: _mic == _Mic.preparing,
                isListening: _mic == _Mic.listening,
              ),
              enabled: !locked,
              onLongPressStart: () => unawaited(_micDown()),
              onLongPressEnd: () => unawaited(_micUp()),
            ),
          const SizedBox(height: 10),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: AppTheme.thai(
              fontSize: 15,
              color: const Color(0xFF1E3A5F),
            ),
          ),
        ],
      ),
    );
  }

  Widget _result(bool en) {
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final total = _questions.length;
    return MinigameResultView(
      theme: MinigameResultTheme.listenUp,
      correct: _correct,
      total: total,
      perfect: _correct == total,
      textStyle: textStyle,
      subtitle: _correct == total
          ? 'ตอบถูกทุกข้อเลย!'
          : 'ตอบถูก $_correct จาก $total ข้อ',
      xpEarned: _rewards?.xpEarned ?? 0,
      seedsEarned: _rewards?.seedsEarned ?? 0,
      detailsTitle: 'คำตอบของคุณ',
      details: Column(
        children: [
          for (var i = 0; i < _questions.length; i++)
            MinigameResultRow(
              success: i < _outcomes.length && _outcomes[i],
              text: [
                for (final s in _questions[i].slots)
                  '${s.label[0]}${s.label.substring(1).toLowerCase()} ${_questions[i].verb.answerFor(s, _questions[i].subject)}.'
              ].join('  '),
              subtext: [
                for (final s in _questions[i].slots)
                  _questions[i].verb.thaiFor(s, _questions[i].subject)
              ].join(' · '),
            ),
        ],
      ),
      playAgainLabel: 'เล่นอีกครั้ง',
      onPlayAgain: () => context.go('/games/time-hop/intro'),
      primaryLabel: 'กลับไปหน้าเกม',
      onPrimary: () => context.go('/games'),
    );
  }
}

/// Highlighted tip above the lyrics: one table, verbs × time.
class _TenseTipCard extends StatefulWidget {
  const _TenseTipCard({this.collapsible = true});

  /// Tap the header to fold the table away (off in the "ดูหลัก" sheet).
  final bool collapsible;

  @override
  State<_TenseTipCard> createState() => _TenseTipCardState();
}

class _TenseTipCardState extends State<_TenseTipCard> {
  bool _open = false;

  /// Song verbs + one -ed verb, so both kinds of past show.
  static final _verbs = <TimeHopVerb>[
    ...TimeHopContent.songVerbs,
    TimeHopContent.newVerbs.firstWhere((v) => v.base == 'play'),
  ];

  static const _gold = Color(0xFF8A6D00);
  static const _rule = Color(0xFFF0D77A);

  @override
  Widget build(BuildContext context) {
    Widget head(String th, String en) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          child: Column(
            children: [
              Text(th,
                  textAlign: TextAlign.center,
                  style: AppTheme.thai(
                      fontSize: 12, fontWeight: FontWeight.w800, color: _gold)),
              Text(en,
                  textAlign: TextAlign.center,
                  style: AppTheme.latin(
                      fontSize: 9, fontWeight: FontWeight.w800, color: _gold)),
            ],
          ),
        );
    Widget cell(String text, {bool first = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text,
                textAlign: TextAlign.center,
                style: AppTheme.latin(
                    fontSize: 15,
                    fontWeight: first ? FontWeight.w700 : FontWeight.w900,
                    color: _C.ink)),
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3C4), Color(0xFFFFE58A)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0C93A), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22B58900),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: widget.collapsible,
            expanded: widget.collapsible ? _open : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.collapsible
                  ? () => setState(() => _open = !_open)
                  : null,
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: _C.yellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Text('💡', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'ในภาษาอังกฤษ คำกริยาจะเปลี่ยนรูปตามเวลาที่พูดถึง',
                      style: AppTheme.thai(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF4A3A00),
                        height: 1.35,
                      ),
                    ),
                  ),
                  if (widget.collapsible)
                    Icon(
                      _open
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: const Color(0xFF8A6D00),
                    ),
                ],
              ),
            ),
          ),
          if (_open || !widget.collapsible) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Table(
              border: const TableBorder(
                horizontalInside: BorderSide(color: _rule),
                verticalInside: BorderSide(color: _rule),
              ),
              columnWidths: const {
                0: FlexColumnWidth(0.8),
                1: FlexColumnWidth(),
                2: FlexColumnWidth(),
                3: FlexColumnWidth(1.1),
                4: FlexColumnWidth(1.1),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFFFFF8DC)),
                  children: [
                    head('คำ', 'VERB'),
                    head('ทุกวัน', 'EVERY DAY'),
                    head('เมื่อวาน', 'YESTERDAY'),
                    head('ตอนนี้', 'NOW'),
                    head('พรุ่งนี้', 'TOMORROW'),
                  ],
                ),
                for (final v in _verbs)
                  TableRow(
                    decoration: const BoxDecoration(color: Colors.white),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 6, horizontal: 2),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(v.th,
                              textAlign: TextAlign.center,
                              style: AppTheme.thai(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _C.muted)),
                        ),
                      ),
                      cell(v.base),
                      cell(v.past),
                      cell(v.ing),
                      cell('will ${v.base}'),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Now ใส่ am / is / are ข้างหน้าด้วย เช่น I am eating',
            style: AppTheme.thai(fontSize: 12, color: _gold),
          ),
          ],
        ],
      ),
    );
  }
}

class _SongCard extends StatefulWidget {
  const _SongCard({
    required this.singing,
    required this.progress,
    required this.onToggle,
    this.loading = false,
  });

  final bool singing;

  /// Play tapped, audio still buffering: spinner, no waveform yet.
  final bool loading;
  final double progress;
  final VoidCallback onToggle;

  @override
  State<_SongCard> createState() => _SongCardState();
}

class _SongCardState extends State<_SongCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (widget.singing) _wave.repeat();
  }

  @override
  void didUpdateWidget(covariant _SongCard old) {
    super.didUpdateWidget(old);
    if (widget.singing && !_wave.isAnimating) _wave.repeat();
    if (!widget.singing && _wave.isAnimating) _wave.stop();
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.loading
          ? 'กำลังโหลดเพลง'
          : widget.singing
              ? 'หยุดเพลง'
              : 'เล่นเพลง Banana Tense Chant',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onToggle,
        child: ClipRect(
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/time_hop/band.webp',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            // Loading: spinner where the play button was.
            if (widget.loading)
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(
                    color: Color(0xF2FFFFFF),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const CircularProgressIndicator(
                    strokeWidth: 3,
                    color: _C.ink,
                  ),
                ),
              ),
            // Play button over the thumbnail until the song starts.
            if (!widget.singing)
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xF2FFFFFF),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      size: 40, color: _C.ink),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: const Color(0x99141026),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Banana Tense Chant',
                        style: AppTheme.latin(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    // Waveform only while the song is audible.
                    if (widget.singing && !widget.loading) ...[
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 24,
                      child: AnimatedBuilder(
                        animation: _wave,
                        builder: (context, _) => Row(
                          children: [
                            for (var i = 0; i < 28; i++) ...[
                              if (i > 0) const SizedBox(width: 3),
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: widget.singing
                                        ? 0.25 +
                                            0.75 *
                                                (0.5 +
                                                        0.5 *
                                                            math.sin((_wave
                                                                        .value *
                                                                    2 *
                                                                    math.pi) +
                                                                i * 0.7))
                                                    .abs()
                                        : 0.25 + 0.2 * ((i * 37) % 5) / 5,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: i / 28 < widget.progress
                                            ? _C.yellow
                                            : const Color(0xFFA5B4FC),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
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
        ),
      ),
    );
  }
}

/// Timeline dot with its rail piece: from the card top to the dot (above)
/// and from the dot through the 10px gap to the next card (below).
class _RailDot extends StatelessWidget {
  const _RailDot({
    required this.above,
    required this.below,
    required this.child,
  });

  final bool above;
  final bool below;
  final Widget child;

  static const _dotTop = 14.0;
  static const _center = 27.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 26,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (above)
            const Positioned(
              left: 12,
              top: 0,
              height: _center,
              child: SizedBox(width: 2, child: ColoredBox(color: _C.line)),
            ),
          if (below)
            const Positioned(
              left: 12,
              top: _center,
              bottom: -10,
              child: SizedBox(width: 2, child: ColoredBox(color: _C.line)),
            ),
          Positioned(left: 0, top: _dotTop, child: child),
        ],
      ),
    );
  }
}

class _BaseCard extends StatelessWidget {
  const _BaseCard({required this.verb, required this.subject});

  final TimeHopVerb verb;
  final TimeHopSubject subject;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: IntrinsicHeight(
 child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RailDot(
 above: false,
 below: true,
 child: Container(
            width: 26,
            height: 26,
                        decoration: BoxDecoration(
              color: _C.yellow,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE6BF28), width: 2),
            ),
            child: const Icon(Icons.circle, size: 8, color: _C.ink),
          )),
          const SizedBox(width: 11),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _C.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('EVERY DAY',
                          style: AppTheme.latin(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: _C.muted)),
                      const Spacer(),
                      Text('ฐาน · ${verb.th}',
                          style: AppTheme.thai(fontSize: 11, color: _C.muted)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${subject.label} ${verb.dailyFor(subject)}.',
                      style: AppTheme.latin(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: _C.ink)),
                ],
              ),
            ),
          ),
        ],
      )),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.slot,
    required this.verb,
    required this.subject,
    required this.asked,
    required this.active,
    required this.answer,
    required this.correct,
    required this.number,
    this.last = false,
  });

  final TimeHopSlot slot;
  final TimeHopVerb verb;
  final TimeHopSubject subject;
  final bool asked;
  final bool active;
  final String? answer;
  final bool correct;
  final int number;

  /// Bottom node of the timeline: the rail stops at its dot.
  final bool last;

  @override
  Widget build(BuildContext context) {
    final done = answer != null;
    final accent = active
        ? _C.purple
        : done
            ? (correct ? _C.green : _C.red)
            : _C.line;
    final fill = active
        ? _C.purpleSoft
        : done
            ? (correct ? _C.greenSoft : _C.redSoft)
            : Colors.white;
    return Opacity(
      opacity: asked || done ? 1 : 0.62,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(
 child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RailDot(
 above: true,
 below: !last,
 child: Container(
              width: 26,
              height: 26,
                            decoration: BoxDecoration(
                color: active || done ? accent : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: accent, width: 2),
                boxShadow: active
                    ? [
                        BoxShadow(
                            color: _C.purple.withValues(alpha: 0.16),
                            spreadRadius: 5)
                      ]
                    : null,
              ),
              alignment: Alignment.center,
              child: done && correct
                  ? const Icon(Icons.check_rounded,
                      size: 17, color: Colors.white)
                  : Text('$number',
                      style: AppTheme.latin(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: active || done ? Colors.white : _C.muted,
                      )),
            )),
            const SizedBox(width: 11),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: accent, width: active ? 2 : 1),
                  boxShadow: active
                      ? [
                          BoxShadow(
                              color: _C.purple.withValues(alpha: 0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(slot.label,
                            style: AppTheme.latin(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: active
                                  ? _C.purple
                                  : done
                                      ? accent
                                      : _C.muted,
                            )),
                        const SizedBox(width: 6),
                        Text(slot.labelTh,
                            style:
                                AppTheme.thai(fontSize: 11, color: _C.muted)),
                        const Spacer(),
                        if (active)
                          Text('กำลังตอบ',
                              style: AppTheme.thai(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _C.purple,
                              ))
                        else if (done)
                          Text(correct ? 'ถูกต้อง' : 'เฉลย',
                              style: AppTheme.thai(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              )),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (done)
                      Text('$answer.',
                          style: AppTheme.latin(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: _C.ink,
                          ))
                    else if (active) ...[
                      // Thai guide: what to say, e.g. "เมื่อวานเขาไป".
                      Text(verb.thaiFor(slot, subject),
                          style: AppTheme.thai(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _C.purple,
                          )),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            // Subject only; am/is/are and will are part of
                            // the answer.
                            subject.label,
                            style: AppTheme.latin(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: _C.ink,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 112,
                            height: 29,
                            decoration: const BoxDecoration(
                              border: Border(
                                  bottom:
                                      BorderSide(color: _C.purple, width: 3)),
                            ),
                          ),
                          Text(' .',
                              style: AppTheme.latin(
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                color: _C.ink,
                              )),
                        ],
                      ),
                    ]
                    else
                      Text(verb.hiddenFor(slot, subject),
                          style: AppTheme.latin(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _C.muted,
                          )),
                  ],
                ),
              ),
            ),
          ],
        )),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({
    required this.correct,
    required this.heard,
    required this.rule,
    required this.revealed,
  });

  final bool correct;
  final String? heard;
  final String rule;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    final title = correct
        ? 'ถูกต้อง! +10'
        : revealed
            ? 'เฉลยข้อนี้'
            : heard != null
                ? 'ได้ยินว่า "$heard" ลองอีกครั้ง'
                : 'ยังไม่ถูก ลองอีกครั้ง';
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: correct ? _C.greenSoft : _C.redSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: correct ? _C.green : _C.red.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTheme.thai(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: correct ? _C.greenInk : _C.red)),
          const SizedBox(height: 4),
          Text(
            correct || revealed ? rule : 'ลองฟังช่วงเวลาที่กำลังตอบอีกครั้ง',
            style: AppTheme.thai(fontSize: 13, color: _C.ink),
          ),
        ],
      ),
    );
  }
}

/// Say It hint-pill look: white, rounded, emoji + label (+ count badge).
class _HelpPill extends StatelessWidget {
  const _HelpPill({
    required this.emoji,
    required this.label,
    required this.onTap,
    this.badge,
  });

  final String emoji;
  final String label;
  final int? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _C.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: AppTheme.thai(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E3A5F),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 10),
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: _C.yellow,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$badge',
                      style: AppTheme.latin(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _C.ink,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
