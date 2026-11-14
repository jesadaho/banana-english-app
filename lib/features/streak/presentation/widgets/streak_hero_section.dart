import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import 'streak_mascot.dart';
import 'streak_speech_bubble.dart';

class StreakHeroSection extends StatelessWidget {
  const StreakHeroSection({
    super.key,
    required this.motivationMessage,
  });

  final String motivationMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: StreakSpeechBubble(text: motivationMessage),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _MascotWithGlow(),
      ],
    );
  }
}

class _MascotWithGlow extends StatelessWidget {
  const _MascotWithGlow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.95),
                  AppColors.landingYellow.withValues(alpha: 0.25),
                  Colors.transparent,
                ],
                stops: const [0.35, 0.7, 1.0],
              ),
            ),
          ),
          const Positioned(
            top: 28,
            right: 52,
            child: _Sparkle(size: 14),
          ),
          const Positioned(
            top: 56,
            left: 44,
            child: _Sparkle(size: 10),
          ),
          const Positioned(
            bottom: 36,
            right: 40,
            child: _Sparkle(size: 12),
          ),
          const StreakMascot(),
        ],
      ),
    );
  }
}

class _Sparkle extends StatelessWidget {
  const _Sparkle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.auto_awesome,
      size: size,
      color: AppColors.landingYellow.withValues(alpha: 0.85),
    );
  }
}
