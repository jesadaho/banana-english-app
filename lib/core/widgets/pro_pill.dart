import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Gold "👑 PRO" pill — same look as the Pro game tiles (Games tab).
class ProPill extends StatelessWidget {
  const ProPill({super.key, this.compact = false, this.semanticsLabel});

  final bool compact;
  final String? semanticsLabel;

  /// Card frame that goes with the pill.
  static const frameColor = Color(0xFFFFC107);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel ?? 'Pro',
      excludeSemantics: true,
      child: Container(
        height: compact ? 20 : 24,
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFD54F), Color(0xFFFFB300)],
          ),
          borderRadius: BorderRadius.circular(99),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: Size(compact ? 11 : 13, compact ? 11 : 13),
              painter: _CrownPainter(),
            ),
            const SizedBox(width: 4),
            Text(
              'PRO',
              style: AppTheme.latin(
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                color: const Color(0xFF5D4037),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 17, size.height / 16);
    final paint = Paint()
      ..color = const Color(0xFF5D4037)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(1.8, 5.5)
      ..quadraticBezierTo(1.6, 4.6, 2.5, 4.9)
      ..lineTo(5, 7.5)
      ..lineTo(7.7, 2.6)
      ..quadraticBezierTo(8.5, 1.2, 9.3, 2.6)
      ..lineTo(12, 7.5)
      ..lineTo(14.5, 4.9)
      ..quadraticBezierTo(15.4, 4.6, 15.2, 5.5)
      ..lineTo(14, 12.3)
      ..quadraticBezierTo(13.9, 13, 13.3, 13)
      ..lineTo(3.7, 13)
      ..quadraticBezierTo(3.1, 13, 3, 12.3)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3, 14, 11, 1.5),
        const Radius.circular(0.75),
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
