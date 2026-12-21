import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Lesson-end motion: celebration → result → Streak → rewards should feel
/// like one celebration, not page-by-page navigation. Each new screen fades
/// in over the old one while growing slightly (a "fade through"); no slide.
abstract final class UiV2Motion {
  static const pageIn = Duration(milliseconds: 420);
  static const enter = Duration(milliseconds: 380);

  /// Wait before a page starts its own entrance, so it plays after the
  /// page transition has mostly finished.
  static const afterPageIn = Duration(milliseconds: 220);
}

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

Widget uiV2FadeThrough(
  BuildContext context,
  Animation<double> animation,
  Widget child,
) {
  final fade = CurvedAnimation(
    parent: animation,
    curve: const Interval(0.15, 1, curve: Curves.easeOut),
  );
  if (_reduceMotion(context)) {
    return FadeTransition(opacity: fade, child: child);
  }
  return FadeTransition(
    opacity: fade,
    child: ScaleTransition(
      scale: Tween<double>(begin: 0.94, end: 1).animate(
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      ),
      child: child,
    ),
  );
}

/// GoRouter page for lesson-end screens (Streak, rewards).
CustomTransitionPage<void> uiV2FadeThroughPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: UiV2Motion.pageIn,
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, _, child) =>
        uiV2FadeThrough(context, animation, child),
  );
}

/// Fades and slides a piece of a page in after [delay].
class UiV2Enter extends StatefulWidget {
  const UiV2Enter({
    super.key,
    required this.delay,
    required this.child,
    this.dy = 16,
    this.fromScale = 1,
  });

  final Duration delay;
  final Widget child;
  final double dy;

  /// Below 1 to grow in as well (the hero art).
  final double fromScale;

  @override
  State<UiV2Enter> createState() => _UiV2EnterState();
}

class _UiV2EnterState extends State<UiV2Enter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: UiV2Motion.enter,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_reduceMotion(context)) {
        _c.value = 1;
        return;
      }
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final move = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    final fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: fade.value,
        child: Transform.translate(
          offset: Offset(0, widget.dy * (1 - move.value)),
          child: Transform.scale(
            scale: widget.fromScale + (1 - widget.fromScale) * move.value,
            child: child,
          ),
        ),
      ),
      child: widget.child,
    );
  }
}
