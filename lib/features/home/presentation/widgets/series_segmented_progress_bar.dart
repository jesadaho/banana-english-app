import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class SeriesSegmentedProgressBar extends StatelessWidget {
  const SeriesSegmentedProgressBar({
    super.key,
    required this.total,
    required this.completed,
    this.trackColor,
    this.fillColor,
    this.labelColor,
    this.height = 8,
  });

  final int total;
  final int completed;
  final Color? trackColor;
  final Color? fillColor;
  final Color? labelColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final totalSafe = total > 0 ? total : 1;
    final track = trackColor ?? AppColors.white.withValues(alpha: 0.28);
    final fill = fillColor ?? AppColors.bananaYellow;
    final label = labelColor ?? AppColors.white.withValues(alpha: 0.85);

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < totalSafe; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: i < completed ? fill : track,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$completed / $totalSafe',
          style: AppTheme.latin(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: label,
          ),
        ),
      ],
    );
  }
}
