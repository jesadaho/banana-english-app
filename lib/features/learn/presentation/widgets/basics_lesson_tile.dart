import 'package:flutter/material.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/basics_lessons.dart';
import 'basics_lesson_icon.dart';

enum BasicsLessonTileMode { active, progressionLocked, comingSoon }

class BasicsLessonTile extends StatelessWidget {
  const BasicsLessonTile({
    super.key,
    required this.lesson,
    required this.locale,
    this.mode = BasicsLessonTileMode.active,
    this.onTap,
  });

  static const _grayscaleFilter = ColorFilter.matrix(<double>[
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
  ]);

  final BasicsLesson lesson;
  final ContentLocale locale;
  final BasicsLessonTileMode mode;
  final VoidCallback? onTap;

  bool get _isPlayable => mode == BasicsLessonTileMode.active;
  bool get _isComingSoon => mode == BasicsLessonTileMode.comingSoon;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final status = lesson.status;
    final isInProgress = status == BasicsLessonStatus.inProgress;
    final durationLabel = ContentLocaleResolver.learnMinutes(
      lesson.estimatedMinutes,
      locale,
    );

    final tile = Container(
      decoration: BoxDecoration(
        color: lesson.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: isInProgress && _isPlayable
            ? Border.all(
                color: BasicsLessons.progressColor,
                width: 2,
              )
            : Border.all(
                color: AppColors.cardBorder.withValues(alpha: 0.75),
                width: 1,
              ),
        boxShadow: [
          if (_isPlayable)
            BoxShadow(
              color: AppColors.charcoal.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 5),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: _isPlayable ? onTap : null,
          borderRadius: BorderRadius.circular(20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 28,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.92),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${lesson.number}',
                              style: textStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.mutedGray,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final iconSize =
                                  constraints.maxHeight.clamp(40.0, 52.0);
                              return BasicsLessonIcon(
                                lesson: lesson,
                                size: iconSize,
                              );
                            },
                          ),
                        ),
                      ),
                      Text(
                        ContentLocaleResolver.learnLessonTitle(
                          lesson.id,
                          locale,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: textStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.charcoal,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 20,
                        child: _LessonFooter(
                          status: status,
                          durationLabel: durationLabel,
                          locale: locale,
                          textStyle: textStyle,
                          mode: mode,
                        ),
                      ),
                    ],
                  ),
                ),
                if (status == BasicsLessonStatus.completed)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: ClipPath(
                      clipper: _CornerRibbonClipper(),
                      child: SizedBox(
                        width: 42,
                        height: 42,
                        child: ColoredBox(
                          color: AppColors.accentGreen,
                          child: Align(
                            alignment: Alignment.topRight,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                top: 5,
                                right: 5,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (!_isPlayable)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.cardBorder.withValues(alpha: 0.8),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.lock_rounded,
                        size: 13,
                        color: AppColors.mutedGray.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (_isComingSoon) {
      return ColorFiltered(
        colorFilter: _grayscaleFilter,
        child: tile,
      );
    }

    if (mode == BasicsLessonTileMode.progressionLocked) {
      return Opacity(
        opacity: 0.72,
        child: tile,
      );
    }

    return tile;
  }
}

class _LessonFooter extends StatelessWidget {
  const _LessonFooter({
    required this.status,
    required this.durationLabel,
    required this.locale,
    required this.textStyle,
    this.mode = BasicsLessonTileMode.active,
  });

  final BasicsLessonStatus status;
  final String durationLabel;
  final ContentLocale locale;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) textStyle;
  final BasicsLessonTileMode mode;

  @override
  Widget build(BuildContext context) {
    if (mode == BasicsLessonTileMode.comingSoon) {
      return Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: AppColors.mutedGray.withValues(alpha: 0.75),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              ContentLocaleResolver.learnComingSoonLabel(locale),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
              ),
            ),
          ),
        ],
      );
    }

    if (mode == BasicsLessonTileMode.progressionLocked) {
      return Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: AppColors.mutedGray.withValues(alpha: 0.75),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              ContentLocaleResolver.learnLessonLockedShortLabel(locale),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.mutedGray,
              ),
            ),
          ),
        ],
      );
    }

    switch (status) {
      case BasicsLessonStatus.completed:
        return Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 20,
              color: AppColors.accentGreen,
            ),
            const Spacer(),
            Text(
              durationLabel,
              style: textStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ],
        );
      case BasicsLessonStatus.inProgress:
        return Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: BasicsLessons.progressColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                size: 14,
                color: AppColors.white,
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                ContentLocaleResolver.learnInProgress(locale),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: BasicsLessons.progressColor,
                ),
              ),
            ),
          ],
        );
      case BasicsLessonStatus.available:
        return Row(
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 20,
              color: AppColors.mutedGray.withValues(alpha: 0.75),
            ),
            const Spacer(),
            Text(
              durationLabel,
              style: textStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedGray,
              ),
            ),
          ],
        );
      case BasicsLessonStatus.locked:
        return Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 16,
              color: AppColors.mutedGray.withValues(alpha: 0.75),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                ContentLocaleResolver.learnLessonLockedShortLabel(locale),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mutedGray,
                ),
              ),
            ),
          ],
        );
    }
  }
}

class _CornerRibbonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    // Full top-right corner triangle so the check sits clearly inside.
    return Path()
      ..moveTo(size.width * 0.15, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.85)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
