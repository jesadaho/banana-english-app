import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Compact "Next up / Continue" row inside a Learn course card.
class CourseContinueStrip extends StatelessWidget {
  const CourseContinueStrip({
    super.key,
    required this.locale,
    required this.accent,
    required this.title,
    required this.isContinue,
    required this.onContinue,
    this.iconAsset,
    this.emoji,
  });

  final ContentLocale locale;
  final Color accent;
  final String title;
  final bool isContinue;
  final VoidCallback onContinue;
  final String? iconAsset;
  final String? emoji;

  static const _eyebrowColor = Color(0xFF5C5C5C);

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final eyebrow = isContinue
        ? ContentLocaleResolver.learnCourseContinueEyebrow(locale)
        : ContentLocaleResolver.learnCourseNextUpEyebrow(locale);

    return Material(
      color: accent.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onContinue();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
          child: Row(
            children: [
              _LessonIcon(iconAsset: iconAsset, emoji: emoji),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            eyebrow,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: _eyebrowColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: accent,
                borderRadius: BorderRadius.circular(99),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ContentLocaleResolver.learnContinueLabel(locale),
                        style: textStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: AppColors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonIcon extends StatelessWidget {
  const _LessonIcon({this.iconAsset, this.emoji});

  final String? iconAsset;
  final String? emoji;

  @override
  Widget build(BuildContext context) {
    final fallback = Text(
      emoji ?? '📘',
      style: AppTheme.emoji(18),
    );
    if (iconAsset == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.asset(
        iconAsset!,
        width: 25,
        height: 25,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}
