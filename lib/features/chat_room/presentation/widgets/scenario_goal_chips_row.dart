import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/entities.dart';

/// Goal progress for interactive scenarios — full-width segmented bar,
/// green once a goal is answered correctly.
class ScenarioGoalChipsRow extends StatelessWidget {
  const ScenarioGoalChipsRow({
    super.key,
    required this.scenario,
    required this.checkpointStates,
    required this.locale,
    this.introAnswered = false,
  });

  final InteractiveScenarioConfig scenario;
  final Map<String, bool> checkpointStates;
  final ContentLocale locale;

  /// An ungraded opening turn has no goal but still gets a segment, so
  /// segments line up one-to-one with the teacher's questions.
  final bool introAnswered;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final goals = scenario.goalsFor(english: en);
    if (goals.isEmpty) return const SizedBox.shrink();
    final completed = [
      if (scenario.hasIntroBeat) introAnswered,
      for (var i = 0; i < goals.length; i++) _isComplete(i),
    ];

    return Semantics(
      label: '${completed.where((c) => c).length} / ${completed.length}',
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          children: [
            for (var i = 0; i < completed.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  height: 8,
                  decoration: BoxDecoration(
                    color: completed[i]
                        ? AppColors.missionCompletedGreen
                        : const Color(0xFFE8E0D4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _isComplete(int index) {
    if (index >= scenario.successCriteria.length) return false;
    final key = scenario.successCriteria[index];
    return checkpointStates[key] == true;
  }
}
