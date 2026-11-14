import 'package:flutter/material.dart';

class StreakMascot extends StatelessWidget {
  const StreakMascot({super.key});

  static const _assetPath = 'assets/images/streak/streak_mascot.webp';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _assetPath,
      width: 200,
      height: 240,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Image.asset(
        'assets/images/mission_result/teacher_banana_thumbs_up.webp',
        width: 200,
        height: 240,
        fit: BoxFit.contain,
      ),
    );
  }
}
