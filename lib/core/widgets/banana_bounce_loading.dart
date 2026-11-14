import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Banana bobbing up/down with a scaling floor shadow — used as app loading.
class BananaBounceLoading extends StatefulWidget {
  const BananaBounceLoading({
    super.key,
    this.size = 120,
  });

  final double size;

  static const bananaAsset = 'assets/images/loading/banana.webp';
  static const shadowAsset = 'assets/images/loading/shadow.webp';

  @override
  State<BananaBounceLoading> createState() => _BananaBounceLoadingState();
}

class _BananaBounceLoadingState extends State<BananaBounceLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final bananaSize = size * 0.72;
    final bounce = size * 0.14;

    return SizedBox(
      width: size,
      height: size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_controller.value);
          // t=0 at bottom, t=1 at top
          final dy = -bounce * t;
          final shadowScale = 1.0 - (0.42 * t);
          final shadowOpacity = 0.95 - (0.55 * t);

          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                bottom: size * 0.08,
                child: Opacity(
                  opacity: shadowOpacity.clamp(0.15, 1.0),
                  child: Transform.scale(
                    scaleX: shadowScale,
                    scaleY: math.max(0.45, shadowScale * 0.9),
                    child: Image.asset(
                      BananaBounceLoading.shadowAsset,
                      width: size * 0.7,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: size * 0.18,
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Image.asset(
                    BananaBounceLoading.bananaAsset,
                    width: bananaSize,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
