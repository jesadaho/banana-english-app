import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class IntroLevelCard extends StatelessWidget {
  const IntroLevelCard({
    super.key,
    required this.levelTitle,
    required this.levelEmoji,
    required this.summaryTh,
    this.isEnglish = false,
  });

  final String levelTitle;
  final String levelEmoji;
  final String summaryTh;
  final bool isEnglish;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.levelCardYellow,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Text(levelEmoji, style: AppTheme.emoji(26)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  levelTitle,
                  style: AppTheme.latin(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.homeCtaBrown,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '“$summaryTh”',
                  style: isEnglish
                      ? AppTheme.latin(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoal,
                          height: 1.45,
                        )
                      : AppTheme.thai(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoal,
                          height: 1.45,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
