import 'package:flutter/material.dart';

import '../../domain/session_result_tier.dart';

/// Full-screen celebration background for Mission / Free Talk result.
class SessionResultCelebrationBackground extends StatelessWidget {
  const SessionResultCelebrationBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Image.asset(
        SessionResultTier.celebrationBg,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, __, ___) => const ColoredBox(
          color: Color(0xFFFFF8E8),
        ),
      ),
    );
  }
}
