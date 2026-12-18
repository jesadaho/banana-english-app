import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/clip_models.dart';
import '../domain/word_timing.dart';
import 'clip_playback.dart';
import 'clips_style.dart';

/// English karaoke line plus the Thai line, drawn on a Banana Original.
/// Word times come from the caption file; otherwise the line is split by length.
class ClipKaraokeCaption extends StatefulWidget {
  const ClipKaraokeCaption({
    super.key,
    required this.sentences,
    required this.playback,
  });

  final List<ClipSentence> sentences;
  final ClipPlayback playback;

  @override
  State<ClipKaraokeCaption> createState() => _ClipKaraokeCaptionState();
}

class _ClipKaraokeCaptionState extends State<ClipKaraokeCaption>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _update());
  int _anchorMs = 0;
  DateTime _anchorAt = DateTime.now();
  int _shownMs = 0;

  @override
  void initState() {
    super.initState();
    _anchor();
    widget.playback.addListener(_anchor);
    _ticker.start();
  }

  @override
  void didUpdateWidget(covariant ClipKaraokeCaption old) {
    super.didUpdateWidget(old);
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
      final ahead = DateTime.now().difference(_anchorAt).inMilliseconds.clamp(0, 400);
      ms += (ahead * p.rate).round();
    }
    if (ms != _shownMs && mounted) setState(() => _shownMs = ms);
  }

  ClipSentence? _lineAt(int ms) {
    for (final s in widget.sentences) {
      if (ms >= s.startMs && ms < s.endMs) return s;
    }
    return null;
  }

  List<WordSpan> _spans(ClipSentence s) {
    if (s.words.isEmpty) return estimateWordSpans(s);
    return [
      for (final w in s.words) WordSpan(w.text, w.startMs, w.endMs),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final line = _lineAt(_shownMs);
    if (line == null) return const SizedBox.shrink();
    final spans = _spans(line);
    final word = wordIndexAt(spans, _shownMs);
    final shadow = const [
      Shadow(color: Color(0xCC000000), blurRadius: 8),
      Shadow(color: Color(0xE6000000), offset: Offset(0, 1)),
    ];
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  for (var i = 0; i < spans.length; i++) ...[
                    if (i > 0) const TextSpan(text: ' '),
                    TextSpan(
                      text: spans[i].word,
                      style: TextStyle(
                        color: i == word
                            ? ClipColors.yellow
                            : i < word
                                ? Colors.white
                                : const Color(0xB3FFFFFF),
                      ),
                    ),
                  ],
                ],
              ),
              textAlign: TextAlign.center,
              style: AppTheme.latin(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                height: 1.25,
                color: Colors.white,
              ).copyWith(shadows: shadow),
            ),
            if (line.textTh.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                line.textTh,
                textAlign: TextAlign.center,
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: const Color(0xFFF4E6C4),
                ).copyWith(shadows: shadow),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
