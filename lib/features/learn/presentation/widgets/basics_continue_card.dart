import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/basics_lessons.dart';
import 'basics_lesson_icon.dart';

class BasicsContinueSection extends StatelessWidget {
  const BasicsContinueSection({
    super.key,
    required this.lesson,
    required this.locale,
    this.onContinue,
    this.onSeeAll,
  });

  final BasicsLesson lesson;
  final ContentLocale locale;
  final VoidCallback? onContinue;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                ContentLocaleResolver.learnContinueLearningLabel(locale),
                style: textStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.charcoal,
                ),
              ),
            ),
            if (onSeeAll != null)
              InkWell(
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ContentLocaleResolver.learnSeeAllLabel(locale),
                        style: textStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedGray,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppColors.mutedGray,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        BasicsContinueCard(
          lesson: lesson,
          locale: locale,
          onContinue: onContinue,
        ),
      ],
    );
  }
}

class BasicsContinueCard extends StatelessWidget {
  const BasicsContinueCard({
    super.key,
    required this.lesson,
    required this.locale,
    this.onContinue,
  });

  final BasicsLesson lesson;
  final ContentLocale locale;
  final VoidCallback? onContinue;

  static const _iconBg = Color(0xFFFFECBA);

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final compact = AppBreakpoints.isCompact(context);
    final meta = ContentLocaleResolver.learnLessonMeta(
      lesson.number,
      BasicsLessons.totalCount,
      lesson.estimatedMinutes,
      locale,
    );

    final icon = Container(
      width: compact ? 64 : 72,
      height: compact ? 64 : 72,
      decoration: BoxDecoration(
        color: _iconBg,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: BasicsLessonIcon(lesson: lesson, size: compact ? 42 : 48),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ContentLocaleResolver.learnLessonTitle(lesson.id, locale),
          maxLines: compact ? 2 : 2,
          overflow: TextOverflow.ellipsis,
          style: textStyle(
            fontSize: compact ? 16 : 17,
            fontWeight: FontWeight.w800,
            color: AppColors.charcoal,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          meta,
          style: textStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.mutedGray,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            ContentLocaleResolver.learnBeginnerLabel(locale),
            style: textStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.accentGreen,
            ),
          ),
        ),
      ],
    );

    final button = _ContinueButton(
      locale: locale,
      onTap: onContinue,
    );

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9E6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: BasicsLessons.progressColor.withValues(alpha: 0.35),
        ),
      ),
      padding: EdgeInsets.all(compact ? 14 : AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Keep CTA on the same row when there is room; otherwise wrap below.
          const buttonReserve = 118.0;
          final iconWidth = compact ? 64.0 : 72.0;
          final inline = constraints.maxWidth -
                  iconWidth -
                  AppSpacing.md -
                  buttonReserve >=
              140;

          if (inline) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                icon,
                const SizedBox(width: AppSpacing.md),
                Expanded(child: details),
                const SizedBox(width: AppSpacing.sm),
                button,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  icon,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: details),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: button,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({
    required this.locale,
    this.onTap,
  });

  final ContentLocale locale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Material(
      color: BasicsLessons.progressColor,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ContentLocaleResolver.learnContinueLabel(locale),
                style: textStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
