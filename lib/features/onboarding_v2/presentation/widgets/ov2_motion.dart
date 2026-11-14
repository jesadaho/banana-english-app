import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

abstract final class Ov2Motion {
  static const screen = Duration(milliseconds: 300);
  static const screenDx = 20.0;

  static const headlineDelay = Duration(milliseconds: 80);
  static const headline = Duration(milliseconds: 350);
  static const headlineDy = 12.0;

  static const subtitleDelay = Duration(milliseconds: 140);
  static const subtitle = Duration(milliseconds: 300);
  static const subtitleDy = 8.0;

  static const contentDelay = Duration(milliseconds: 180);
  static const content = Duration(milliseconds: 300);
  static const contentDy = 8.0;

  static const welcomeLogo = Duration(milliseconds: 300);
  static const welcomeHeroDelay = Duration(milliseconds: 50);
  static const welcomeHero = Duration(milliseconds: 500);
  static const welcomeHeroDy = 12.0;
  static const welcomeHeadlineDelay = Duration(milliseconds: 150);
  static const welcomeSubtitleDelay = Duration(milliseconds: 220);

  static const heroDelay = Duration(milliseconds: 50);
  static const hero = Duration(milliseconds: 400);
  static const heroScale = 0.95;

  /// Mic / path / notify copy (later than survey 80/140).
  static const flowHeadlineDelay = Duration(milliseconds: 150);
  static const flowDescDelay = Duration(milliseconds: 220);
  static const underlineDelay = Duration(milliseconds: 180);

  static const resultDoneDelay = Duration(milliseconds: 120);
  static const resultHeadlineDelay = Duration(milliseconds: 180);
  static const resultCardDelay = Duration(milliseconds: 300);
  static const resultCard = Duration(milliseconds: 400);
  static const resultCardDy = 16.0;
  static const resultLevelDelay = Duration(milliseconds: 400);
  static const resultDescDelay = Duration(milliseconds: 480);

  static const timeCardDelay = Duration(milliseconds: 300);
  static const timeCardStagger = Duration(milliseconds: 60);

  static const readyHero = Duration(milliseconds: 500);
  static const readyHeadlineDelay = Duration(milliseconds: 180);
  static const readyRuleDelay = Duration(milliseconds: 300);
  static const readyRule = Duration(milliseconds: 300);
  static const readyBodyDelay = Duration(milliseconds: 340);
  static const readyCloseDelay = Duration(milliseconds: 440);

  static const sectionTitle = Duration(milliseconds: 250);
  static const genderTitleDelay = Duration(milliseconds: 180);
  static const genderPillDelay = Duration(milliseconds: 220);
  static const ageTitleDelay = Duration(milliseconds: 300);
  static const agePillDelay = Duration(milliseconds: 340);

  static const pillStagger = Duration(milliseconds: 40);
  static const pillEnter = Duration(milliseconds: 280);
  static const cardStagger = Duration(milliseconds: 40);
  static const cardEnter = Duration(milliseconds: 280);

  static const press = Duration(milliseconds: 150);
  static const color = Duration(milliseconds: 180);
  static const pillScale = 0.97;
  static const cardScale = 0.98;
  static const buttonScale = 0.98;

  static const progress = Duration(milliseconds: 300);
  static const focusAfterTransition = Duration(milliseconds: 350);
  static const reduceFade = Duration(milliseconds: 120);

  static const easeOut = Curves.easeOut;
  static const easeInOut = Curves.easeInOut;
}

bool ov2ReduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

CustomTransitionPage<void> ov2Page({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: Ov2Motion.screen,
    reverseTransitionDuration: Ov2Motion.screen,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Ov2Motion.easeOut);
      final leaving = CurvedAnimation(
        parent: secondaryAnimation,
        curve: Ov2Motion.easeOut,
      );
      if (ov2ReduceMotion(context)) {
        return FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0).animate(leaving),
          child: FadeTransition(opacity: curved, child: child),
        );
      }
      final dx = Ov2Motion.screenDx / MediaQuery.sizeOf(context).width;
      return FadeTransition(
        opacity: Tween<double>(begin: 1, end: 0.92).animate(leaving),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset.zero,
            end: Offset(-dx, 0),
          ).animate(leaving),
          child: FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(dx, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

/// Fade + optional slide-up. Does not block hits while entering.
class Ov2Enter extends StatefulWidget {
  const Ov2Enter({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = Ov2Motion.content,
    this.translateY = Ov2Motion.contentDy,
    this.scaleFrom = 1,
    this.scaleAlignment = Alignment.center,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double translateY;
  final double scaleFrom;
  final Alignment scaleAlignment;

  @override
  State<Ov2Enter> createState() => _Ov2EnterState();
}

class _Ov2EnterState extends State<Ov2Enter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ov2ReduceMotion(context)) {
        _controller.duration = Ov2Motion.reduceFade;
        _controller.forward();
        return;
      }
      _timer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _controller, curve: Ov2Motion.easeOut);
    final reduce = ov2ReduceMotion(context);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        final t = curved.value;
        final dy = reduce ? 0.0 : (1 - t) * widget.translateY;
        final scale = reduce
            ? 1.0
            : widget.scaleFrom + (1 - widget.scaleFrom) * t;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(
              scale: scale,
              alignment: widget.scaleAlignment,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Yellow rule that draws left → right (`scaleX` 0 → 1).
class Ov2RuleDraw extends StatefulWidget {
  const Ov2RuleDraw({
    super.key,
    required this.child,
    this.delay = Ov2Motion.readyRuleDelay,
    this.duration = Ov2Motion.readyRule,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  @override
  State<Ov2RuleDraw> createState() => _Ov2RuleDrawState();
}

class _Ov2RuleDrawState extends State<Ov2RuleDraw>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ov2ReduceMotion(context)) {
        _controller.value = 1;
        return;
      }
      _timer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _controller, curve: Ov2Motion.easeOut);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        return Transform.scale(
          scaleX: curved.value,
          alignment: Alignment.centerLeft,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class Ov2Pressable extends StatefulWidget {
  const Ov2Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = Ov2Motion.cardScale,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool enabled;

  @override
  State<Ov2Pressable> createState() => _Ov2PressableState();
}

class _Ov2PressableState extends State<Ov2Pressable> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down == value || !widget.enabled) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = ov2ReduceMotion(context);
    final scale = !reduce && _down ? widget.scale : 1.0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? (_) => _setDown(true) : null,
      onTapUp: widget.enabled ? (_) => _setDown(false) : null,
      onTapCancel: widget.enabled ? () => _setDown(false) : null,
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedScale(
        scale: scale,
        duration: Ov2Motion.press,
        curve: Ov2Motion.easeOut,
        child: widget.child,
      ),
    );
  }
}
