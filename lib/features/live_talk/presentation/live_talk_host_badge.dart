import 'package:flutter/material.dart';

import '../domain/live_talk_room.dart';

/// Host-level mark beside a name (badge v4, live-talk-host-review):
/// rounded square; adaptive dark/light palettes via [darkBackground].
/// One shield family: Trainee dot · Host four-point star · Official check.
/// 16px minimum: smaller, the shield details stop reading.
class HostLevelDot extends StatelessWidget {
  const HostLevelDot({
    super.key,
    required this.level,
    this.size = 16,
    this.darkBackground = false,
  });

  final LiveTalkHostLevel level;
  final double size;

  /// Dark room surface; list cards retain their light badge palette.
  final bool darkBackground;

  @override
  Widget build(BuildContext context) {
    if (level == LiveTalkHostLevel.none) return const SizedBox.shrink();
    final (Color bg, Color ink, String label) = switch (level) {
      LiveTalkHostLevel.official => (
        darkBackground ? const Color(0xFF42351B) : const Color(0xFFFFF1C2),
        darkBackground ? const Color(0xFFFFE09A) : const Color(0xFF825900),
        'Official Host',
      ),
      LiveTalkHostLevel.host => (
        darkBackground ? const Color(0xFF30274D) : const Color(0xFFEEE8FF),
        darkBackground ? const Color(0xFFCEBEFF) : const Color(0xFF5E48B3),
        'Host',
      ),
      _ => (
        darkBackground ? const Color(0xFF193D32) : const Color(0xFFE0F3EB),
        darkBackground ? const Color(0xFFA5E1C0) : const Color(0xFF237458),
        'Host Trainee',
      ),
    };
    final side = size < 16 ? 16.0 : size;
    return Semantics(
      label: label,
      child: Container(
        width: side,
        height: side,
        decoration: BoxDecoration(
          color: bg,
          // 11/32 corner, as in the SVG set.
          borderRadius: BorderRadius.circular(side * 0.34),
        ),
        child: CustomPaint(
          painter: _HostShieldPainter(level: level, ink: ink),
        ),
      ),
    );
  }
}

/// Uses the same 32-unit geometry as the approved SVG mock.
class _HostShieldPainter extends CustomPainter {
  const _HostShieldPainter({required this.level, required this.ink});

  final LiveTalkHostLevel level;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32, size.height / 32);
    canvas.translate(4, 4);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final shield = Path()
      ..moveTo(12, 3)
      ..lineTo(20, 6)
      ..lineTo(20, 11)
      ..cubicTo(20, 16, 16, 19, 12, 21)
      ..cubicTo(8, 19, 4, 16, 4, 11)
      ..lineTo(4, 6)
      ..close();
    canvas.drawPath(shield, stroke);
    final fill = Paint()..color = ink;
    switch (level) {
      case LiveTalkHostLevel.trainee:
        canvas.drawCircle(const Offset(12, 11.5), 1.7, fill);
        break;
      case LiveTalkHostLevel.host:
        final star = Path()
          ..moveTo(12, 7)
          ..lineTo(13.5, 10.5)
          ..lineTo(17, 12)
          ..lineTo(13.5, 13.5)
          ..lineTo(12, 17)
          ..lineTo(10.5, 13.5)
          ..lineTo(7, 12)
          ..lineTo(10.5, 10.5)
          ..close();
        canvas.drawPath(star, fill);
        break;
      case LiveTalkHostLevel.official:
        canvas.drawPath(
          Path()
            ..moveTo(8.5, 11.5)
            ..lineTo(11, 14)
            ..lineTo(15.5, 9),
          stroke,
        );
        break;
      case LiveTalkHostLevel.none:
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HostShieldPainter oldDelegate) =>
      oldDelegate.level != level || oldDelegate.ink != ink;
}
