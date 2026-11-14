import 'package:flutter/material.dart';

/// Clips tab palette (video-clips-ui design: cream · banana yellow · brown).
abstract final class ClipColors {
  static const bg = Color(0xFFFFFCF8);
  static const brown = Color(0xFF5D4037);
  static const yellow = Color(0xFFFFD93D);
  static const yellowSoft = Color(0xFFFFF3C4);
  static const highlight = Color(0xFFFFF6D6);
  /// Transcript highlights: mint = sentence pattern, lime = phrase.
  /// No labels on the line; the meaning shows when the learner taps.
  static const patternSoft = Color(0xFFCDEDEA);
  static const patternInk = Color(0xFF1E5552);
  static const phraseSoft = Color(0xFFE2EEB4);
  static const phraseInk = Color(0xFF4A5612);
  static const line = Color(0xFFECE6DC);
  static const chip = Color(0xFFF3ECE1);
  static const muted = Color(0xFF8A8A8A);
  static const ink = Color(0xFF2E2E2E);
  static const green = Color(0xFF47A850);
  static const greenSoft = Color(0xFFE9F7EA);
  static const red = Color(0xFFE0524C);
  static const redSoft = Color(0xFFFFF1F0);
  static const orange = Color(0xFFE8930C);
  static const blue = Color(0xFF5B9BD5);
}

class ClipLevelPill extends StatelessWidget {
  const ClipLevelPill(this.level, {super.key});

  final String level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: ClipColors.yellowSoft,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        level,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: ClipColors.brown,
        ),
      ),
    );
  }
}
