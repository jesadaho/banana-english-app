import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/spoken_count.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/hold_to_speak_mic_button.dart';
import '../clip_analytics.dart';
import '../data/clips_repository.dart';
import '../domain/clip_models.dart';
import '../domain/shadow_score.dart';
import 'clip_controls.dart';
import 'clip_play_phrase_button.dart';
import 'clip_playback.dart';
import 'clip_sentence_pills.dart';
import 'clip_summary_screen.dart';
import 'clips_style.dart';

enum _Phase { idle, preparing, listening, scoring }

/// Designs 06–07: hear the line, hold the mic and say it, get word colours
/// and a score. Uses the app's normal mic + STT flow (hold to speak).
class ClipShadowingView extends ConsumerStatefulWidget {
  const ClipShadowingView({
    super.key,
    required this.detail,
    required this.playback,
    required this.english,
    this.startIdx = 0,
    this.fromIdx = 0,
    this.toIdx,
  });

  final ClipDetail detail;
  final ClipPlayback playback;
  final bool english;
  final int startIdx;
  final int fromIdx;
  final int? toIdx;

  @override
  ConsumerState<ClipShadowingView> createState() => _ClipShadowingViewState();
}

class _ClipShadowingViewState extends ConsumerState<ClipShadowingView>
    with AutomaticKeepAliveClientMixin {
  late int _idx = _clampStart(widget.startIdx);

  int get _first => widget.fromIdx.clamp(0, widget.detail.sentences.length - 1);
  int get _last =>
      (widget.toIdx ?? widget.detail.sentences.length - 1)
          .clamp(_first, widget.detail.sentences.length - 1);
  int _clampStart(int i) => i.clamp(_first, _last);
  _Phase _phase = _Phase.idle;
  ShadowResult? _result;
  bool _thai = false;
  /// Auto: after a passing read go to the next line by itself (shared with
  /// Dictation, remembered on this device).
  late bool _autoNext =
      ref.read(sharedPreferencesProvider).getBool(clipsAutoNextKey) ?? true;

  void _setAutoNext(bool on) {
    setState(() => _autoNext = on);
    unawaited(ref.read(sharedPreferencesProvider).setBool(clipsAutoNextKey, on));
  }
  String? _error;
  MicSessionFlow? _mic;

  /// Best score per line (for pills + summary).
  final Map<int, int> _best = {};

  // Mixes with the video (default context interrupts it on iOS).
  final AudioPlayer _sfx = newClipsSfxPlayer();

  @override
  void dispose() {
    unawaited(_sfx.dispose());
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  MicSessionFlow get _flow => _mic ??= miniGameMicFlow(ref);
  ClipSentence get _sentence => widget.detail.sentences[_idx];

  /// Has this line been played yet? Until then the main button plays it
  /// (hear it first, then hold the mic).
  bool _heard = false;

  void _goTo(int i) {
    if (i < _first || i > _last) return;
    widget.playback.pause();
    _attempts = 0;
    setState(() {
      _idx = i;
      _result = null;
      _error = null;
      _heard = false;
    });
  }

  Future<void> _listen({double speed = 1.0}) async {
    if (!_heard && mounted) setState(() => _heard = true);
    await widget.playback.playSentence(_sentence, speed: speed);
  }

  Future<void> _start() async {
    if (_phase != _Phase.idle) return;
    logMicPressed(ref, 'clip_shadowing');
    await widget.playback.pause(); // don't record the video
    setState(() {
      _phase = _Phase.preparing;
      _error = null;
    });
    try {
      final ok = await _flow.begin(
        onPhaseChanged: (phase) {
          if (!mounted) return;
          setState(() {
            switch (phase) {
              case MicSessionPhase.listening:
                _phase = _Phase.listening;
              case MicSessionPhase.idle:
                if (_phase == _Phase.listening || _phase == _Phase.preparing) {
                  _phase = _Phase.idle;
                }
              case MicSessionPhase.preparing:
                break;
            }
          });
        },
      );
      if (!ok || !mounted) {
        if (mounted) setState(() => _phase = _Phase.idle);
        return;
      }
      if (_flow.consumeReleasePending()) await _stop();
    } catch (_) {
      if (mounted) setState(() => _phase = _Phase.idle);
    }
  }

  final DateTime _startedAt = DateTime.now();
  int _attempts = 0;

  void _log(String event, [Map<String, Object?> extra = const {}]) =>
      logClipEvent(ref, event, {
        ...clipParams(widget.detail.clip),
        'mode': ClipMode.shadowing.name,
        ...extra,
      });

  Future<void> _stop() async {
    if (_phase == _Phase.preparing) {
      _flow.noteReleaseWhilePreparing();
      return;
    }
    if (_phase != _Phase.listening) return;
    setState(() => _phase = _Phase.scoring);
    final target = _sentence.text;
    try {
      final heard = await ref.read(groqSttServiceProvider).stopAndTranscribe(
            likelyPhrase: target,
            expectedWords: target.split(RegExp(r'\s+')),
          );
      if (!mounted) return;
      recordMinigameSpoken(ref, heard);
      final r = scoreShadowing(target, heard);
      final first = !_best.containsKey(_idx);
      _attempts++;
      _log(ClipEvents.shadowingAnswered, {
        'idx': _idx,
        'score': r.score,
        'passed': r.passed,
        'first_try': first,
        'attempt': _attempts,
        'heard_words': heard.trim().isEmpty ? 0 : heard.trim().split(RegExp(r'\s+')).length,
        'target_words': target.split(RegExp(r'\s+')).length,
        'auto_next': _autoNext,
      });
      final best = (_best[_idx] ?? 0) > r.score ? _best[_idx]! : r.score;
      setState(() {
        _result = r;
        _best[_idx] = best;
        _phase = _Phase.idle;
      });
      if (r.passed) {
        unawaited(playCorrectSuccessSfx(_sfx)); // ding + success haptic
      } else {
        playWrongWarningHaptic();
      }
      if (first) {
        ref.read(clipsRepositoryProvider).saveProgress(
              widget.detail.clip.id,
              mode: ClipMode.shadowing,
              idx: _idx,
              correct: r.passed,
              score: r.score,
              completed: _idx >= _last,
            );
      }
      if (_autoNext && r.passed && _idx < _last) {
        Timer(const Duration(milliseconds: 1400), () {
          if (mounted && _result == r) _next();
        });
      }
    } catch (e) {
      _log(ClipEvents.shadowingFailed, {
        'idx': _idx,
        'error_type': e.runtimeType.toString(),
      });
      if (!mounted) return;
      setState(() {
        _phase = _Phase.idle;
        _error = widget.english
            ? 'Didn’t catch that — try again'
            : 'ไม่ได้ยินเสียง ลองกดค้างแล้วพูดอีกครั้ง';
      });
    }
  }

  void _next() {
    if (_result == null) {
      _log(ClipEvents.shadowingSkipped, {'idx': _idx, 'heard': _heard});
    }
    _attempts = 0;
    if (_idx < _last) {
      _goTo(_idx + 1);
      unawaited(_listen());
      return;
    }
    final total = _last - _first + 1;
    final avg = _best.isEmpty
        ? 0
        : (_best.values.reduce((a, b) => a + b) / _best.length).round();
    unawaited(ref
        .read(clipsRepositoryProvider)
        .completeSession(widget.detail.clip.id, ClipMode.shadowing));
    _log(ClipEvents.modeCompleted, {
      'total': total,
      'answered': _best.length,
      'avg_score': avg,
      'passed': _best.values.where((v) => v >= 70).length,
      'practice_sec': DateTime.now().difference(_startedAt).inSeconds,
    });
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ClipSummaryScreen(
        clip: widget.detail.clip,
        mode: ClipMode.shadowing,
        english: widget.english,
        total: total,
        primaryValue: '$avg',
        primaryLabel: widget.english ? 'avg score' : 'คะแนนเฉลี่ย',
        missed: [
          for (final e in _best.entries)
            if (e.value < 70) widget.detail.sentences[e.key],
        ],
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final english = widget.english;
    final style = english ? AppTheme.latin : AppTheme.thai;
    final total = _last - _first + 1;
    final result = _result;
    final s = _sentence;
    final localIdx = _idx - _first + 1;

    return Column(
      children: [
        Padding(
          // Same header as Dictation: title · n / total · Auto.
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  english ? 'Say it' : 'พูดตาม',
                  style: style(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: ClipColors.ink,
                  ),
                ),
              ),
              Text(
                '$localIdx / $total',
                style: AppTheme.latin(fontSize: 12, color: ClipColors.muted),
              ),
              const SizedBox(width: 10),
              ClipToggleChip(
                label: 'Auto',
                icon: Icons.playlist_play_rounded,
                semanticsLabel: english
                    ? (_autoNext ? 'Auto next on' : 'Auto next off')
                    : (_autoNext ? 'ไปข้อถัดไปอัตโนมัติ เปิดอยู่' : 'ไปข้อถัดไปอัตโนมัติ ปิดอยู่'),
                selected: _autoNext,
                onTap: () => _setAutoNext(!_autoNext),
              ),
            ],
          ),
        ),
        ClipSentencePills(
          count: total,
          stateOf: (local) {
            final i = _first + local;
            return i == _idx
                ? PillState.current
                : switch (_best[i]) {
                    null => PillState.todo,
                    final v => v >= 70 ? PillState.good : PillState.bad,
                  };
          },
          onTap: (local) {
            final i = _first + local;
            if (i == _idx) return;
            _goTo(i);
            unawaited(_listen()); // video jumps to that line and plays it
          },
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: ClipColors.line, width: 1.5),
                ),
                child: Column(
                  children: [
                    ClipPlayPhraseButton(
                      english: english,
                      playback: widget.playback,
                      sentence: s,
                      onPlay: (speed) => unawaited(_listen(speed: speed)),
                      trailing: _SmallToggle(
                        label: 'TH',
                        selected: _thai,
                        onTap: () => setState(() => _thai = !_thai),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text.rich(
                      TextSpan(
                        children: result == null
                            ? [TextSpan(text: s.text)]
                            : [
                                for (var i = 0; i < result.words.length; i++) ...[
                                  if (i > 0) const TextSpan(text: ' '),
                                  TextSpan(
                                    text: result.words[i].word,
                                    style: TextStyle(
                                      color: switch (result.words[i].status) {
                                        ShadowWordStatus.good => ClipColors.green,
                                        ShadowWordStatus.close => ClipColors.orange,
                                        ShadowWordStatus.missed => ClipColors.red,
                                      },
                                      decoration: result.words[i].status ==
                                              ShadowWordStatus.missed
                                          ? TextDecoration.underline
                                          : null,
                                      decorationStyle: TextDecorationStyle.wavy,
                                    ),
                                  ),
                                ],
                              ],
                      ),
                      textAlign: TextAlign.center,
                      // Same size as the Transcript lines.
                      style: AppTheme.latin(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF3B2A20),
                        height: 1.35,
                      ),
                    ),
                    if (_thai && s.textTh.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        s.textTh,
                        textAlign: TextAlign.center,
                        style: AppTheme.thai(fontSize: 13, color: ClipColors.muted),
                      ),
                    ],
                    if (result != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${result.score}',
                            style: AppTheme.latin(
                              fontSize: 42,
                              fontWeight: FontWeight.w900,
                              color: result.passed
                                  ? ClipColors.green
                                  : ClipColors.orange,
                            ),
                          ),
                          Text(
                            ' / 100',
                            style: AppTheme.latin(
                              fontSize: 13,
                              color: ClipColors.muted,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        result.passed
                            ? (english ? 'Nice! 👍' : 'ผ่าน เยี่ยมเลย 👍')
                            : (english
                                ? 'Listen again, then try once more'
                                : 'ฟังอีกรอบ แล้วลองพูดใหม่นะ'),
                        style: style(fontSize: 13, color: ClipColors.muted),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: style(fontSize: 13, color: ClipColors.red),
                      ),
                    ],
                  ],
                ),
              ),
              if (result != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Legend(color: ClipColors.green, label: english ? 'clear' : 'ชัด'),
                      _Legend(color: ClipColors.orange, label: english ? 'close' : 'ใกล้แล้ว'),
                      _Legend(color: ClipColors.red, label: english ? 'missed' : 'ยังไม่ได้ยิน'),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            4,
            16,
            14 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            children: [
              Text(
                switch (_phase) {
                  _Phase.listening => english ? 'Listening… release when done' : 'กำลังฟัง… ปล่อยนิ้วเมื่อพูดจบ',
                  _Phase.scoring => english ? 'Checking…' : 'กำลังตรวจ…',
                  _ when !_heard => english ? 'Listen to the line first' : 'ฟังประโยคก่อน',
                  _ => english ? 'Hold the mic and say the line' : 'กดค้างที่ไมค์แล้วพูดตาม',
                },
                style: style(fontSize: 12, color: ClipColors.muted),
              ),
              const SizedBox(height: 10),
              ClipPracticeBar(
                // left: reserved for "step back" later.
                center: _phase == _Phase.scoring
                    ? const SizedBox(
                        width: 76,
                        height: 76,
                        child: Padding(
                          padding: EdgeInsets.all(22),
                          child: CircularProgressIndicator(strokeWidth: 3),
                        ),
                      )
                    : !_heard && _phase == _Phase.idle
                    // First landing on a line: play it before speaking.
                    ? Semantics(
                        button: true,
                        label: english ? 'Play the line' : 'ฟังประโยค',
                        child: InkResponse(
                          onTap: () => unawaited(_listen()),
                          radius: 44,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: const BoxDecoration(
                              color: ClipColors.yellow,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              size: 44,
                              color: ClipColors.ink,
                            ),
                          ),
                        ),
                      )
                    : HoldToSpeakMicButton(
                        size: 76,
                        idleColor: ClipColors.yellow,
                        phase: holdToSpeakPhase(
                          isPreparing: _phase == _Phase.preparing,
                          isListening: _phase == _Phase.listening,
                        ),
                        onLongPressStart: () => unawaited(_start()),
                        onLongPressEnd: () => unawaited(_stop()),
                      ),
                right: ClipMoveOnButton(
                  label: _idx >= _last
                      ? (english ? 'Finish' : 'ดูสรุป')
                      : result == null
                          ? (english ? 'Skip ›' : 'ข้าม ›')
                          : (english ? 'Next ›' : 'ถัดไป ›'),
                  highlighted: result?.passed == true,
                  onPressed: _phase == _Phase.idle ? _next : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: AppTheme.thai(fontSize: 11, color: ClipColors.muted)),
        ],
      ),
    );
  }
}

class _SmallToggle extends StatelessWidget {
  const _SmallToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? ClipColors.yellowSoft : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ClipColors.line),
          ),
          child: Text(
            label,
            style: AppTheme.thai(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ClipColors.brown,
            ),
          ),
        ),
      ),
    );
  }
}
