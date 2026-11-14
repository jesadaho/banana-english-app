import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class KeyTakeawaysCard extends StatelessWidget {
  const KeyTakeawaysCard({
    super.key,
    required this.locale,
    required this.bestSentenceEn,
    required this.bestSentenceNoteTh,
    required this.issueCount,
    required this.grammarTip,
  });

  final ContentLocale locale;
  final String bestSentenceEn;
  final String bestSentenceNoteTh;
  final int issueCount;
  final String grammarTip;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];

    if (bestSentenceEn.isNotEmpty) {
      rows.add(
        _TakeawayRow(
          icon: Icons.emoji_events_outlined,
          iconColor: AppColors.accentGreen,
          title: ContentLocaleResolver.youDidGreatLabel(locale),
          body: bestSentenceEn,
          note: bestSentenceNoteTh.isNotEmpty ? bestSentenceNoteTh : null,
        ),
      );
    }

    if (issueCount > 0) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.md));
      rows.add(
        _TakeawayRow(
          icon: Icons.fitness_center_rounded,
          iconColor: AppColors.landingBrown,
          title: ContentLocaleResolver.improveLabel(locale),
          body: ContentLocaleResolver.pronunciationIssuesCount(
            issueCount,
            locale,
          ),
        ),
      );
    }

    if (grammarTip.isNotEmpty) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: AppSpacing.md));
      rows.add(
        _TakeawayRow(
          icon: Icons.lightbulb_outline_rounded,
          iconColor: const Color(0xFFE6A817),
          title: ContentLocaleResolver.aiTipsLabel(locale),
          body: grammarTip,
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      ),
    );
  }
}

class _TakeawayRow extends StatelessWidget {
  const _TakeawayRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    this.note,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: iconColor),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.thai(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.landingBrown,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: AppTheme.latin(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.charcoal,
                  height: 1.35,
                ),
              ),
              if (note != null && note!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  note!,
                  style: AppTheme.thai(
                    fontSize: 13,
                    color: AppColors.mutedGray,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
