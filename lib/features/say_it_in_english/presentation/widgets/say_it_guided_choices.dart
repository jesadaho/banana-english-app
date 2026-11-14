import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Full-sentence options for Guided Say It. Tap previews TTS; the learner
/// still speaks the answer into the mic.
class SayItGuidedChoices extends StatelessWidget {
  const SayItGuidedChoices({
    super.key,
    required this.choices,
    required this.enabled,
    required this.onSelect,
  });

  final List<String> choices;
  final bool enabled;
  final ValueChanged<String> onSelect;

  static const _navy = Color(0xFF1E3A5F);

  @override
  Widget build(BuildContext context) {
    if (choices.isEmpty) return const SizedBox.shrink();
    return Wrap(
      key: const Key('say-it-guided-choices'),
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final choice in choices)
          Material(
            color: const Color(0xFFFFF8E8),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: enabled ? () => onSelect(choice) : null,
              borderRadius: BorderRadius.circular(18),
              child: Opacity(
                opacity: enabled ? 1 : 0.45,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Text(
                    choice,
                    style: AppTheme.latin(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
