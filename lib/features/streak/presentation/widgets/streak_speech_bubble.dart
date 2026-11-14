import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

enum StreakBubbleTailDirection { left, bottom }

class StreakSpeechBubble extends StatelessWidget {
  const StreakSpeechBubble({
    super.key,
    required this.text,
    this.tailDirection = StreakBubbleTailDirection.bottom,
  });

  final String text;
  final StreakBubbleTailDirection tailDirection;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (tailDirection == StreakBubbleTailDirection.left)
          Positioned(
            left: -8,
            top: 0,
            bottom: 0,
            child: Align(
              alignment: Alignment.centerLeft,
              child: CustomPaint(
                size: const Size(14, 18),
                painter: _SideBubbleTailPainter(
                  fillColor: AppColors.white,
                  borderColor: AppColors.cardBorder,
                ),
              ),
            ),
          )
        else
          Positioned(
            left: 0,
            right: 0,
            bottom: -8,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: CustomPaint(
                size: const Size(18, 14),
                painter: _BottomBubbleTailPainter(
                  fillColor: AppColors.white,
                  borderColor: AppColors.cardBorder,
                ),
              ),
            ),
          ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            18,
          ),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.charcoal.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: SizedBox(
              width: double.infinity,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '“',
                      style: AppTheme.latin(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.landingYellow,
                        height: 1.45,
                      ),
                    ),
                    TextSpan(
                      text: text,
                      style: AppTheme.thai(
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: AppColors.charcoal,
                      ),
                    ),
                    TextSpan(
                      text: '”',
                      style: AppTheme.latin(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.landingYellow,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SideBubbleTailPainter extends CustomPainter {
  const _SideBubbleTailPainter({
    required this.fillColor,
    required this.borderColor,
  });

  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height * 0.5)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BottomBubbleTailPainter extends CustomPainter {
  const _BottomBubbleTailPainter({
    required this.fillColor,
    required this.borderColor,
  });

  final Color fillColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.5, size.height)
      ..lineTo(size.width, 0)
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
