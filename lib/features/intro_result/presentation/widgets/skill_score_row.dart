import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class SkillScoreRow extends StatelessWidget {
  const SkillScoreRow({
    super.key,
    required this.icon,
    required this.iconBackground,
    required this.label,
    required this.score,
    required this.fillColor,
  });

  final IconData icon;
  final Color iconBackground;
  final String label;
  final int score;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    final filledSegments = (score / 10).round().clamp(0, 10);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.homeCtaBrown,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(10, (index) {
                    final filled = index < filledSegments;
                    return Expanded(
                      child: Container(
                        height: 10,
                        margin: EdgeInsets.only(right: index == 9 ? 0 : 4),
                        decoration: BoxDecoration(
                          color: filled ? fillColor : AppColors.skillTrack,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$score%',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.charcoal,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}
