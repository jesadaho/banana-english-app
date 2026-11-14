import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Shared timeline node status for Learn course cards.
enum LessonNodeStatus {
  /// Grey ring — playable but not started / locked.
  notStarted,

  /// Filled lighter blue — current / next lesson to tap.
  inProgress,

  /// Filled deeper blue — completed.
  completed,

  /// Same circle as notStarted; row may show a lock icon.
  locked,
}

abstract final class LessonNodeColors {
  /// Complete ✓ — Blue 600 (Everyday English)
  static const completed = Color(0xFF2D7FF9);

  /// In progress ▶ — Blue 400 (Everyday English)
  static const inProgress = Color(0xFF5EB4FF);

  /// Locked / not started ○ — Grey
  static const notStartedBorder = Color(0xFFD8D8D8);

  /// Complete ✓ — Orange 600 (Basics)
  static const basicsCompleted = Color(0xFFF7930E);

  /// In progress ▶ — Orange 400 (Basics)
  static const basicsInProgress = Color(0xFFFFB84D);
}

class LessonNodeStatusDot extends StatelessWidget {
  const LessonNodeStatusDot({
    super.key,
    required this.status,
    this.completedColor,
    this.inProgressColor,
    this.notStartedBorderColor,
  });

  final LessonNodeStatus status;

  /// Overrides [LessonNodeColors.completed] for ✓.
  final Color? completedColor;

  /// Overrides [LessonNodeColors.inProgress] for ▶.
  final Color? inProgressColor;

  /// Overrides [LessonNodeColors.notStartedBorder] for ○.
  final Color? notStartedBorderColor;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case LessonNodeStatus.completed:
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: completedColor ?? LessonNodeColors.completed,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, size: 14, color: Colors.white),
        );
      case LessonNodeStatus.inProgress:
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: inProgressColor ?? LessonNodeColors.inProgress,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.play_arrow_rounded,
            size: 14,
            color: Colors.white,
          ),
        );
      case LessonNodeStatus.notStarted:
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: notStartedBorderColor ?? LessonNodeColors.notStartedBorder,
              width: 2,
            ),
            color: AppColors.white,
          ),
        );
      case LessonNodeStatus.locked:
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: notStartedBorderColor ?? LessonNodeColors.notStartedBorder,
              width: 2,
            ),
            color: AppColors.white,
          ),
          child: const Icon(
            Icons.lock_rounded,
            size: 11,
            color: AppColors.mutedGray,
          ),
        );
    }
  }
}
