import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../domain/clip_models.dart';
import 'clips_style.dart';

/// A transcript line whose words can be tapped (→ dictionary sheet).
/// [selected] word gets the yellow "picked" background.
class ClipTappableLine extends StatefulWidget {
  const ClipTappableLine({
    super.key,
    required this.text,
    required this.style,
    required this.onWordTap,
    this.selected,
    this.styleFor,
    this.highlightAt,
  });

  final String text;
  final TextStyle style;
  final ValueChanged<int> onWordTap;
  final int? selected;

  /// Optional per-word style (e.g. karaoke colours) merged under selection.
  final TextStyle? Function(int wordIdx)? styleFor;

  /// The Gemini phrase/pattern highlight covering the word, if any.
  /// Coloured only (mint pattern, lime phrase); explained on tap.
  final ClipHighlight? Function(int wordIdx)? highlightAt;

  @override
  State<ClipTappableLine> createState() => _ClipTappableLineState();
}

class _ClipTappableLineState extends State<ClipTappableLine> {
  List<String> _words = const [];
  List<TapGestureRecognizer> _taps = const [];

  @override
  void initState() {
    super.initState();
    _rebuild();
  }

  @override
  void didUpdateWidget(covariant ClipTappableLine old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      _dispose();
      _rebuild();
    }
  }

  void _rebuild() {
    _words = widget.text.trim().split(RegExp(r'\s+'))..removeWhere((w) => w.isEmpty);
    _taps = [
      for (var i = 0; i < _words.length; i++)
        TapGestureRecognizer()..onTap = () => widget.onWordTap(i),
    ];
  }

  void _dispose() {
    for (final t in _taps) {
      t.dispose();
    }
  }

  @override
  void dispose() {
    _dispose();
    super.dispose();
  }

  TextStyle? _styleFor(int i) {
    var style = widget.styleFor?.call(i) ?? const TextStyle();
    final h = widget.highlightAt?.call(i);
    if (h != null && i != widget.selected) {
      style = style.merge(_hlStyle(h));
    }
    if (i == widget.selected) {
      style = style.merge(
        const TextStyle(
          backgroundColor: ClipColors.yellow,
          color: ClipColors.ink,
        ),
      );
    }
    return style;
  }

  static TextStyle _hlStyle(ClipHighlight h) => TextStyle(
        backgroundColor: h.isPattern ? ClipColors.patternSoft : ClipColors.phraseSoft,
        color: h.isPattern ? ClipColors.patternInk : ClipColors.phraseInk,
      );

  /// Space between two words of the same highlight keeps its colour,
  /// so "grab a bite" reads as one block.
  TextStyle? _gapStyle(int i) {
    final f = widget.highlightAt;
    if (f == null) return null;
    final a = f(i - 1), b = f(i);
    if (a == null || !identical(a, b)) return null;
    if (i == widget.selected || i - 1 == widget.selected) return null;
    return _hlStyle(a);
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < _words.length; i++) ...[
            if (i > 0) TextSpan(text: ' ', style: _gapStyle(i)),
            TextSpan(
              text: _words[i],
              recognizer: _taps[i],
              style: _styleFor(i),
            ),
          ],
        ],
      ),
      style: widget.style,
    );
  }
}
