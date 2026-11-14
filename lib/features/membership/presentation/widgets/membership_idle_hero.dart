import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../membership_theme.dart';

const _assetDir = 'assets/images/membership';

/// Idle Teacher Bee hero from `promax-idle/idle.css` (Pro Max: bee + orbiting
/// bananas on a gold stage; Pro: bee + pulsing sparkles on a blue stage).
class MembershipIdleHero extends StatefulWidget {
  const MembershipIdleHero({super.key, required this.plan, this.height = 235});

  final MembershipPlan plan;
  final double height;

  @override
  State<MembershipIdleHero> createState() => _MembershipIdleHeroState();
}

class _MembershipIdleHeroState extends State<MembershipIdleHero>
    with TickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  late final AnimationController _sparkle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _float.stop();
      _sparkle.stop();
    } else {
      if (!_float.isAnimating) _float.repeat();
      if (!_sparkle.isAnimating) _sparkle.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    _sparkle.dispose();
    super.dispose();
  }

  /// CSS `ease-in-out` keyframe 0% → 50% → 100% between [a] and [b].
  static double _wave(double t, double a, double b) {
    final phase = t < 0.5 ? t * 2 : (1 - t) * 2;
    final eased = Curves.easeInOut.transform(phase);
    return a + (b - a) * eased;
  }

  @override
  Widget build(BuildContext context) {
    final isPro = widget.plan == MembershipPlan.pro;
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRect(
        child: ColoredBox(
          color: MembershipColors.background,
          child: LayoutBuilder(builder: (context, box) {
            const stage = 220.0 * 0.85;
            final stageLeft = (box.maxWidth - stage) / 2;
            final stageTop = box.maxHeight * 0.55 - stage / 2;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      widthFactor: isPro ? 0.77 : 0.85,
                      child: Image.asset(
                        isPro
                            ? '$_assetDir/pro_idle_background.webp'
                            : '$_assetDir/promax_idle_background.webp',
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: stageLeft,
                  top: stageTop,
                  width: stage,
                  height: stage,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_float, _sparkle]),
                    builder: (context, _) => _stage(stage, isPro),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _stage(double size, bool isPro) {
    final t = _float.value;
    final floatY = _wave(t, 3, -5);
    final children = <Widget>[
      Positioned(
        left: size * 0.155,
        top: size * 0.13,
        width: size * 0.69,
        height: size * 0.69,
        child: Transform.translate(
          offset: Offset(0, floatY),
          child: Image.asset(
            isPro
                ? '$_assetDir/pro_idle_character.webp'
                : '$_assetDir/promax_idle_character.webp',
            fit: BoxFit.contain,
          ),
        ),
      ),
    ];
    if (isPro) {
      const spots = [
        (left: 0.10, top: 0.24, size: 9.0, delay: 0.0),
        (left: 0.86, top: 0.38, size: 7.0, delay: 1 / 3),
        (left: 0.18, top: 0.80, size: 6.0, delay: 2 / 3),
      ];
      for (final s in spots) {
        final p = (_sparkle.value + s.delay) % 1;
        final scale = _wave(p, 0.7, 1.25);
        final opacity = _wave(p, 0.5, 1);
        children.add(Positioned(
          left: size * s.left,
          top: size * s.top,
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              child: CustomPaint(
                size: Size.square(s.size),
                painter: _SparklePainter(),
              ),
            ),
          ),
        ));
      }
    } else {
      Widget banana(String file, double phase) {
        final p = (t + phase) % 1;
        return Transform.translate(
          offset: Offset(0, _wave(p, 3, -5)),
          child: Transform.rotate(
            angle: _wave(p, -5, 5) * math.pi / 180,
            child: Image.asset('$_assetDir/$file', fit: BoxFit.contain),
          ),
        );
      }

      children
        ..add(Positioned(
          left: size * 0.01,
          top: size * 0.24,
          width: size * 0.23,
          height: size * 0.23,
          child: banana('promax_idle_banana_left.webp', 0),
        ))
        ..add(Positioned(
          right: 0,
          top: size * 0.20,
          width: size * 0.23,
          height: size * 0.23,
          child: banana('promax_idle_banana_right.webp', 0.5),
        ));
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }
}

class _SparklePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w * 0.62, h * 0.38)
      ..lineTo(w, h * 0.5)
      ..lineTo(w * 0.62, h * 0.62)
      ..lineTo(w * 0.5, h)
      ..lineTo(w * 0.38, h * 0.62)
      ..lineTo(0, h * 0.5)
      ..lineTo(w * 0.38, h * 0.38)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF61DFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawPath(path, Paint()..color = const Color(0xFFAAF7FF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
