import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../domain/learn_card_expansion.dart';
import '../../domain/pronunciation_course.dart';
import 'chapter_emoji_badge.dart';
import 'course_continue_strip.dart';
import 'lesson_node_status.dart';
import 'lesson_timeline_row.dart';

/// Expandable Pronunciation course card (prototype: 1 chapter / 1 lesson).
class PronunciationCourseCard extends ConsumerStatefulWidget {
  const PronunciationCourseCard({
    super.key,
    required this.locale,
    this.progress,
    this.initiallyExpanded = true,
    this.flushTop = false,
  });

  final ContentLocale locale;
  final LessonProgress? progress;
  final bool initiallyExpanded;
  final bool flushTop;

  @override
  ConsumerState<PronunciationCourseCard> createState() =>
      _PronunciationCourseCardState();
}

class _PronunciationCourseCardState
    extends ConsumerState<PronunciationCourseCard> {
  static const _courseId = LearnCardExpansionSnapshot.coursePronunciation;

  @override
  Widget build(BuildContext context) {
    final expansion = ref.watch(learnCardExpansionProvider);
    final expandedChapterIds = expansion.chaptersFor(_courseId);
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final completed = PronunciationCourse.completedCount(widget.progress);
    final total = PronunciationCourse.totalCount;
    final fraction = PronunciationCourse.progressFraction(widget.progress);
    const progressBarColor = AppColors.listeningRed;

    final resumeLessonId =
        PronunciationCourse.nextPlayableLessonId(widget.progress);
    final resumeChapterId = resumeLessonId == null
        ? null
        : PronunciationCourse.chapterForLesson(resumeLessonId)?.id;
    if (resumeChapterId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(learnCardExpansionProvider.notifier)
            .ensureResumeChapterExpandedOnce(_courseId, resumeChapterId);
      });
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: widget.flushTop
            ? const BorderRadius.vertical(bottom: Radius.circular(20))
            : BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.charcoal.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/learn/speaking.webp',
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              ContentLocaleResolver.learnCategoryTitle(
                                'pronunciation',
                                widget.locale,
                              ),
                              style: textStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.headingBrown,
                                height: 1.2,
                              ),
                            ),
                          ),
                          Text(
                            '$completed / $total',
                            style: textStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.mutedGray,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ContentLocaleResolver.learnCategoryDescription(
                          'pronunciation',
                          widget.locale,
                        ),
                        style: textStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.mutedGray,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 7,
                          backgroundColor: AppColors.skillTrack,
                          valueColor: const AlwaysStoppedAnimation(
                            progressBarColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
            child: Column(
              children: [
                if (_continueStrip(context) case final strip?) ...[
                  strip,
                  const SizedBox(height: 10),
                ],
                for (final chapter in PronunciationCourse.chapters) ...[
                  _ChapterBlock(
                    chapter: chapter,
                    locale: widget.locale,
                    progress: widget.progress,
                    expanded: expandedChapterIds.contains(chapter.id),
                    onToggle: () => ref
                        .read(learnCardExpansionProvider.notifier)
                        .toggleChapter(_courseId, chapter.id),
                  ),
                  if (chapter != PronunciationCourse.chapters.last)
                    const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _continueStrip(BuildContext context) {
    final nextId = PronunciationCourse.nextPlayableLessonId(widget.progress);
    if (nextId == null) return null;
    final item = PronunciationCourse.itemById(nextId);
    if (item == null || !item.isPlayable) return null;
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final status = PronunciationCourse.itemStatus(
      item,
      progress: widget.progress,
    );
    return CourseContinueStrip(
      locale: widget.locale,
      accent: AppColors.listeningRed,
      title: item.titleFor(english: en),
      isContinue: status == PronunciationItemStatus.inProgress ||
          status == PronunciationItemStatus.completed,
      emoji: '🗣️',
      iconAsset: 'assets/images/learn/speaking.webp',
      onContinue: () {
        ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.lessonCardClicked,
          {
            AnalyticsParams.lessonId: item.id,
            AnalyticsParams.chapterId: 'pronunciation',
          },
        );
        context.push('/learn/lesson/${item.id}?from=pronunciation');
      },
    );
  }
}

class _ChapterBlock extends StatelessWidget {
  const _ChapterBlock({
    required this.chapter,
    required this.locale,
    required this.progress,
    required this.expanded,
    required this.onToggle,
  });

  final PronunciationChapter chapter;
  final ContentLocale locale;
  final LessonProgress? progress;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.creamBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Row(
                children: [
                  ChapterIconBadge(
                    style: ChapterIcons.forPronunciation(chapter.id),
                    completed: chapter.items.every(
                      (item) =>
                          PronunciationCourse.itemStatus(
                            item,
                            progress: progress,
                          ) ==
                          PronunciationItemStatus.completed,
                    ),
                    completedAccent: AppColors.listeningRed,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${chapter.number}. ${chapter.titleFor(english: en)}',
                      style: textStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.headingBrown,
                      ),
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: AppColors.mutedGray,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const Divider(height: 1, color: AppColors.cardBorder),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
              child: Column(
                children: [
                  for (var i = 0; i < chapter.items.length; i++)
                    _LessonRow(
                      item: chapter.items[i],
                      isFirst: i == 0,
                      isLast: i == chapter.items.length - 1,
                      locale: locale,
                      status: PronunciationCourse.itemStatus(
                        chapter.items[i],
                        progress: progress,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LessonRow extends ConsumerWidget {
  const _LessonRow({
    required this.item,
    required this.isFirst,
    required this.isLast,
    required this.locale,
    required this.status,
  });

  final PronunciationItem item;
  final bool isFirst;
  final bool isLast;
  final ContentLocale locale;
  final PronunciationItemStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final isCompleted = status == PronunciationItemStatus.completed;
    final isLocked = status == PronunciationItemStatus.locked;
    final canOpen = !isLocked && item.isPlayable;
    final title = '${item.code} ${item.titleFor(english: en)}';

    return LessonTimelineRow(
      isFirst: isFirst,
      isLast: isLast,
      status: status.toNodeStatus,
      completedColor: AppColors.listeningRed,
      inProgressColor: const Color(0xFFFF8A80),
      onTap: canOpen
          ? () {
              ref.read(analyticsServiceProvider).log(
                AnalyticsEvents.lessonCardClicked,
                {
                  AnalyticsParams.lessonId: item.id,
                  AnalyticsParams.chapterId: 'pronunciation',
                },
              );
              context.push('/learn/lesson/${item.id}?from=pronunciation');
            }
          : null,
      child: SizedBox(
        height: LessonPathRowMetrics.lessonTitleMinHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                title,
                style: textStyle(
                  fontSize: LessonPathRowMetrics.titleFontSize,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: isLocked ? AppColors.mutedGray : AppColors.charcoal,
                ),
              ),
            ),
            Text(
              ContentLocaleResolver.learnMinutes(
                item.estimatedMinutes,
                locale,
              ),
              style: textStyle(
                fontSize: LessonPathRowMetrics.durationFontSize,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: LessonPathRowMetrics.durationColor(isLocked: isLocked),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : isLocked
                      ? Icons.lock_rounded
                      : Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.mutedGray,
            ),
          ],
        ),
      ),
    );
  }
}

extension on PronunciationItemStatus {
  LessonNodeStatus get toNodeStatus {
    switch (this) {
      case PronunciationItemStatus.completed:
        return LessonNodeStatus.completed;
      case PronunciationItemStatus.inProgress:
        return LessonNodeStatus.inProgress;
      case PronunciationItemStatus.notStarted:
        return LessonNodeStatus.notStarted;
      case PronunciationItemStatus.locked:
        return LessonNodeStatus.locked;
    }
  }
}
