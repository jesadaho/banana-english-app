import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../domain/learn_categories.dart';

class LearnCategoryCard extends StatelessWidget {
  const LearnCategoryCard({
    super.key,
    required this.category,
    required this.locale,
    required this.onTap,
    this.flushTop = false,
  });

  final LearnCategory category;
  final ContentLocale locale;
  final VoidCallback? onTap;
  final bool flushTop;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final titleStyle = en ? AppTheme.latin : AppTheme.thai;
    final available = category.isAvailable;
    final lessonsLabel = ContentLocaleResolver.learnLessonCount(
      category.lessonCount,
      locale,
    );
    final title = ContentLocaleResolver.learnCategoryTitle(
      category.id,
      locale,
    );
    final description = ContentLocaleResolver.learnCategoryDescription(
      category.id,
      locale,
    );

    return Opacity(
      opacity: available ? 1 : 0.72,
      child: FlatCard(
        onTap: available ? onTap : null,
        padding: const EdgeInsets.all(AppSpacing.md),
        borderRadius: flushTop
            ? const BorderRadius.vertical(bottom: Radius.circular(20))
            : null,
        child: Row(
          children: [
            _CategoryIcon(
              assetPath: category.iconAsset,
              grayscale: !available,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: titleStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.landingBrown,
                          ),
                        ),
                      ),
                      if (available)
                        Text(
                          lessonsLabel,
                          style: titleStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.mutedGray,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: titleStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedGray,
                    ),
                  ),
                  if (available) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: category.progress,
                        minHeight: 6,
                        backgroundColor: AppColors.skillTrack,
                        valueColor:
                            AlwaysStoppedAnimation(category.progressColor),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (available)
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mutedGray.withValues(alpha: 0.7),
              )
            else
              _ComingSoonBadge(locale: locale),
          ],
        ),
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({
    required this.assetPath,
    required this.grayscale,
  });

  final String assetPath;
  final bool grayscale;

  static const _grayscaleMatrix = <double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];

  @override
  Widget build(BuildContext context) {
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.asset(
        assetPath,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 52,
          height: 52,
          color: AppColors.categoryYellow,
          alignment: Alignment.center,
          child: Icon(
            Icons.school_rounded,
            color: AppColors.landingBrown.withValues(alpha: 0.5),
          ),
        ),
      ),
    );

    if (!grayscale) return image;

    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
      child: image,
    );
  }
}

class _ComingSoonBadge extends StatelessWidget {
  const _ComingSoonBadge({required this.locale});

  final ContentLocale locale;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.skillTrack,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        ContentLocaleResolver.settingsComingSoon(locale),
        style: textStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedGray,
        ),
      ),
    );
  }
}

void navigateToLearnCategory(BuildContext context, LearnCategory category) {
  if (!category.isAvailable) return;
  switch (category.id) {
    case 'basics':
      context.go('/train');
    case 'everyday_english':
      context.push('/learn/everyday-english');
    case 'pronunciation':
      context.push('/learn/pronunciation');
    default:
      break;
  }
}
