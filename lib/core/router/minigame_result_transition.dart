import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Result entrance: the new page fades in. No horizontal slide.
Page<void> fadeMinigameResultPage({
  required LocalKey pageKey,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: pageKey,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

/// Play screen: a short slide on the way in. Leaving for the result
/// (or going back) dissolves with a slight scale-down instead of sliding.
Page<void> minigamePlayPage({
  required LocalKey pageKey,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: pageKey,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final covered = secondaryAnimation.value > 0;
      final popping = animation.status == AnimationStatus.reverse;
      if (covered || popping) {
        final opacity = covered
            ? Tween<double>(begin: 1, end: 0).animate(secondaryAnimation)
            : animation;
        final scale = covered
            ? Tween<double>(begin: 1, end: 0.97).animate(secondaryAnimation)
            : Tween<double>(begin: 0.97, end: 1).animate(animation);
        return FadeTransition(
          opacity: opacity,
          child: ScaleTransition(scale: scale, child: child),
        );
      }
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.12, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      );
    },
  );
}
