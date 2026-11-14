import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/session_result_tier.dart';

class SessionResultHeader extends StatelessWidget {
  const SessionResultHeader({
    super.key,
    required this.score,
    required this.missionTitle,
    required this.totalHeight,
    this.horizontalInset = AppSpacing.md,
    this.showCharacter = true,
    this.characterSlotWidth = 162,
  });

  final int score;
  final String missionTitle;
  final double totalHeight;
  final double horizontalInset;
  final bool showCharacter;
  final double characterSlotWidth;

  @override
  Widget build(BuildContext context) {
    final textLeft = horizontalInset + characterSlotWidth;
    final maxBubbleWidth =
        MediaQuery.sizeOf(context).width - textLeft - horizontalInset;

    return SizedBox(
      height: totalHeight,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (showCharacter)
            Positioned(
              left: horizontalInset,
              bottom: 0,
              width: characterSlotWidth,
              height: totalHeight,
              child: SessionResultCharacter(
                score: score,
                height: totalHeight,
              ),
            ),
          Positioned(
            top: 0,
            bottom: 0,
            left: textLeft,
            right: horizontalInset,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    score >= 70 ? 'MISSION\nACCOMPLISHED!' : 'KEEP\nLEARNING',
                    style: AppTheme.latin(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.landingBrown,
                      height: 1.15,
                    ).copyWith(letterSpacing: 0.3),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _MissionSpeechBubble(
                    missionTitle: missionTitle,
                    maxWidth: maxBubbleWidth,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SessionResultCharacter extends StatelessWidget {
  const SessionResultCharacter({
    super.key,
    required this.score,
    required this.height,
  });

  final int score;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tier = SessionResultTier.forScore(score);

    return Image.asset(
      tier.targetCharacterAsset,
      height: height,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      errorBuilder: (_, __, ___) => Image.asset(
        tier.placeholderCharacterAsset,
        height: height,
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
      ),
    );
  }
}

class _MissionSpeechBubble extends StatelessWidget {
  const _MissionSpeechBubble({
    required this.missionTitle,
    required this.maxWidth,
  });

  final String missionTitle;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -8,
              top: 0,
              bottom: 0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: CustomPaint(
                  size: const Size(12, 16),
                  painter: const _LeftBubbleTailPainter(
                    fillColor: AppColors.white,
                    borderColor: AppColors.cardBorder,
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.charcoal.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '"$missionTitle"',
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.charcoal,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeftBubbleTailPainter extends CustomPainter {
  const _LeftBubbleTailPainter({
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
  bool shouldRepaint(covariant _LeftBubbleTailPainter oldDelegate) =>
      fillColor != oldDelegate.fillColor ||
      borderColor != oldDelegate.borderColor;
}
