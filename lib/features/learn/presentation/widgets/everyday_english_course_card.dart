import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../domain/everyday_english_course.dart';
import '../../domain/learn_card_expansion.dart';
import '../../domain/lesson_briefings.dart';
import '../../../emoji_speak/domain/emoji_speak_progress.dart';
import '../../../speak_challenge/domain/speak_challenge_progress.dart';
import '../../../word_choice/domain/word_choice_progress.dart';
import '../../../story_builder/domain/story_builder_progress.dart';
import '../../../whats_happen/domain/whats_happen_progress.dart';
import 'course_continue_strip.dart';
import 'chapter_emoji_badge.dart';
import 'chapter_header_background.dart';
import 'learn_mission_path_card.dart';
import 'lesson_node_status.dart';
import 'lesson_timeline_row.dart';

/// Expandable Everyday English course card with nested chapter → lesson rows.
class EverydayEnglishCourseCard extends ConsumerStatefulWidget {
  const EverydayEnglishCourseCard({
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
  ConsumerState<EverydayEnglishCourseCard> createState() =>
      _EverydayEnglishCourseCardState();
}

class _EverydayEnglishCourseCardState
    extends ConsumerState<EverydayEnglishCourseCard> {
  static const _courseId = LearnCardExpansionSnapshot.courseEverydayEnglish;

  @override
  Widget build(BuildContext context) {
    final expansion = ref.watch(learnCardExpansionProvider);
    final expandedChapterIds = expansion.chaptersFor(_courseId);
    final forceUnlock = ref.watch(debugUnlockAllLessonsProvider);
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final completed = EverydayEnglishCourse.completedCount(widget.progress);
    final total = EverydayEnglishCourse.totalCount;
    final fraction = EverydayEnglishCourse.progressFraction(widget.progress);
    const progressBarColor = EverydayEnglishCourse.progressColor;

    final resumeLessonId =
        EverydayEnglishCourse.nextPlayableLessonId(widget.progress);
    final resumeChapterId = resumeLessonId == null
        ? null
        : EverydayEnglishCourse.chapterForLesson(resumeLessonId)?.id;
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
                    'assets/images/learn/everyday_english.webp',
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
                                'everyday_english',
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
                          'everyday_english',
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
                for (var i = 0;
                    i < EverydayEnglishCourse.chapters.length;
                    i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  _ChapterBlock(
                    chapter: EverydayEnglishCourse.chapters[i],
                    locale: widget.locale,
                    progress: widget.progress,
                    forceUnlock: forceUnlock,
                    expanded: expandedChapterIds.contains(
                      EverydayEnglishCourse.chapters[i].id,
                    ),
                    onToggle: () {
                      ref
                          .read(learnCardExpansionProvider.notifier)
                          .toggleChapter(
                            _courseId,
                            EverydayEnglishCourse.chapters[i].id,
                          );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget? _continueStrip(BuildContext context) {
    final nextId = EverydayEnglishCourse.nextPlayableLessonId(widget.progress);
    if (nextId == null) return null;
    final item = EverydayEnglishCourse.itemById(nextId);
    if (item == null) return null;
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final briefing = LessonBriefings.byId(item.id);
    final hasStarted =
        EverydayEnglishCourse.completedCount(widget.progress) > 0 ||
            widget.progress?.currentLessonId == item.id ||
            widget.progress?.itemFor(item.id)?.status ==
                LessonProgressStatus.inProgress;

    return CourseContinueStrip(
      locale: widget.locale,
      accent: EverydayEnglishCourse.progressColor,
      title: item.titleFor(english: en),
      isContinue: hasStarted,
      iconAsset: briefing?.iconAsset,
      emoji: briefing?.emoji ??
          (item.isChapterReview
              ? '📘'
              : item.isChallenge
                  ? '🏆'
                  : null),
      onContinue: () {
        ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.continueLearningClicked,
          {
            AnalyticsParams.lessonId: item.id,
            AnalyticsParams.chapterId: 'everyday_english',
            AnalyticsParams.from: 'learn_course_card',
          },
        );
        context.push('/learn/lesson/${item.id}');
      },
    );
  }
}

class _ChapterBlock extends StatelessWidget {
  const _ChapterBlock({
    required this.chapter,
    required this.locale,
    required this.progress,
    required this.forceUnlock,
    required this.expanded,
    required this.onToggle,
  });

  final EverydayEnglishChapter chapter;
  final ContentLocale locale;
  final LessonProgress? progress;
  final bool forceUnlock;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final unlocked = EverydayEnglishCourse.isChapterUnlocked(
      chapter,
      progress: progress,
      forceUnlock: forceUnlock,
    );
    final completed = chapter.completedCount(progress);
    final total = chapter.totalCount;
    final fraction = chapter.progressFraction(progress);
    final isChapterComplete = unlocked && total > 0 && completed >= total;
    const progressBarColor = EverydayEnglishCourse.progressColor;
    final headerBgAsset = EverydayEnglishCourse.chapterHeaderBgAssetFor(
      chapter.id,
    );
    final showHeaderBg = expanded && headerBgAsset != null;
    final previous = EverydayEnglishCourse.previousChapter(chapter);
    final canExpand = unlocked || previous != null || chapter.isComingSoon;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: expanded ? const Color(0xFFF7F7F7) : AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: expanded ? const Color(0xFFE6E6E6) : Colors.transparent,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: canExpand ? onToggle : null,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: const Radius.circular(14),
                bottom: expanded ? Radius.zero : const Radius.circular(14),
              ),
              child: Stack(
                children: [
                  if (showHeaderBg)
                    ChapterHeaderBackground(
                      asset: headerBgAsset,
                      alignment: Alignment.centerRight,
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      10,
                      12,
                      10,
                      showHeaderBg ? 52 : 12,
                    ),
                    child: Row(
                      children: [
                        ChapterIconBadge(
                          style: ChapterIcons.forEverydayEnglish(chapter.id),
                          // Keep full contrast on banner so locked worlds stay readable.
                          enabled: unlocked || showHeaderBg,
                          completed: isChapterComplete,
                          completedAccent: progressBarColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                chapter.titleFor(english: en),
                                style: textStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: showHeaderBg
                                      ? Colors.white
                                      : unlocked
                                          ? AppColors.headingBrown
                                          : AppColors.mutedGray,
                                ).copyWith(
                                  shadows: showHeaderBg
                                      ? [
                                          Shadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.55),
                                            blurRadius: 8,
                                            offset: const Offset(0, 1.5),
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                              if (chapter.isComingSoon && !expanded) ...[
                                const SizedBox(height: 2),
                                Text(
                                  en ? 'Coming soon' : 'เร็วๆ นี้',
                                  style: textStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.mutedGray,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        _ChapterProgressCapsule(
                          frosted: showHeaderBg,
                          unlocked: unlocked,
                          expanded: expanded,
                          fraction: fraction,
                          completed: completed,
                          total: total,
                          progressBarColor: progressBarColor,
                          textStyle: textStyle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded && unlocked)
            Padding(
              padding: EdgeInsets.fromLTRB(
                8,
                showHeaderBg ? 10 : 0,
                8,
                10,
              ),
              child: _ChapterExpandedBody(
                chapter: chapter,
                locale: locale,
                progress: progress,
                forceUnlock: forceUnlock,
              ),
            )
          else if (expanded && !unlocked)
            Padding(
              padding: EdgeInsets.fromLTRB(
                8,
                showHeaderBg ? 10 : 8,
                8,
                14,
              ),
              child: _ChapterLockedBody(
                chapter: chapter,
                locale: locale,
                previous: previous,
                progress: progress,
              ),
            ),
        ],
      ),
    );
  }
}

class _ChapterLockedBody extends StatelessWidget {
  const _ChapterLockedBody({
    required this.chapter,
    required this.locale,
    required this.previous,
    required this.progress,
  });

  final EverydayEnglishChapter chapter;
  final ContentLocale locale;
  final EverydayEnglishChapter? previous;
  final LessonProgress? progress;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final previousDone =
        previous == null || previous!.isFullyCompleted(progress);
    final message = (!previousDone && previous != null)
        ? ContentLocaleResolver.learnWorldUnlockByCompletingPrevious(
            locale: locale,
            previousWorldTitle: previous!.titleFor(english: en),
            lessonCount: previous!.totalCount,
          )
        : (en ? 'Coming soon' : 'เร็วๆ นี้');

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          const Icon(
            Icons.lock_rounded,
            size: 28,
            color: AppColors.mutedGray,
          ),
          const SizedBox(height: 8),
          Text(
            ContentLocaleResolver.learnWorldLockedLabel(locale),
            style: textStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.headingBrown,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedGray,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChapterProgressCapsule extends StatelessWidget {
  const _ChapterProgressCapsule({
    required this.frosted,
    required this.unlocked,
    required this.expanded,
    required this.fraction,
    required this.completed,
    required this.total,
    required this.progressBarColor,
    required this.textStyle,
  });

  final bool frosted;
  final bool unlocked;
  final bool expanded;
  final double fraction;
  final int completed;
  final int total;
  final Color progressBarColor;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) textStyle;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 56,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: unlocked ? fraction : 0,
              minHeight: 5,
              backgroundColor: AppColors.skillTrack,
              valueColor: AlwaysStoppedAnimation(
                !unlocked ? AppColors.skillTrack : progressBarColor,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$completed / $total',
          style: textStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.mutedGray,
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          expanded
              ? Icons.keyboard_arrow_down_rounded
              : Icons.chevron_right_rounded,
          size: 20,
          color: AppColors.mutedGray,
        ),
      ],
    );

    if (!frosted) return content;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            color: Colors.white.withValues(alpha: 0.50),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterExpandedBody extends ConsumerWidget {
  const _ChapterExpandedBody({
    required this.chapter,
    required this.locale,
    required this.progress,
    required this.forceUnlock,
  });

  final EverydayEnglishChapter chapter;
  final ContentLocale locale;
  final LessonProgress? progress;
  final bool forceUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emojiCompleted = ref.watch(emojiSpeakCompletedProvider);
    final speakChallengeCompleted = ref.watch(speakChallengeCompletedProvider);
    final wordChoiceCompleted = ref.watch(wordChoiceCompletedProvider);
    final storyBuilderCompleted = ref.watch(storyBuilderCompletedProvider);
    final whatsHappenCompleted = ref.watch(whatsHappenCompletedProvider);
    final useSections = chapter.chapterReviewItem != null ||
        chapter.endChallengeMissionItems.isNotEmpty;

    EverydayEnglishItemStatus statusOf(EverydayEnglishItem item) {
      return EverydayEnglishCourse.itemStatus(
        item,
        progress: progress,
        emojiSpeakCompleted: emojiCompleted,
        speakChallengeCompleted: speakChallengeCompleted,
        wordChoiceCompleted: wordChoiceCompleted,
        storyBuilderCompleted: storyBuilderCompleted,
        whatsHappenCompleted: whatsHappenCompleted,
        forceUnlock: forceUnlock,
      );
    }

    if (!useSections) {
      final entries = _nestMinigamesUnderParents(chapter.items);
      return Column(
        children: [
          for (var i = 0; i < entries.length; i++)
            _LessonPathEntry(
              entry: entries[i],
              isFirst: i == 0,
              isLast: i == entries.length - 1,
              locale: locale,
              statusOf: statusOf,
            ),
        ],
      );
    }

    final lessonRows = [
      for (final item in chapter.items)
        if (!item.isChapterReview &&
            !(item.isChallengeMission && item.unlockAfterLessonIds.isEmpty))
          item,
    ];
    final entries = _nestMinigamesUnderParents(lessonRows);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (entries.isNotEmpty) ...[
          for (var i = 0; i < entries.length; i++)
            _LessonPathEntry(
              entry: entries[i],
              isFirst: i == 0,
              isLast: i == entries.length - 1,
              locale: locale,
              statusOf: statusOf,
            ),
        ],
        if (chapter.chapterReviewItem case final review?) ...[
          const _SectionDivider(),
          _ChapterReviewRow(
            item: review,
            locale: locale,
            status: statusOf(review),
          ),
        ],
        if (chapter.endChallengeMissionItems.isNotEmpty) ...[
          const _SectionDivider(),
          _SectionLabel(
            label: ContentLocaleResolver.learnSectionChallengeMissions(locale),
            locale: locale,
            leading: '🏆',
          ),
          if (!forceUnlock && !chapter.chapterReviewCompleted(progress))
            _LockedSectionHint(
              message: ContentLocaleResolver.learnUnlockAfterChapterReview(
                locale,
              ),
              locale: locale,
            )
          else
            for (var i = 0; i < chapter.endChallengeMissionItems.length; i++)
              _LessonPathEntry(
                entry: _PathEntry(item: chapter.endChallengeMissionItems[i]),
                isFirst: i == 0,
                isLast: i == chapter.endChallengeMissionItems.length - 1,
                locale: locale,
                statusOf: statusOf,
              ),
        ],
      ],
    );
  }
}

class _PathEntry {
  const _PathEntry({required this.item, this.children = const []});

  final EverydayEnglishItem item;
  final List<EverydayEnglishItem> children;
}

/// Groups mini-games under their parent lesson
/// ([unlockAfterLessonIds].last). Challenge missions stay as main timeline nodes.
List<_PathEntry> _nestMinigamesUnderParents(List<EverydayEnglishItem> items) {
  final childrenByParent = <String, List<EverydayEnglishItem>>{};
  for (final item in items) {
    if (!item.isMiniGame || item.unlockAfterLessonIds.isEmpty) continue;
    final parentId = item.unlockAfterLessonIds.last;
    childrenByParent.putIfAbsent(parentId, () => []).add(item);
  }
  final nestedIds = {
    for (final kids in childrenByParent.values)
      for (final kid in kids) kid.id,
  };

  return [
    for (final item in items)
      if (!nestedIds.contains(item.id))
        _PathEntry(
          item: item,
          children: childrenByParent[item.id] ?? const [],
        ),
  ];
}

class _LessonPathEntry extends StatelessWidget {
  const _LessonPathEntry({
    required this.entry,
    required this.isFirst,
    required this.isLast,
    required this.locale,
    required this.statusOf,
  });

  final _PathEntry entry;
  final bool isFirst;
  final bool isLast;
  final ContentLocale locale;
  final EverydayEnglishItemStatus Function(EverydayEnglishItem) statusOf;

  @override
  Widget build(BuildContext context) {
    final parentStatus = statusOf(entry.item);
    final children = entry.children;

    return LessonTimelineRow(
      isFirst: isFirst,
      isLast: isLast,
      status: parentStatus.toNodeStatus,
      onTap: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LessonRowContent(
            item: entry.item,
            locale: locale,
            status: parentStatus,
          ),
          for (var i = 0; i < children.length; i++)
            _MinigameBranchRow(
              item: children[i],
              locale: locale,
              status: statusOf(children[i]),
              isLastChild: i == children.length - 1,
              topGap: i == 0 ? LessonPathRowMetrics.minigameBranchTopGap : 0,
            ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.label,
    required this.locale,
    this.leading,
  });

  final String label;
  final ContentLocale locale;
  final String? leading;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
      child: Text(
        leading == null ? label : '$leading $label',
        style: textStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppColors.mutedGray,
        ),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Divider(height: 1, thickness: 1, color: Color(0xFFE8E8E8)),
    );
  }
}

class _ChapterReviewRow extends StatelessWidget {
  const _ChapterReviewRow({
    required this.item,
    required this.locale,
    required this.status,
  });

  final EverydayEnglishItem item;
  final ContentLocale locale;
  final EverydayEnglishItemStatus status;

  static const _unlockedBackground = Color(0xFFF8FCFF);
  static const _unlockedBorder = Color(0xFFD8EEFF);
  static const _lockedBackground = Color(0xFFF8F8F8);
  static const _lockedBorder = Color(0xFFE0E0E0);
  static const _lockedTitle = Color(0xFF6B6B6B);

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final isCompleted = status == EverydayEnglishItemStatus.completed;
    final isLocked = status == EverydayEnglishItemStatus.locked;
    final canOpen = !isLocked && item.isPlayable;

    return LessonPathPressable(
      borderRadius: BorderRadius.circular(12),
      onTap: canOpen ? () => context.push('/learn/lesson/${item.id}') : null,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        decoration: BoxDecoration(
          color: isLocked ? _lockedBackground : _unlockedBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isLocked ? _lockedBorder : _unlockedBorder,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Opacity(
              opacity: isLocked ? 0.6 : 1,
              child: Text('📘', style: AppTheme.emoji(28)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.titleFor(english: en),
                          style: textStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isLocked ? _lockedTitle : AppColors.charcoal,
                          ),
                        ),
                      ),
                      if (!isLocked) ...[
                        Text(
                          ContentLocaleResolver.learnMinutes(
                            item.estimatedMinutes,
                            locale,
                          ),
                          style: textStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.mutedGray,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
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
                  const SizedBox(height: 6),
                  Text(
                    isLocked
                        ? ContentLocaleResolver.learnUnlockAfterAllLessons(
                            locale,
                          )
                        : ContentLocaleResolver
                            .learnSectionChapterReviewSubtitle(locale),
                    style: textStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedGray,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedSectionHint extends StatelessWidget {
  const _LockedSectionHint({
    required this.message,
    required this.locale,
  });

  final String message;
  final ContentLocale locale;

  static const _background = Color(0xFFF8F8F8);
  static const _border = Color(0xFFE0E0E0);
  static const _title = Color(0xFF6B6B6B);

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: textStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _title,
              ),
            ),
          ),
          const Icon(
            Icons.lock_rounded,
            size: 18,
            color: AppColors.mutedGray,
          ),
        ],
      ),
    );
  }
}

class _LessonRowContent extends StatelessWidget {
  const _LessonRowContent({
    required this.item,
    required this.locale,
    required this.status,
  });

  final EverydayEnglishItem item;
  final ContentLocale locale;
  final EverydayEnglishItemStatus status;

  void _open(BuildContext context) {
    if (item.isEmojiSpeak) {
      context.push('/learn/emoji-speak/${item.id}/intro');
      return;
    }
    if (item.isSpeakChallenge) {
      context.push('/learn/speak-challenge/${item.id}');
      return;
    }
    if (item.isWordChoice) {
      context.push('/learn/word-choice/${item.id}');
      return;
    }
    if (item.isStoryBuilder) {
      context.push('/learn/story-builder/${item.id}');
      return;
    }
    if (item.isWhatsHappen) {
      context.push('/learn/whats-happen/${item.id}');
      return;
    }
    final simulationId = item.simulationId;
    if (simulationId != null) {
      context.push('/mission/$simulationId');
      return;
    }
    context.push('/learn/lesson/${item.id}');
  }

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final isCompleted = status == EverydayEnglishItemStatus.completed;
    final isLocked = status == EverydayEnglishItemStatus.locked;
    final canOpen = !isLocked && item.isPlayable;

    if (item.isChallengeMission) {
      return LearnMissionPathCard(
        simulationId: item.simulationId ?? item.id,
        locale: locale,
        isLocked: isLocked,
        isCompleted: isCompleted,
        fallbackTitleEn: item.titleEn,
        fallbackTitleTh: item.titleTh,
        onTap: canOpen ? () => _open(context) : null,
      );
    }

    final title = item.isComingSoon ||
            item.isEmojiSpeak ||
            item.isSpeakChallenge ||
            item.isWordChoice ||
            item.isStoryBuilder ||
            item.isWhatsHappen
        ? item.titleFor(english: en)
        : item.isChallenge
            ? '🏆 ${item.titleFor(english: en)}'
            : '${item.code} ${item.titleFor(english: en)}';

    return LessonPathPressable(
      onTap: canOpen ? () => _open(context) : null,
      minHeight: LessonPathRowMetrics.lessonTitleMinHeight,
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
          if (!item.isComingSoon)
            Text(
              ContentLocaleResolver.learnEstimatedDuration(
                estimatedMinutes: item.estimatedMinutes,
                estimatedSeconds: item.estimatedSeconds,
                locale: locale,
              ),
              style: textStyle(
                fontSize: LessonPathRowMetrics.durationFontSize,
                fontWeight: FontWeight.w500,
                height: 1.2,
                color: LessonPathRowMetrics.durationColor(isLocked: isLocked),
              ),
            ),
          if (!item.isComingSoon) const SizedBox(width: 8),
          Icon(
            isCompleted
                ? Icons.check_circle_rounded
                : item.isComingSoon
                    ? Icons.schedule_rounded
                    : isLocked
                        ? Icons.lock_rounded
                        : Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.mutedGray,
          ),
        ],
      ),
    );
  }
}

class _MinigameBranchRow extends ConsumerWidget {
  const _MinigameBranchRow({
    required this.item,
    required this.locale,
    required this.status,
    required this.isLastChild,
    this.topGap = 0,
  });

  final EverydayEnglishItem item;
  final ContentLocale locale;
  final EverydayEnglishItemStatus status;
  final bool isLastChild;
  final double topGap;

  static const _chipBg = Color(0xFFF7F8FA);
  static const _chipBorder = Color(0xFFE6E8EC);

  void _open(BuildContext context) {
    if (item.isEmojiSpeak) {
      context.push('/learn/emoji-speak/${item.id}/intro');
      return;
    }
    if (item.isSpeakChallenge) {
      context.push('/learn/speak-challenge/${item.id}');
      return;
    }
    if (item.isWordChoice) {
      context.push('/learn/word-choice/${item.id}');
      return;
    }
    if (item.isStoryBuilder) {
      context.push('/learn/story-builder/${item.id}');
      return;
    }
    if (item.isWhatsHappen) {
      context.push('/learn/whats-happen/${item.id}');
      return;
    }
    final simulationId = item.simulationId;
    if (simulationId != null) {
      context.push('/mission/$simulationId');
    }
  }

  bool _isPerfect(WidgetRef ref) {
    if (item.isEmojiSpeak) {
      return ref.watch(emojiSpeakPerfectProvider).contains(item.id);
    }
    if (item.isWordChoice) {
      return ref.watch(wordChoicePerfectProvider).contains(item.id);
    }
    if (item.isSpeakChallenge) {
      return ref.watch(speakChallengePerfectProvider).contains(item.id);
    }
    if (item.isStoryBuilder) {
      return ref.watch(storyBuilderPerfectProvider).contains(item.id);
    }
    if (item.isWhatsHappen) {
      return ref.watch(whatsHappenPerfectProvider).contains(item.id);
    }
    return false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final isCompleted = status == EverydayEnglishItemStatus.completed;
    final isLocked = status == EverydayEnglishItemStatus.locked;
    final canOpen = !isLocked && item.isPlayable;
    final isPerfect = _isPerfect(ref);
    const branchColor = Color(0xFFD9D9D9);

    final label = item.isChallengeMission
        ? '🎙️ ${item.titleFor(english: en)}'
        : item.titleFor(english: en);

    return LessonPathPressable(
      onTap: canOpen ? () => _open(context) : null,
      minHeight: LessonPathRowMetrics.lessonTitleMinHeight,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 22,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: -LessonPathRowMetrics.minigameBranchStemOverlap,
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: CustomPaint(
                      painter: _MinigameBranchPainter(
                        lineColor: branchColor,
                        isLastChild: isLastChild,
                        topGap: topGap,
                        stemOverlap:
                            LessonPathRowMetrics.minigameBranchStemOverlap,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  top: topGap +
                      LessonPathRowMetrics.minigameBranchChipTopPadding,
                  bottom: LessonPathRowMetrics.minigameBranchChipBottomPadding,
                ),
                child: Row(
                  children: [
                    Container(
                      height: LessonPathRowMetrics.minigameBranchChipHeight,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _chipBg,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: _chipBorder),
                      ),
                      child: _MinigameChipLabel(
                        label: label,
                        isEnglish: en,
                        isLocked: isLocked,
                        isPerfect: isPerfect,
                      ),
                    ),
                    if (isCompleted || isLocked) ...[
                      const Spacer(),
                      Icon(
                        isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.lock_rounded,
                        size: 16,
                        color: AppColors.mutedGray,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MinigameChipLabel extends StatelessWidget {
  const _MinigameChipLabel({
    required this.label,
    required this.isEnglish,
    required this.isLocked,
    required this.isPerfect,
  });

  final String label;
  final bool isEnglish;
  final bool isLocked;
  final bool isPerfect;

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
    final textStyle = isEnglish ? AppTheme.latin : AppTheme.thai;
    final space = label.indexOf(' ');
    final hasLeadingEmoji = space > 0;
    final emoji = hasLeadingEmoji ? label.substring(0, space) : null;
    final rest = hasLeadingEmoji ? label.substring(space + 1) : label;

    Widget? emojiWidget;
    if (emoji != null) {
      final raw = Text(emoji, style: AppTheme.emoji(14));
      emojiWidget = isLocked
          ? ColorFiltered(
              colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
              child: raw,
            )
          : raw;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isPerfect) Text('⭐', style: AppTheme.emoji(13)),
        if (emojiWidget != null) emojiWidget,
        if (emojiWidget != null || isPerfect) const SizedBox(width: 6),
        Text(
          rest,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isLocked ? AppColors.mutedGray : AppColors.charcoal,
          ),
        ),
      ],
    );
  }
}

/// Draws `│` + `└──` tree chrome for a nested mini-game row.
class _MinigameBranchPainter extends CustomPainter {
  _MinigameBranchPainter({
    required this.lineColor,
    required this.isLastChild,
    this.topGap = 0,
    this.stemOverlap = 0,
  });

  final Color lineColor;
  final bool isLastChild;
  final double topGap;
  final double stemOverlap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    // Coordinate space starts [stemOverlap] above the branch row so the
    // stem meets the parent title text / node center.
    final elbowY =
        stemOverlap + LessonPathRowMetrics.minigameBranchElbowY(topGap);
    final x = size.width * 0.35;

    canvas.drawLine(
      Offset(x, 0),
      Offset(x, isLastChild ? elbowY : size.height),
      paint,
    );
    canvas.drawLine(Offset(x, elbowY), Offset(size.width - 2, elbowY), paint);
  }

  @override
  bool shouldRepaint(covariant _MinigameBranchPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.isLastChild != isLastChild ||
        oldDelegate.topGap != topGap ||
        oldDelegate.stemOverlap != stemOverlap;
  }
}

extension on EverydayEnglishItemStatus {
  LessonNodeStatus get toNodeStatus {
    switch (this) {
      case EverydayEnglishItemStatus.completed:
        return LessonNodeStatus.completed;
      case EverydayEnglishItemStatus.inProgress:
        return LessonNodeStatus.inProgress;
      case EverydayEnglishItemStatus.notStarted:
        return LessonNodeStatus.notStarted;
      case EverydayEnglishItemStatus.locked:
        return LessonNodeStatus.locked;
    }
  }
}
