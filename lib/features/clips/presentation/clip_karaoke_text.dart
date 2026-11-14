import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../domain/clip_models.dart';
import '../domain/word_timing.dart';
import 'clip_playback.dart';
import 'clip_tappable_line.dart';
import 'clips_style.dart';

/// The current transcript line with a cursor on the word being read.
/// The player reports its position every ~200 ms; between reports the time
/// is extrapolated with a ticker so the cursor moves smoothly.
class ClipKaraokeText extends StatefulWidget {
  const ClipKaraokeText({
    super.key,
    required this.sentence,
    required this.playback,
    required this.style,
    this.onWordTap,
    this.selected,
  });

  final ClipSentence sentence;
  final ClipPlayback playback;
  final TextStyle style;
  final ValueChanged<int>? onWordTap;
  final int? selected;

  @override
  State<ClipKaraokeText> createState() => _ClipKaraokeTextState();
}

class _ClipKaraokeTextState extends State<ClipKaraokeText>
    with SingleTickerProviderStateMixin {
  late List<WordSpan> _spans = estimateWordSpans(widget.sentence);
  late final Ticker _ticker = createTicker((_) => _update());
  int _anchorMs = 0;
  DateTime _anchorAt = DateTime.now();
  int _word = -1;

  @override
  void initState() {
    super.initState();
    _anchor();
    widget.playback.addListener(_anchor);
    _ticker.start();
  }

  @override
  void didUpdateWidget(covariant ClipKaraokeText old) {
    super.didUpdateWidget(old);
    if (old.sentence != widget.sentence) _spans = estimateWordSpans(widget.sentence);
    if (old.playback != widget.playback) {
      old.playback.removeListener(_anchor);
      widget.playback.addListener(_anchor);
    }
  }

  @override
  void dispose() {
    widget.playback.removeListener(_anchor);
    _ticker.dispose();
    super.dispose();
  }

  void _anchor() {
    final p = widget.playback.positionMs;
    if (p != _anchorMs) {
      _anchorMs = p;
      _anchorAt = DateTime.now();
    }
    _update();
  }

  void _update() {
    final p = widget.playback;
    var ms = _anchorMs;
    if (p.playing) {
      // Don't run more than one poll ahead of the last real position.
      final ahead = DateTime.now().difference(_anchorAt).inMilliseconds.clamp(0, 400);
      ms += (ahead * p.rate).round();
    }
    final w = wordIndexAt(_spans, ms);
    if (w != _word && mounted) setState(() => _word = w);
  }

  TextStyle? _wordStyle(int i) => i == _word
      ? const TextStyle(backgroundColor: ClipColors.yellow, color: ClipColors.ink)
      : i > _word
          ? const TextStyle(color: Color(0xFF8C7B6B))
          : null;

  @override
  Widget build(BuildContext context) {
    return ClipTappableLine(
      text: widget.sentence.text,
      style: widget.style,
      styleFor: _wordStyle,
      selected: widget.selected,
      highlightAt: widget.sentence.highlightAt,
      onWordTap: widget.onWordTap ?? (_) {},
    );
  }
}
