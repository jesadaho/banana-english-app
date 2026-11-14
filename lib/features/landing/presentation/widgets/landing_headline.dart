import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class LandingHeadline extends ConsumerWidget {
  const LandingHeadline({super.key});

  static const _bananaAsset = 'assets/images/loading/banana.webp';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(contentLocaleProvider);
    final isEn = ContentLocaleResolver.isEnglish(locale);
    final width = MediaQuery.sizeOf(context).width;
    final headlineSize = (width * 0.082).clamp(24.0, 30.0);
    final headlineStyle = AppTheme.h1(
      english: isEn,
      fontSize: headlineSize,
      color: AppColors.landingBrown,
      height: 1.22,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned(
                top: -6,
                left: 4,
                child: _LandingSpark(
                  size: headlineSize * 0.72,
                  color: AppColors.landingYellow,
                ),
              ),
              Positioned(
                bottom: -4,
                right: 0,
                child: Image.asset(
                  _bananaAsset,
                  width: headlineSize * 0.95,
                  height: headlineSize * 0.95,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Text(
                    '🍌',
                    style: AppTheme.emoji(headlineSize * 0.85),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ContentLocaleResolver.landingHeadlineLine1(locale),
                    textAlign: TextAlign.center,
                    style:
                        headlineStyle.copyWith(color: AppColors.landingBrown),
                  ),
                  Text(
                    ContentLocaleResolver.landingHeadlineLine2(locale),
                    textAlign: TextAlign.center,
                    style:
                        headlineStyle.copyWith(color: AppColors.landingYellow),
                  ),
                  Text(
                    ContentLocaleResolver.landingHeadlineLine3(locale),
                    textAlign: TextAlign.center,
                    style:
                        headlineStyle.copyWith(color: AppColors.landingBrown),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text.rich(
          TextSpan(
            style: AppTheme.body(
              english: isEn,
              color: AppColors.textBody,
              height: 1.5,
            ),
            children: [
              TextSpan(
                text: ContentLocaleResolver.landingSubtitlePrefix(locale),
              ),
              TextSpan(
                text: 'Banana English',
                style: AppTheme.h2(
                  english: true,
                  color: AppColors.landingYellow,
                  height: 1.5,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _LandingSpark extends StatelessWidget {
  const _LandingSpark({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LandingSparkPainter(color: color),
      ),
    );
  }
}

class _LandingSparkPainter extends CustomPainter {
  _LandingSparkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.11
      ..strokeCap = StrokeCap.round;

    final origin = Offset(size.width * 0.62, size.height * 0.78);
    const angles = [-2.35, -1.85, -1.35];
    final length = size.width * 0.48;

    for (final angle in angles) {
      final end = origin +
          Offset(
            math.cos(angle) * length,
            math.sin(angle) * length,
          );
      canvas.drawLine(origin, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LandingSparkPainter oldDelegate) =>
      oldDelegate.color != color;
}
