import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feedback/correct_success_feedback.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../clip_analytics.dart';
import '../data/clips_repository.dart';
import '../domain/clip_dictation.dart';
import '../domain/clip_models.dart';
import 'clip_controls.dart';
import 'clip_play_phrase_button.dart';
import 'clip_playback.dart';
import 'clip_sentence_pills.dart';
import 'clip_summary_screen.dart';
import 'clips_style.dart';

/// Designs 04–05: listen to one line, tap words into the blanks (no typing),
/// check, see what was wrong, then move on.
class ClipDictationView extends ConsumerStatefulWidget {
  const ClipDictationView({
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
  /// Inclusive practice range (chapter). Null [toIdx] = last sentence.
  final int fromIdx;
  final int? toIdx;

  @override
  ConsumerState<ClipDictationView> createState() => _ClipDictationViewState();
}

class _ClipDictationViewState extends ConsumerState<ClipDictationView>
    with AutomaticKeepAliveClientMixin {
  late int _idx = _clampStart(widget.startIdx);
  late DictationExercise _ex;

  int get _first => widget.fromIdx.clamp(0, widget.detail.sentences.length - 1);
  int get _last =>
      (widget.toIdx ?? widget.detail.sentences.length - 1)
          .clamp(_first, widget.detail.sentences.length - 1);
  int _clampStart(int i) => i.clamp(_first, _last);

  /// Bank index placed in each blank (null = empty).
  late List<int?> _filled;
  List<bool>? _result;
  int _plays = 0;
  bool _slow = false;
  bool _hinted = false;

  /// Line index → first-try result (for pills + summary).
  final Map<int, bool> _done = {};

  // Mixes with the video (default context interrupts it on iOS).
  final AudioPlayer _sfx = newClipsSfxPlayer();
  Timer? _autoNext;

  /// Auto: after a correct answer go to the next line by itself (shared
  /// with Shadowing, remembered on this device).
  late bool _auto =
      ref.read(sharedPreferencesProvider).getBool(clipsAutoNextKey) ?? true;

  void _setAuto(bool on) {
    setState(() => _auto = on);
    unawaited(ref.read(sharedPreferencesProvider).setBool(clipsAutoNextKey, on));
    if (!on) _autoNext?.cancel();
  }

  @override
  void dispose() {
    _autoNext?.cancel();
    unawaited(_sfx.dispose());
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _ex = _build(_idx);
  }

  DictationExercise _build(int i) {
    final ex = DictationExercise.from(
      widget.detail.sentences[i],
      level: widget.detail.clip.level,
    );
    _filled = List<int?>.filled(ex.blankIndexes.length, null);
    _result = null;
    _plays = 0;
    _hinted = false;
    return ex;
  }

  /// Try the same line again: clear the answer but keep it "heard" (the
  /// word bank stays unlocked) and play the line once more. Rebuilding with
  /// _build() alone reset the listen count, so the choices were locked.
  void _retry() {
    setState(() => _ex = _build(_idx));
    unawaited(_play()); // also bumps _plays → bank unlocked
  }

  ClipSentence get _sentence => widget.detail.sentences[_idx];

  void _goTo(int i) {
    if (i < _first || i > _last) return;
    _autoNext?.cancel();
    widget.playback.pause();
    setState(() {
      _idx = i;
      _ex = _build(i);
    });
  }

  Future<void> _play() async {
    setState(() => _plays++);
    await widget.playback.playSentence(_sentence, speed: _slow ? 0.75 : 1.0);
  }

  void _tapBank(int bankIdx) {
    if (_result != null || _plays == 0) return;
    final slot = _filled.indexOf(null);
    if (slot < 0 || _filled.contains(bankIdx)) return;
    HapticFeedback.selectionClick();
    setState(() => _filled[slot] = bankIdx);
  }

  void _tapBlank(int blank) {
    if (_result != null || _filled[blank] == null) return;
    setState(() => _filled[blank] = null);
  }

  final DateTime _startedAt = DateTime.now();

  void _log(String event, [Map<String, Object?> extra = const {}]) =>
      logClipEvent(ref, event, {
        ...clipParams(widget.detail.clip),
        'mode': ClipMode.dictation.name,
        ...extra,
      });

  void _hint() {
    // Fill the first empty blank with the right word.
    final blank = _filled.indexOf(null);
    if (blank < 0 || _result != null) return;
    final word = _ex.slots[_ex.blankIndexes[blank]].word;
    for (var b = 0; b < _ex.bank.length; b++) {
      if (!_filled.contains(b) && dictationCore(_ex.bank[b]) == dictationCore(word)) {
        _log(ClipEvents.dictationHint, {'idx': _idx, 'blank': blank});
        setState(() {
          _filled[blank] = b;
          _hinted = true;
        });
        return;
      }
    }
  }

  void _check() {
    final answers = [for (final b in _filled) b == null ? null : _ex.bank[b]];
    final result = _ex.check(answers);
    final ok = result.every((r) => r);
    setState(() => _result = result);
    final first = !_done.containsKey(_idx);
    _log(ClipEvents.dictationAnswered, {
      'idx': _idx,
      'correct': ok,
      'first_try': first,
      'hinted': _hinted,
      'plays': _plays,
      'blanks': _ex.blankIndexes.length,
      'wrong': result.where((r) => !r).length,
      'auto_next': _auto,
    });
    if (first) _done[_idx] = ok && !_hinted;
    final last = _idx >= _last;
    if (first) {
      ref.read(clipsRepositoryProvider).saveProgress(
            widget.detail.clip.id,
            mode: ClipMode.dictation,
            idx: _idx,
            correct: ok && !_hinted,
            completed: last,
          );
    }
    if (ok) {
      // Correct: ding, then straight on to the next line (no button).
      // Don't pause here — an in-flight pause races the next line's play
      // on YouTube and the auto-play dies silently.
      unawaited(playCorrectSuccessSfx(_sfx));
      final at = _idx;
      _autoNext?.cancel();
      if (_auto) _autoNext = Timer(const Duration(milliseconds: 1100), () {
        if (mounted && _idx == at && _result != null) unawaited(_next());
      });
    } else {
      playWrongWarningHaptic();
    }
  }

  Future<void> _next() async {
    if (_result == null) {
      _log(ClipEvents.dictationSkipped, {'idx': _idx, 'plays': _plays});
    }
    if (_idx < _last) {
      final next = _idx + 1;
      _autoNext?.cancel();
      setState(() {
        _idx = next;
        _ex = _build(next);
      });
      // playSentence seeks to the new line — no extra pause before it.
      await _play();
      return;
    }
    final total = _last - _first + 1;
    final correct = _done.values.where((v) => v).length;
    unawaited(ref
        .read(clipsRepositoryProvider)
        .completeSession(widget.detail.clip.id, ClipMode.dictation));
    _log(ClipEvents.modeCompleted, {
      'total': total,
      'answered': _done.length,
      'correct_first_try': correct,
      'correct_pct': total > 0 ? (correct * 100 / total).round() : 0,
      'practice_sec': DateTime.now().difference(_startedAt).inSeconds,
    });
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ClipSummaryScreen(
        clip: widget.detail.clip,
        mode: ClipMode.dictation,
        english: widget.english,
        total: total,
        primaryValue: '$correct/$total',
        primaryLabel: widget.english ? 'right first try' : 'ถูกตั้งแต่ครั้งแรก',
        missed: [
          for (final e in _done.entries)
            if (!e.value) widget.detail.sentences[e.key],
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
    final allFilled = !_filled.contains(null);
    final ok = result != null && result.every((r) => r);

    return Column(
      children: [
        const SizedBox(height: 10),
        ClipSentencePills(
          count: total,
          stateOf: (local) {
            final i = _first + local;
            return i == _idx
                ? PillState.current
                : switch (_done[i]) {
                    true => PillState.good,
                    false => PillState.bad,
                    null => PillState.todo,
                  };
          },
          onTap: (local) {
            final i = _first + local;
            if (i == _idx) return;
            _goTo(i);
            unawaited(_play()); // video jumps to that line and plays it
          },
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE6DED2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipPlayPhraseButton(
                      english: english,
                      playback: widget.playback,
                      sentence: _sentence,
                      onPlay: (speed) {
                        _slow = speed < 1;
                        _play();
                      },
                    ),
                    const SizedBox(height: 16),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 80),
                      child: DictationSlots(
                        ex: _ex,
                        filled: _filled,
                        result: result,
                        onTapBlank: _tapBlank,
                      ),
                    ),
                  ],
                ),
              ),
              if (result == null) ...[
                const SizedBox(height: 14),
                Text(
                  english
                      ? 'Tap a word to fill · tap again to remove'
                      : 'แตะคำเพื่อเติม · แตะซ้ำเพื่อนำออก',
                  style: style(fontSize: 12, color: ClipColors.muted),
                ),
                const SizedBox(height: 10),
                AnimatedOpacity(
                  opacity: _plays == 0 ? 0.35 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (var b = 0; b < _ex.bank.length; b++)
                        DictationWordChip(
                          word: _ex.bank[b],
                          used: _filled.contains(b),
                          onTap: () => _tapBank(b),
                        ),
                    ],
                  ),
                ),
                if (_plays > 0 && _filled.contains(null)) ...[
                  const SizedBox(height: 18),
                  Material(
                    color: const Color(0xFFFFF7DB),
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: _hint,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Text(
                              '✧',
                              style: TextStyle(
                                fontSize: 20,
                                height: 1,
                                color: Color(0xFF8D7434),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                english
                                    ? 'Stuck? Tap to reveal the next word'
                                    : 'ติดอยู่? แตะเพื่อเปิดคำถัดไป',
                                style: style(
                                  fontSize: 12,
                                  color: const Color(0xFF8D7434),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ] else
                _ResultCard(
                  sentence: _sentence,
                  ex: _ex,
                  result: result,
                  english: english,
                  hinted: _hinted,
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            12 + MediaQuery.paddingOf(context).bottom,
          ),
          child: ClipPracticeBar(
            centerExpands: true,
            // Auto next sits bottom-left, next to Check.
            left: ClipToggleChip(
              label: 'Auto',
              icon: Icons.playlist_play_rounded,
              semanticsLabel: english
                  ? (_auto ? 'Auto next on' : 'Auto next off')
                  : (_auto ? 'ไปข้อถัดไปอัตโนมัติ เปิดอยู่' : 'ไปข้อถัดไปอัตโนมัติ ปิดอยู่'),
              selected: _auto,
              onTap: () => _setAuto(!_auto),
            ),
            center: SizedBox(
              height: 52,
              child: result == null && _plays == 0
                  // First landing on a line: nothing to check yet — the main
                  // button plays it (the word bank unlocks after one listen).
                  ? FilledButton.icon(
                      onPressed: () => unawaited(_play()),
                      icon: const Icon(Icons.play_arrow_rounded, size: 24),
                      label: Text(
                        english ? 'Play' : 'ฟังประโยค',
                        style: style(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: ClipColors.yellow,
                        foregroundColor: ClipColors.ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    )
                  : FilledButton(
                onPressed: result == null
                    ? (allFilled ? _check : null)
                    : ok
                        ? null // correct: Auto moves on, or use → on the right
                        : _retry,
                style: FilledButton.styleFrom(
                  backgroundColor: ClipColors.yellow,
                  foregroundColor: ClipColors.ink,
                  disabledBackgroundColor:
                      ok ? ClipColors.greenSoft : const Color(0xFFEEEEEE),
                  disabledForegroundColor:
                      ok ? ClipColors.green : ClipColors.muted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  result == null
                      ? (english ? 'Check' : 'ตรวจคำตอบ')
                      : ok
                          ? (english ? 'Correct! ✓' : 'ถูกต้อง! ✓')
                          : (english ? 'Try again' : 'ลองใหม่'),
                  style: style(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            right: ClipMoveOnButton(
              label: result == null
                  ? (english ? 'Skip ›' : 'ข้าม ›')
                  : _idx >= _last
                      ? (english ? 'Finish' : 'ดูสรุป')
                      : (english ? 'Next ›' : 'ถัดไป ›'),
              // Correct with Auto off: moving on is the next step.
              highlighted: ok && !_auto,
              onPressed: ok && _auto
                  ? null // auto-advancing
                  : result == null
                      ? () {
                          if (_idx < _last) {
                            _goTo(_idx + 1);
                            unawaited(_play());
                          }
                        }
                      : () => unawaited(_next()),
            ),
          ),
        ),
      ],
    );
  }
}

class DictationSlots extends StatelessWidget {
  const DictationSlots({
    required this.ex,
    required this.filled,
    required this.result,
    required this.onTapBlank,
    this.alignment = WrapAlignment.start,
  });

  final WrapAlignment alignment;
  final DictationExercise ex;
  final List<int?> filled;
  final List<bool>? result;
  final ValueChanged<int> onTapBlank;

  static const _ink = Color(0xFF3B2A20);

  Widget _box({
    required Widget child,
    required Color bg,
    required Border border,
  }) {
    // Sized to its word (no alignment on the Container — that would make it
    // fill the whole row inside a Wrap).
    return Container(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        border: border,
      ),
      child: Align(widthFactor: 1, heightFactor: 1, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blanks = ex.blankIndexes;
    final firstEmpty = filled.indexOf(null);
    final word = AppTheme.latin(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: _ink,
    );
    return Wrap(
      alignment: alignment,
      spacing: 7,
      runSpacing: 7,
      children: [
        for (var i = 0; i < ex.slots.length; i++)
          if (!ex.slots[i].hidden)
            _box(
              bg: Colors.white,
              border: Border.all(color: const Color(0xFFE8DED0)),
              child: Text(ex.slots[i].word, style: word),
            )
          else
            Builder(builder: (context) {
              final b = blanks.indexOf(i);
              final bank = filled[b];
              final ok = result?[b];
              if (bank == null) {
                final target = b == firstEmpty && result == null;
                return _box(
                  bg: const Color(0xFFF5F0E8),
                  border: Border.all(
                    color: target ? ClipColors.brown : const Color(0xFFDCCFBE),
                    width: target ? 1.5 : 1,
                  ),
                  child: Text(
                    ex.slots[i].dots,
                    style: AppTheme.latin(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFB9AA97),
                      letterSpacing: 1.5,
                    ),
                  ),
                );
              }
              final (bg, border, fg) = switch (ok) {
                true => (ClipColors.greenSoft, const Color(0xFF9FD89F), ClipColors.green),
                false => (ClipColors.redSoft, const Color(0xFFF3A9A5), ClipColors.red),
                null => (ClipColors.yellowSoft, const Color(0xFFE9D27A), _ink),
              };
              return GestureDetector(
                onTap: () => onTapBlank(b),
                child: _box(
                  bg: bg,
                  border: Border.all(color: border),
                  child: Text(
                    ex.bank[bank],
                    style: word.copyWith(
                      color: fg,
                      decoration:
                          ok == false ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              );
            }),
      ],
    );
  }
}

class DictationWordChip extends StatelessWidget {
  const DictationWordChip({required this.word, required this.used, required this.onTap});

  final String word;
  final bool used;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const edge = Color(0xFFE7DECE);
    return Semantics(
      button: true,
      label: word,
      child: GestureDetector(
        onTap: used ? null : onTap,
        child: AnimatedOpacity(
          opacity: used ? 0.16 : 1,
          duration: const Duration(milliseconds: 150),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: const Border(
                top: BorderSide(color: edge),
                left: BorderSide(color: edge),
                right: BorderSide(color: edge),
                bottom: BorderSide(color: edge, width: 3),
              ),
            ),
            child: Text(
              word,
              style: AppTheme.latin(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF3B2A20),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.sentence,
    required this.ex,
    required this.result,
    required this.english,
    required this.hinted,
  });

  final ClipSentence sentence;
  final DictationExercise ex;
  final List<bool> result;
  final bool english;
  final bool hinted;

  @override
  Widget build(BuildContext context) {
    final wrong = result.where((r) => !r).length;
    final ok = wrong == 0;
    final style = english ? AppTheme.latin : AppTheme.thai;
    final blanks = ex.blankIndexes;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: ok ? ClipColors.greenSoft : ClipColors.redSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ok
                ? (hinted
                    ? (english ? 'Got it (with a hint) 👍' : 'ถูกแล้ว (มีตัวช่วย) 👍')
                    : (english ? 'Perfect! 🎉' : 'ถูกต้อง! 🎉'))
                : (english
                    ? 'Almost! $wrong word${wrong > 1 ? 's' : ''} wrong'
                    : 'เกือบแล้ว! ผิด $wrong คำ'),
            style: style(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ok ? ClipColors.green : ClipColors.red,
            ),
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                for (var i = 0; i < ex.slots.length; i++) ...[
                  if (i > 0) const TextSpan(text: ' '),
                  TextSpan(
                    text: ex.slots[i].word,
                    style: () {
                      final b = blanks.indexOf(i);
                      if (b >= 0 && !result[b]) {
                        return const TextStyle(
                          color: ClipColors.red,
                          backgroundColor: Color(0xFFFFE1DF),
                        );
                      }
                      return null;
                    }(),
                  ),
                ],
              ],
            ),
            style: AppTheme.latin(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF2B1D12),
              height: 1.5,
            ),
          ),
          if (sentence.textTh.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              sentence.textTh,
              style: AppTheme.thai(fontSize: 13, color: const Color(0xFF6D6155)),
            ),
          ],
        ],
      ),
    );
  }
}
