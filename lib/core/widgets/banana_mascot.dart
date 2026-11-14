import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../features/chat_room/domain/chat_character_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class BananaMascot extends StatelessWidget {
  const BananaMascot({
    super.key,
    required this.state,
    this.size = 180,
  });

  final ChatCharacterState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _backgroundColor,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          _buildMascotBody(),
          if (state == ChatCharacterState.thinking)
            Positioned(
              top: 16,
              right: 20,
              child: _ThinkingDots(),
            ),
          if (state == ChatCharacterState.preparingSpeech)
            Positioned(
              bottom: 18,
              child: _PulsingRing(size: size * 0.72),
            ),
        ],
      ),
    );
  }

  Color get _backgroundColor {
    return switch (state) {
      ChatCharacterState.idle => AppColors.bananaYellow.withValues(alpha: 0.3),
      ChatCharacterState.preparingMic =>
        AppColors.micPreparingOrange.withValues(alpha: 0.15),
      ChatCharacterState.listening =>
        AppColors.listeningRed.withValues(alpha: 0.15),
      ChatCharacterState.thinking =>
        AppColors.thinkingBlue.withValues(alpha: 0.15),
      ChatCharacterState.preparingSpeech =>
        AppColors.bananaYellow.withValues(alpha: 0.25),
      ChatCharacterState.speaking =>
        AppColors.bananaYellow.withValues(alpha: 0.5),
    };
  }

  Widget _buildMascotBody() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '🍌',
          style: AppTheme.emoji(size * 0.35),
        ),
        const SizedBox(height: 4),
        Text(
          _stateLabel,
          style: TextStyle(
            fontSize: size * 0.08,
            color: AppColors.mutedGray,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String get _stateLabel {
    return switch (state) {
      ChatCharacterState.idle => 'พร้อมคุย',
      ChatCharacterState.preparingMic => 'เตรียมไมค์...',
      ChatCharacterState.listening => 'กำลังฟัง...',
      ChatCharacterState.thinking => 'กำลังคิด...',
      ChatCharacterState.preparingSpeech => 'เตรียมเสียง...',
      ChatCharacterState.speaking => 'กำลังพูด...',
    };
  }
}

class _PulsingRing extends StatefulWidget {
  const _PulsingRing({required this.size});

  final double size;

  @override
  State<_PulsingRing> createState() => _PulsingRingState();
}

class _PulsingRingState extends State<_PulsingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 0.92 + (_controller.value * 0.08);
        final opacity = 0.25 + (_controller.value * 0.35);
        return Transform.scale(
          scale: scale,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.bananaYellow.withValues(alpha: opacity),
                width: 2,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ThinkingDots extends StatefulWidget {
  @override
  State<_ThinkingDots> createState() => _ThinkingDotsState();
}

class _ThinkingDotsState extends State<_ThinkingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.2;
            final value = (_controller.value - delay).clamp(0.0, 1.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color:
                    AppColors.thinkingBlue.withValues(alpha: 0.3 + value * 0.7),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

/// Placeholder for future Lottie integration.
class BananaLottieMascot extends StatelessWidget {
  const BananaLottieMascot({
    super.key,
    required this.assetPath,
    this.size = 180,
  });

  final String assetPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      repeat: true,
      errorBuilder: (context, error, stackTrace) {
        return BananaMascot(
          state: ChatCharacterState.idle,
          size: size,
        );
      },
    );
  }
}
