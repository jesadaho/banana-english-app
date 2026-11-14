import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'user_avatar.dart';

/// Map marker: circular avatar + pin tip. Shared by Emoji Speak and Foundation.
class MapProfilePin extends StatefulWidget {
  const MapProfilePin({
    super.key,
    required this.avatarSize,
    required this.borderWidth,
    required this.tipHeight,
    this.borderColor = AppColors.bananaYellow,
    this.outlineColor,
    this.shadowColor,
  });

  final double avatarSize;
  final double borderWidth;
  final double tipHeight;
  final Color borderColor;

  /// Thin outer stroke around the ring and tip. Null = no extra stroke.
  final Color? outlineColor;
  final Color? shadowColor;

  @override
  State<MapProfilePin> createState() => _MapProfilePinState();
}

class _MapProfilePinState extends State<MapProfilePin>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _bob;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _bob = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ring = widget.avatarSize + widget.borderWidth * 2;
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) {
        final dy = -4.0 + (_bob.value * 8.0);
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: ring,
            height: ring,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.borderColor,
                width: widget.borderWidth,
              ),
              boxShadow: [
                if (widget.outlineColor != null)
                  BoxShadow(
                    color: widget.outlineColor!,
                    blurRadius: 0,
                    spreadRadius: 1,
                  ),
                BoxShadow(
                  color: widget.shadowColor ??
                      AppColors.charcoal.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: UserAvatar(
                size: widget.avatarSize,
                borderWidth: 0,
                showShadow: false,
                plainBackground: true,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -1),
            child: CustomPaint(
              size: Size(widget.borderWidth * 4.2, widget.tipHeight),
              painter: _PinTipPainter(
                widget.borderColor,
                outlineColor: widget.outlineColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinTipPainter extends CustomPainter {
  const _PinTipPainter(this.color, {this.outlineColor});

  final Color color;
  final Color? outlineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    if (outlineColor != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = outlineColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PinTipPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.outlineColor != outlineColor;
}
