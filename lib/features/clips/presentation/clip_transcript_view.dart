import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../clip_analytics.dart';
import '../clips_debug.dart';
import '../data/clips_repository.dart';
import '../domain/clip_models.dart';
import 'clip_access_gate.dart';
import 'clip_controls.dart';
import 'clip_karaoke_text.dart';
import 'clip_playback.dart';
import 'clip_tappable_line.dart';
import 'clip_word_sheet.dart';
import 'clips_style.dart';

/// Design 03: transcript follows the video; tap a line to play from it.
class ClipTranscriptView extends ConsumerStatefulWidget {
  const ClipTranscriptView({
    super.key,
    required this.detail,
    required this.playback,
    required this.english,
    this.isActive,
    this.gate,
    this.scene,
    this.sceneHeaders = const [],
  });

  /// Voice scenes: only this scene's lines, and free play stops at its end
  /// (null = the whole clip, straight through).
  final ClipChapter? scene;

  /// Voice scenes: a "ฉาก N · label" header above each scene's first line.
  final List<ClipChapter> sceneHeaders;

  final ClipDetail detail;
  final ClipPlayback playback;
  final bool english;

  /// Practice lock: word meanings unlock with Dictation / Shadowing.
  final ClipAccessGate? gate;

  /// Whether the Transcript tab is the one on screen. The tab stays alive
  /// while Dictation / Shadowing play the video; following along then would
  /// call ensureVisible, which also scrolls the TabBarView back to this tab.
  final bool Function()? isActive;

  @override
  ConsumerState<ClipTranscriptView> createState() => _ClipTranscriptViewState();
}

class _ClipTranscriptViewState extends ConsumerState<ClipTranscriptView>
    with AutomaticKeepAliveClientMixin {
  bool _thai = true;

  /// Auto-play: on = keep playing line after line; off = stop after each
  /// line (play again → next line). Remembered on this device.
  static const _autoKey = 'clips_transcript_autoplay';
  late bool _auto =
      ref.read(sharedPreferencesProvider).getBool(_autoKey) ?? true;

  void _log(String event, [Map<String, Object?> extra = const {}]) =>
      logClipEvent(ref, event, {
        ...clipParams(widget.detail.clip),
        'mode': ClipMode.watch.name,
        ...extra,
      });

  void _setAuto(bool on) {
    _log(ClipEvents.settingChanged, {'setting': 'autoplay', 'value': on ? 'on' : 'off'});
    setState(() => _auto = on);
    unawaited(ref.read(sharedPreferencesProvider).setBool(_autoKey, on));
    final p = widget.playback;
    final sentences = widget.detail.sentences;
    if (!on && p.playing && sentences.isNotEmpty) {
      p.stopAtEndOf(sentences[widget.detail.indexAt(p.positionMs)]);
    }
  }

  /// First / last line shown (the picked scene, else the whole clip).
  int get _from {
    final n = widget.detail.sentences.length;
    return n == 0 ? 0 : (widget.scene?.fromIdx ?? 0).clamp(0, n - 1);
  }

  int get _to {
    final n = widget.detail.sentences.length;
    return n == 0 ? 0 : (widget.scene?.toIdx ?? n - 1).clamp(_from, n - 1);
  }

  /// Title card / music before the first spoken line. Banana Original
  /// plays that opening; other clips still seek onto the line.
  bool get _keepOpening => widget.detail.clip.isBananaOriginal;

  /// Auto-play on: carry on — or start over once past the last line (or
  /// outside the picked scene).
  void _playContinuous() {
    final p = widget.playback;
    final sentences = widget.detail.sentences;
    if (sentences.isNotEmpty &&
        (p.positionMs > sentences[_to].endMs ||
            p.positionMs < sentences[_from].startMs - 500)) {
      if (_keepOpening && p.positionMs < sentences[_from].startMs - 500) {
        p.play();
        return;
      }
      p.playFrom(sentences[_from]);
    } else {
      p.play();
    }
  }

  /// Auto-play off: play one line — the current one, or the next if the
  /// current has just finished.
  void _playOneLine() {
    final sentences = widget.detail.sentences;
    if (sentences.isEmpty) return;
    final p = widget.playback;
    var i = widget.detail.indexAt(p.positionMs);
    if (p.positionMs >= sentences[i].endMs - 250 && i + 1 < sentences.length) i++;
    if (i < _from || i > _to) i = _from;
    // Still in the opening (or a gap before this line): play through it,
    // then stop at the line's end. Seeking would cut the picture.
    if (_keepOpening && p.positionMs < sentences[i].startMs - 500) {
      p.stopAtEndOf(sentences[i]);
      unawaited(p.play());
      return;
    }
    p.playSentence(sentences[i]);
  }
  /// Played past the last line and stopped: the main button becomes Replay.
  bool _ended(ClipPlayback p) {
    final sentences = widget.detail.sentences;
    return !p.playing &&
        sentences.isNotEmpty &&
        p.positionMs >= sentences[_to].endMs - 250;
  }

  /// Replay from the first line (Auto on: carry on through; off: one line).
  void _replayFromStart() {
    final sentences = widget.detail.sentences;
    if (sentences.isEmpty) return;
    // Jump CC to phrase 1 immediately — don't wait for the player seek.
    final first = _from;
    setState(() => _current = first);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[first]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.3,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
    final p = widget.playback;
    if (_keepOpening) {
      final line = sentences[first];
      final auto = _auto;
      unawaited(() async {
        await p.seekToMs(0);
        if (!auto) p.stopAtEndOf(line);
        await p.play();
      }());
      return;
    }
    if (_auto) {
      unawaited(p.playFrom(sentences[first]));
    } else {
      unawaited(p.playSentence(sentences[first]));
    }
  }

  int _current = 0;
  int _maxSaved = -1;

  /// Word picked for the dictionary sheet (yellow while the sheet is open).
  ({int line, int word})? _picked;

  Future<void> _openWord(ClipSentence s, int line, int word) async {
    HapticFeedback.selectionClick();
    unawaited(widget.playback.pause());
    setState(() => _picked = (line: line, word: word));
    final words0 = s.text.trim().split(RegExp(r'\s+'));
    _log(ClipEvents.wordTapped, {
      'idx': line,
      'word_idx': word,
      'word': word < words0.length
          ? words0[word].replaceAll(RegExp(r"[^A-Za-z0-9']"), '').toLowerCase()
          : '',
      'locked': widget.gate != null && !widget.gate!.unlocked,
    });
    final gate = widget.gate;
    if (gate != null && !gate.unlocked) {
      var ok = await clipGateCheck(context, gate, trigger: 'word');
      if (!ok && mounted && gate.showCard) {
        final words = s.text.trim().split(RegExp(r'\s+'));
        final w = word < words.length ? words[word] : '';
        ok = await showClipWordLockSheet(
          context: context,
          gate: gate,
          word: w.replaceAll(RegExp(r"^[^A-Za-z0-9']+|[^A-Za-z0-9']+$"), ''),
          english: widget.english,
        );
      }
      if (!ok || !mounted) {
        if (mounted) setState(() => _picked = null);
        return;
      }
    }
    await showClipWordSheet(
      context: context,
      clipId: widget.detail.clip.id,
      sentence: s,
      wordIdx: word,
      english: widget.english,
    );
    if (mounted) setState(() => _picked = null);
  }
  final _keys = <int, GlobalKey>{};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.playback.addListener(_onPlayback);
  }

  @override
  void dispose() {
    widget.playback.removeListener(_onPlayback);
    super.dispose();
  }

  /// Free play stops a moment after the last captioned line — many lesson
  /// videos caption the first run only, then repeat without captions.
  /// Banana Originals keep playing through the outro (music / book close).
  static const _endGraceMs = 1500;

  void _onPlayback() {
    final p = widget.playback;
    final sentences = widget.detail.sentences;
    final bananaOriginal = widget.detail.clip.isBananaOriginal;
    // Skip while a replay/seek is landing: position can still read as the
    // old end-of-clip, and pausing here leaves the button on ▶ while video plays.
    if (!bananaOriginal &&
        p.playing &&
        !p.loop &&
        !p.seekPending &&
        sentences.isNotEmpty &&
        p.positionMs > sentences.last.endMs + _endGraceMs) {
      unawaited(p.pause());
    }
    // Picked scene: free play stops at its last line (the voice card then
    // offers ฟังซ้ำ / ฉากถัดไป).
    if (widget.scene != null &&
        p.playing &&
        !p.loop &&
        !p.seekPending &&
        sentences.isNotEmpty &&
        (widget.isActive?.call() ?? true) &&
        p.positionMs >= sentences[_to].endMs + 200) {
      unawaited(p.pause());
    }
    if (!mounted || !(widget.isActive?.call() ?? true)) return;
    final idx = widget.detail.indexAt(widget.playback.positionMs);
    if (idx == _current) return;
    setState(() => _current = idx);
    final ctx = _keys[idx]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.3,
        duration: const Duration(milliseconds: 250),
      );
    }
    // Watch progress: one save per new furthest line.
    if (widget.playback.playing && idx > _maxSaved) {
      _maxSaved = idx;
      final last = idx == widget.detail.sentences.length - 1;
      ref.read(clipsRepositoryProvider).saveProgress(
            widget.detail.clip.id,
            mode: ClipMode.watch,
            idx: idx,
            completed: last,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final english = widget.english;
    final style = english ? AppTheme.latin : AppTheme.thai;
    final sentences = widget.detail.sentences;
    final wordCursor = ref.watch(clipsWordCursorProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 6),
          child: Row(
            children: [
              Text(
                english ? 'Transcript' : 'บทสนทนา',
                style: style(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: ClipColors.ink,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${_to - _from + 1} ${english ? 'lines' : 'ประโยค'}',
                style: style(fontSize: 11, color: ClipColors.muted),
              ),
              const Spacer(),
              ClipToggleChip(
                label: 'Auto',
                icon: Icons.playlist_play_rounded,
                semanticsLabel: english
                    ? (_auto ? 'Auto-play on' : 'Auto-play off: one line at a time')
                    : (_auto ? 'เล่นต่อเนื่อง เปิดอยู่' : 'เล่นทีละประโยค'),
                selected: _auto,
                onTap: () => _setAuto(!_auto),
              ),
              const SizedBox(width: 8),
              ClipToggleChip(
                label: 'TH',
                semanticsLabel: english
                    ? (_thai ? 'Thai translation on' : 'Thai translation off')
                    : (_thai ? 'คำแปลไทย เปิดอยู่' : 'คำแปลไทย ปิดอยู่'),
                selected: _thai,
                onTap: () {
                  _log(ClipEvents.settingChanged,
                      {'setting': 'thai', 'value': _thai ? 'off' : 'on'});
                  setState(() => _thai = !_thai);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 2, bottom: 16),
            itemCount: sentences.isEmpty ? 0 : _to - _from + 1,
            itemBuilder: (context, k) {
              final i = _from + k;
              final s = sentences[i];
              final now = i == _current;
              final past = i < _current;
              final lineStyle = AppTheme.latin(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                height: 1.35,
                color: now
                    ? const Color(0xFF4A342A)
                    : past
                        ? const Color(0xFF7A6E66)
                        : const Color(0xFF3B2A20),
              );
              final headerAt =
                  widget.sceneHeaders.indexWhere((c) => c.fromIdx == i);
              final line = Material(
                key: _keys.putIfAbsent(i, GlobalKey.new),
                color: now ? const Color(0xFFFCF1C8) : Colors.transparent,
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _log(ClipEvents.lineTapped, {'idx': i, 'auto': _auto});
                    if (_auto) {
                      widget.playback.playFrom(s);
                    } else {
                      widget.playback.playSentence(s);
                    }
                  },
                  child: Container(
                    // Design 03: the playing line is a full-width yellow band
                    // with an accent bar on the left.
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: now ? ClipColors.yellow : Colors.transparent,
                          width: 4,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 14, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (now && wordCursor)
                          ClipKaraokeText(
                            sentence: s,
                            playback: widget.playback,
                            style: lineStyle,
                            selected: _picked?.line == i ? _picked!.word : null,
                            onWordTap: (w) => _openWord(s, i, w),
                          )
                        else
                          ClipTappableLine(
                            text: s.text,
                            style: lineStyle,
                            selected: _picked?.line == i ? _picked!.word : null,
                            highlightAt: s.highlightAt,
                            onWordTap: (w) => _openWord(s, i, w),
                          ),
                        if (_thai && s.textTh.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              s.textTh,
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
                  ),
                ),
              );
              if (headerAt < 0) return line;
              // The scene now playing gets the accent colour.
              final sceneNow = widget.sceneHeaders
                      .lastIndexWhere((c) => c.fromIdx <= _current) ==
                  headerAt;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SceneHeader(
                    label: '${english ? 'Scene' : 'ฉาก'} ${headerAt + 1} · '
                        '${widget.sceneHeaders[headerAt].label}',
                    now: sceneNow,
                    english: english,
                  ),
                  line,
                ],
              );
            },
          ),
        ),
        ListenableBuilder(
          listenable: widget.playback,
          builder: (context, _) {
            final p = widget.playback;
            final current = sentences.isEmpty ? null : sentences[_current];
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                10,
                24,
                10 + MediaQuery.paddingOf(context).bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: ClipColors.line)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _RoundIcon(
                    icon: Icons.repeat_one_rounded,
                    label: english ? 'Loop' : 'วนประโยค',
                    selected: p.loop,
                    onTap: () {
                      _log(ClipEvents.settingChanged,
                          {'setting': 'loop', 'value': p.loop ? 'off' : 'on'});
                      p.setLoop(!p.loop, sentence: current);
                    },
                  ),
                  Semantics(
                    button: true,
                    enabled: p.ready,
                    label: !p.ready
                        ? (english ? 'Loading video' : 'กำลังโหลดวิดีโอ')
                        : p.playing
                            ? 'Pause'
                            : _ended(p)
                                ? (english ? 'Replay' : 'เล่นใหม่')
                                : 'Play',
                    child: InkResponse(
                      // Disabled until the embed has loaded: a tap before
                      // that looked dead (the play waited silently).
                      onTap: !p.ready
                          ? null
                          : () => p.playing
                              ? p.pause()
                              : _ended(p)
                                  ? _replayFromStart()
                                  : p.loop
                                      ? p.play()
                                      : _auto
                                          ? _playContinuous()
                                          : _playOneLine(),
                      radius: 36,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: p.ready ? ClipColors.yellow : ClipColors.yellowSoft,
                          shape: BoxShape.circle,
                        ),
                        child: !p.ready
                            ? const Padding(
                                padding: EdgeInsets.all(18),
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: ClipColors.brown,
                                ),
                              )
                            : Icon(
                                p.playing
                                    ? Icons.pause_rounded
                                    : _ended(p)
                                        ? Icons.replay_rounded
                                        : Icons.play_arrow_rounded,
                                size: 32,
                                color: ClipColors.ink,
                              ),
                      ),
                    ),
                  ),
                  _RoundIcon(
                    icon: Icons.speed_rounded,
                    label: '${p.rate == 1 ? '1' : p.rate}×',
                    selected: p.rate != 1,
                    onTap: () {
                      final next = switch (p.rate) {
                        1.0 => 0.75,
                        0.75 => 0.5,
                        _ => 1.0,
                      };
                      _log(ClipEvents.settingChanged,
                          {'setting': 'speed', 'value': '$next'});
                      p.setRate(next);
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }


}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected ? ClipColors.yellowSoft : const Color(0xFFF5F0E8),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: ClipColors.brown, size: 22),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: AppTheme.thai(fontSize: 10, color: const Color(0xFF7A6A5A)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "ฉาก 2 · At the front desk" ─────── above a scene's first line.
class _SceneHeader extends StatelessWidget {
  const _SceneHeader({
    required this.label,
    required this.now,
    required this.english,
  });

  final String label;
  final bool now;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final color = now ? const Color(0xFFB07A00) : const Color(0xFF8A7B6E);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        child: Row(
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (english ? AppTheme.latin : AppTheme.thai)(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 1,
                color: now ? const Color(0xFFF0D58A) : ClipColors.line,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
