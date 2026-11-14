import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'speak_card_theme.dart';

/// Compact progress summary used inside each topic card.
class WordCardsPackProgress extends StatelessWidget {
  const WordCardsPackProgress({
    super.key,
    required this.completed,
    required this.total,
    required this.english,
    required this.textStyle,
  });

  final int completed;
  final int total;
  final bool english;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final count = completed.clamp(0, total < 0 ? 0 : total);
    final safeTotal = total < 0 ? 0 : total;
    final fraction = safeTotal == 0 ? 0.0 : count / safeTotal;
    final percent = (fraction * 100).round();
    final countLabel = '$count/$safeTotal ${english ? 'words' : 'คำ'}';
    final status = '$percent%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(countLabel,
                  style: textStyle.copyWith(color: AppColors.mutedGray)),
            ),
            const SizedBox(width: 8),
            Text(status,
                style: textStyle.copyWith(
                  color: SpeakCardColors.correct,
                )),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 5,
            borderRadius: BorderRadius.circular(99),
            color: const Color(0xFF40A66A),
            backgroundColor: const Color(0xFFE7F0E3),
            semanticsLabel: countLabel,
            semanticsValue: '$percent%',
          ),
        ),
      ],
    );
  }
}
