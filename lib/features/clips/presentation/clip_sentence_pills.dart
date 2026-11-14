import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'clips_style.dart';

enum PillState { todo, current, good, bad }

/// Row of sentence numbers (Parroto style): jump to any line, see results.
/// Keeps the current line scrolled into view.
class ClipSentencePills extends StatefulWidget {
  const ClipSentencePills({
    super.key,
    required this.count,
    required this.stateOf,
    required this.onTap,
  });

  final int count;
  final PillState Function(int index) stateOf;
  final ValueChanged<int> onTap;

  @override
  State<ClipSentencePills> createState() => _ClipSentencePillsState();
}

class _ClipSentencePillsState extends State<ClipSentencePills> {
  static const _size = 29.0;
  static const _gap = 6.0;
  static const _pad = 16.0;

  final _scroll = ScrollController();
  int _current = -1;

  int get _currentIndex {
    for (var i = 0; i < widget.count; i++) {
      if (widget.stateOf(i) == PillState.current) return i;
    }
    return -1;
  }

  void _reveal() {
    final i = _currentIndex;
    if (i < 0 || i == _current) return;
    _current = i;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final pos = _scroll.position;
      // Centre the current pill when possible.
      final target =
          _pad + i * (_size + _gap) + _size / 2 - pos.viewportDimension / 2;
      _scroll.animateTo(
        target.clamp(0.0, pos.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _reveal();
    return SizedBox(
      height: 38,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: _pad, vertical: 4),
        itemCount: widget.count,
        separatorBuilder: (context, index) => const SizedBox(width: _gap),
        itemBuilder: (context, i) {
          final s = widget.stateOf(i);
          final (bg, fg, depth) = switch (s) {
            PillState.current => (ClipColors.brown, Colors.white, null),
            PillState.good => (
                const Color(0xFF43A658),
                Colors.white,
                const Color(0xFF2E8542)
              ),
            PillState.bad => (
                const Color(0xFFE5675C),
                Colors.white,
                const Color(0xFFC24D43)
              ),
            PillState.todo => (ClipColors.chip, const Color(0xFF8A7766), null),
          };
          return Semantics(
            button: true,
            label: 'Line ${i + 1}',
            child: InkResponse(
              onTap: () => widget.onTap(i),
              radius: 18,
              child: Container(
                width: _size,
                height: _size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  boxShadow: depth == null
                      ? null
                      : [BoxShadow(color: depth, offset: const Offset(0, 2))],
                ),
                child: s == PillState.good || s == PillState.bad
                    ? CustomPaint(
                        // Stroke marks (round caps) so they sit with the
                        // IBM Plex numerals instead of Material's glyphs.
                        size: Size.square(s == PillState.good ? 16 : 14),
                        painter: _PillMark(
                          color: fg,
                          cross: s == PillState.bad,
                        ),
                      )
                    : Text(
                        '${i + 1}',
                        style: AppTheme.latin(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Check (good) or cross (bad) drawn on a 24-unit grid, stroke 3, round caps
/// and joins - same shapes as the video-clips mock.
class _PillMark extends CustomPainter {
  const _PillMark({required this.color, required this.cross});

  final Color color;
  final bool cross;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    if (cross) {
      path
        ..moveTo(6 * k, 6 * k)
        ..lineTo(18 * k, 18 * k)
        ..moveTo(6 * k, 18 * k)
        ..lineTo(18 * k, 6 * k);
    } else {
      path
        ..moveTo(4 * k, 12 * k)
        ..lineTo(9 * k, 17 * k)
        ..lineTo(20 * k, 6 * k);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PillMark old) => old.color != color || old.cross != cross;
}
