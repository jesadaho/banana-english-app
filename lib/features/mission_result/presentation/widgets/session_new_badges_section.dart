import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../journey/presentation/widgets/achievement_badge.dart';

/// Celebrates the badges a finished session just unlocked. The server hands the
/// unlock transition out once, so this is the only place the learner is told
/// about it in the moment they earned it.
class SessionNewBadgesSection extends StatelessWidget {
  const SessionNewBadgesSection({
    super.key,
    required this.achievements,
    required this.locale,
  });

  static const _badgeShapeSize = 56.0;

  final List<Achievement> achievements;
  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    if (achievements.isEmpty) return const SizedBox.shrink();

    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.landingCream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.achievementGold.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ContentLocaleResolver.newBadgeUnlockedLabel(
              locale,
              achievements.length,
            ),
            style: textStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.streakOrange,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < achievements.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            _BadgeRow(
              achievement: achievements[i],
              en: en,
              textStyle: textStyle,
            ),
          ],
        ],
      ),
    );
  }
}

class _BadgeRow extends StatelessWidget {
  const _BadgeRow({
    required this.achievement,
    required this.en,
    required this.textStyle,
  });

  final Achievement achievement;
  final bool en;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    final title = en ? achievement.titleEn : achievement.titleTh;
    final description =
        en ? achievement.descriptionEn : achievement.descriptionTh;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AchievementBadge(
          achievement: achievement,
          size: AchievementBadge.boxFor(
            SessionNewBadgesSection._badgeShapeSize,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: textStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                  height: 1.25,
                ),
              ),
              // The endpoint's documented payload for a new badge carries only
              // the identity fields, so a description may not arrive.
              if (description.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  description,
                  style: textStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textBody,
                    height: 1.3,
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
