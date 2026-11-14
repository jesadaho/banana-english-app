import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Compact pulsing bars shown while remote TTS is loading.
class TtsLoadingIndicator extends StatefulWidget {
  const TtsLoadingIndicator({
    super.key,
    this.barCount = 5,
    this.maxHeight = 16,
    this.color = AppColors.bananaYellow,
  });

  final int barCount;
  final double maxHeight;
  final Color color;

  @override
  State<TtsLoadingIndicator> createState() => _TtsLoadingIndicatorState();
}

class _TtsLoadingIndicatorState extends State<TtsLoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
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
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(widget.barCount, (index) {
            final phase = (_controller.value + index * 0.15) % 1.0;
            final height =
                4 + sin(phase * pi * 2).abs() * (widget.maxHeight - 4);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 3,
              height: height,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: 0.55 + phase * 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}
