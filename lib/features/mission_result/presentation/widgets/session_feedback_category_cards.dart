import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';

class TurnFeedbackStats {
  const TurnFeedbackStats({
    required this.great,
    required this.adjust,
    required this.practice,
  });

  final int great;
  final int adjust;
  final int practice;

  factory TurnFeedbackStats.fromTurns(
    List<ChatTurn> turns, {
    List<TurnFeedback> turnFeedback = const [],
  }) {
    var great = 0;
    var adjust = 0;
    var practice = 0;

    for (final turn in turns) {
      if (turn.speaker != ChatSpeaker.user) continue;
      final feedback = turn.feedback;
      if (feedback == null) continue;
      switch (feedback.status) {
        case TurnFeedbackStatus.great:
        case TurnFeedbackStatus.good:
          great += 1;
        case TurnFeedbackStatus.needsImprovement:
          adjust += 1;
      }
    }

    if (great == 0 && adjust == 0 && practice == 0 && turnFeedback.isNotEmpty) {
      for (final feedback in turnFeedback) {
        switch (feedback.status) {
          case TurnFeedbackStatus.great:
          case TurnFeedbackStatus.good:
            great += 1;
          case TurnFeedbackStatus.needsImprovement:
            adjust += 1;
        }
      }
    }

    return TurnFeedbackStats(
      great: great,
      adjust: adjust,
      practice: practice,
    );
  }
}

class SessionFeedbackCategoryCards extends StatelessWidget {
  const SessionFeedbackCategoryCards({
    super.key,
    required this.stats,
    required this.locale,
    this.pronunciationIssueCount = 0,
  });

  final TurnFeedbackStats stats;
  final ContentLocale locale;
  final int pronunciationIssueCount;

  @override
  Widget build(BuildContext context) {
    final practiceCount =
        stats.practice > 0 ? stats.practice : pronunciationIssueCount;

    return Row(
      children: [
        Expanded(
          child: _CategoryCard(
            background: const Color(0xFFEAF8EE),
            icon: Icons.check_circle_rounded,
            iconColor: AppColors.accentGreen,
            pillColor: AppColors.accentGreen,
            title: ContentLocaleResolver.turnSummaryGreatLabel(locale),
            subtitle:
                ContentLocaleResolver.feedbackCategoryGreatSubtitle(locale),
            countLabel: ContentLocaleResolver.sentenceCountLabel(
              stats.great,
              locale,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _CategoryCard(
            background: const Color(0xFFFFF6DE),
            icon: Icons.lightbulb_outline_rounded,
            iconColor: const Color(0xFFE6A817),
            pillColor: const Color(0xFFE6A817),
            title: ContentLocaleResolver.turnSummaryAdjustLabel(locale),
            subtitle:
                ContentLocaleResolver.feedbackCategoryAdjustSubtitle(locale),
            countLabel: ContentLocaleResolver.sentenceCountLabel(
              stats.adjust,
              locale,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _CategoryCard(
            background: const Color(0xFFEAF3FF),
            icon: Icons.remove_circle_outline_rounded,
            iconColor: const Color(0xFF5B8DEF),
            pillColor: const Color(0xFF5B8DEF),
            title: ContentLocaleResolver.turnSummaryPracticeLabel(locale),
            subtitle:
                ContentLocaleResolver.feedbackCategoryPracticeSubtitle(locale),
            countLabel: pronunciationIssueCount > 0 && stats.practice == 0
                ? ContentLocaleResolver.pronunciationIssuesCount(
                    pronunciationIssueCount,
                    locale,
                  )
                : ContentLocaleResolver.sentenceCountLabel(
                    practiceCount,
                    locale,
                  ),
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.background,
    required this.icon,
    required this.iconColor,
    required this.pillColor,
    required this.title,
    required this.subtitle,
    required this.countLabel,
  });

  final Color background;
  final IconData icon;
  final Color iconColor;
  final Color pillColor;
  final String title;
  final String subtitle;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.latin(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.landingBrown,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.latin(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedGray,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              countLabel,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.latin(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
