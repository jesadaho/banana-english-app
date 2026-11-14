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
import '../../../emoji_speak/domain/emoji_speak_progress.dart';
import '../../data/foundation_path_providers.dart';
import '../../domain/basics_course.dart';
import '../../domain/foundation_path.dart';
import '../../domain/learn_card_expansion.dart';
import '../../domain/lesson_briefings.dart';
import 'basics_foundation_path_list.dart';
import 'course_continue_strip.dart';
import 'chapter_emoji_badge.dart';
import 'chapter_header_background.dart';
import 'lesson_node_status.dart';
import 'lesson_timeline_row.dart';

/// Expandable Basics course card with nested chapter → lesson rows.
class BasicsCourseCard extends ConsumerStatefulWidget {
  const BasicsCourseCard({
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
  ConsumerState<BasicsCourseCard> createState() => _BasicsCourseCardState();
}

class _BasicsCourseCardState extends ConsumerState<BasicsCourseCard> {
  static const _courseId = LearnCardExpansionSnapshot.courseBasics;

  @override
  Widget build(BuildContext context) {
    final expansion = ref.watch(learnCardExpansionProvider);
    final expandedChapterIds = expansion.chaptersFor(_courseId);
    final forceUnlock = ref.watch(debugUnlockAllLessonsProvider);
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final pathAsync = ref.watch(foundationV2PathProvider);
    final path = pathAsync.valueOrNull;

    final completed = path?.progress.completedCount ??
        BasicsCourse.completedCount(widget.progress);
    final total = path?.progress.totalCount ?? BasicsCourse.totalCount;
    final fraction = path?.progress.fraction ??
        BasicsCourse.progressFraction(widget.progress);
    const progressBarColor = AppColors.journeyProgress;

    final resumeLessonId = path?.nextPlayableCoreNodeId() ??
        BasicsCourse.nextPlayableLessonId(widget.progress);
    final resumeChapterId = resumeLessonId == null
        ? null
        : (path?.chapterForNode(resumeLessonId)?.id ??
            BasicsCourse.chapterForLesson(resumeLessonId)?.id);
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
                    'assets/images/learn/basics.webp',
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
                                'basics',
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
                          'basics',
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
                if (path != null)
                  ..._foundationBody(
                    path: path,
                    expandedChapterIds: expandedChapterIds,
                    forceUnlock: forceUnlock,
                  )
                else ...[
                  if (pathAsync.isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      ),
                    ),
                  if (_continueStrip(context) case final strip?) ...[
                    strip,
                    const SizedBox(height: 10),
                  ],
                  for (var i = 0; i < BasicsCourse.chapters.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    _ChapterBlock(
                      chapter: BasicsCourse.chapters[i],
                      locale: widget.locale,
                      progress: widget.progress,
                      forceUnlock: forceUnlock,
                      expanded: expandedChapterIds
                          .contains(BasicsCourse.chapters[i].id),
                      onToggle: () {
                        ref
                            .read(learnCardExpansionProvider.notifier)
                            .toggleChapter(
                              _courseId,
                              BasicsCourse.chapters[i].id,
                            );
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _foundationBody({
    required FoundationPath path,
    required Set<String> expandedChapterIds,
    required bool forceUnlock,
  }) {
    final continueData = foundationContinueData(path);
    return [
      if (continueData != null) ...[
        _foundationContinueStrip(path, continueData),
        const SizedBox(height: 10),
      ],
      for (var i = 0; i < path.chapters.length; i++) ...[
        if (i > 0) const SizedBox(height: 6),
        FoundationChapterBlock(
          path: path,
          chapter: path.chapters[i],
          locale: widget.locale,
          lessonProgress: widget.progress,
          forceUnlock: forceUnlock,
          expanded: expandedChapterIds.contains(path.chapters[i].id),
          onToggle: () {
            ref.read(learnCardExpansionProvider.notifier).toggleChapter(
                  _courseId,
                  path.chapters[i].id,
                );
          },
        ),
      ],
      if (path.pathFinale != null) ...[
        const SizedBox(height: 10),
        FoundationPathFinaleBlock(
          path: path,
          finale: path.pathFinale!,
          locale: widget.locale,
          lessonProgress: widget.progress,
          forceUnlock: forceUnlock,
          expanded: expandedChapterIds.contains(path.pathFinale!.id),
          onToggle: () {
            ref.read(learnCardExpansionProvider.notifier).toggleChapter(
                  _courseId,
                  path.pathFinale!.id,
                );
          },
        ),
      ],
    ];
  }

  Widget _foundationContinueStrip(
    FoundationPath path,
    FoundationContinueStripData data,
  ) {
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final node = data.node;
    return CourseContinueStrip(
      locale: widget.locale,
      accent: BasicsCourse.progressColor,
      title: node.titleFor(english: en),
      isContinue: data.hasStarted,
      iconAsset: foundationContinueIcon(node),
      emoji: foundationContinueEmoji(node),
      onContinue: () {
        ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.continueLearningClicked,
          {
            AnalyticsParams.lessonId: node.id,
            AnalyticsParams.chapterId: 'basics',
            AnalyticsParams.from: 'learn_course_card',
          },
        );
        context.push(FoundationPath.routeForNode(node));
      },
    );
  }

  Widget? _continueStrip(BuildContext context) {
    final nextId = BasicsCourse.nextPlayableLessonId(widget.progress);
    if (nextId == null) return null;
    final item = BasicsCourse.itemById(nextId);
    if (item == null) return null;
    final en = ContentLocaleResolver.isEnglish(widget.locale);
    final briefing = LessonBriefings.byId(item.id);
    final hasStarted = BasicsCourse.completedCount(widget.progress) > 0 ||
        widget.progress?.currentLessonId == item.id ||
        widget.progress?.itemFor(item.id)?.status ==
            LessonProgressStatus.inProgress;

    return CourseContinueStrip(
      locale: widget.locale,
      accent: BasicsCourse.progressColor,
      title: item.titleFor(english: en),
      isContinue: hasStarted,
      iconAsset: briefing?.iconAsset,
      emoji: briefing?.emoji,
      onContinue: () {
        ref.read(analyticsServiceProvider).log(
          AnalyticsEvents.continueLearningClicked,
          {
            AnalyticsParams.lessonId: item.id,
            AnalyticsParams.chapterId: 'basics',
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

  final BasicsChapter chapter;
  final ContentLocale locale;
  final LessonProgress? progress;
  final bool forceUnlock;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final unlocked = forceUnlock || chapter.isUnlocked;
    final completed = chapter.completedCount(progress);
    final total = chapter.totalCount;
    final fraction = chapter.progressFraction(progress);
    final isChapterComplete = unlocked && total > 0 && completed >= total;
    const progressBarColor = AppColors.journeyProgress;
    final headerBgAsset = _basicsChapterHeaderBgAsset(chapter.id);
    final showHeaderBg = expanded && unlocked && headerBgAsset != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: expanded && unlocked ? const Color(0xFFF7F7F7) : AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: expanded && unlocked
              ? const Color(0xFFE6E6E6)
              : Colors.transparent,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: unlocked ? onToggle : null,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                top: const Radius.circular(14),
                bottom: expanded && unlocked
                    ? Radius.zero
                    : const Radius.circular(14),
              ),
              child: Stack(
                children: [
                  if (showHeaderBg)
                    ChapterHeaderBackground(asset: headerBgAsset),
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
                          style: ChapterIcons.forBasics(chapter.id),
                          enabled: unlocked || showHeaderBg,
                          completed: isChapterComplete,
                          completedAccent: progressBarColor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            chapter.titleFor(english: en),
                            style: textStyle(
                              fontSize: 13.5,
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
              padding: EdgeInsets.only(top: showHeaderBg ? 10 : 0),
              child: _ChapterLessonList(
                chapter: chapter,
                locale: locale,
                progress: progress,
                forceUnlock: forceUnlock,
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
          !unlocked
              ? Icons.lock_rounded
              : expanded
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

String? _basicsChapterHeaderBgAsset(String chapterId) {
  switch (chapterId) {
    case 'first_contact':
      return 'assets/images/learn/first_contact_header_bg.webp';
    case 'people_around_you':
      return 'assets/images/learn/people_around_you_header_bg.webp';
    case 'numbers_daily_utility':
      return 'assets/images/learn/numbers_daily_utility_header_bg.webp';
    case 'expressing_yourself':
      return 'assets/images/learn/expressing_yourself_header_bg.webp';
    default:
      return null;
  }
}

class _ChapterLessonList extends ConsumerWidget {
  const _ChapterLessonList({
    required this.chapter,
    required this.locale,
    required this.progress,
    required this.forceUnlock,
  });

  final BasicsChapter chapter;
  final ContentLocale locale;
  final LessonProgress? progress;
  final bool forceUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emojiCompleted = ref.watch(emojiSpeakCompletedProvider);
    final entries = _nestBasicsMinigames(chapter.items);

    BasicsItemStatus statusOf(BasicsItem item) {
      return BasicsCourse.itemStatus(
        item,
        progress: progress,
        emojiSpeakCompleted: emojiCompleted,
        forceUnlock: forceUnlock,
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++)
            _BasicsPathEntry(
              entry: entries[i],
              isFirst: i == 0,
              isLast: i == entries.length - 1,
              locale: locale,
              statusOf: statusOf,
            ),
        ],
      ),
    );
  }
}

class _BasicsPathEntryData {
  const _BasicsPathEntryData({required this.item, this.children = const []});

  final BasicsItem item;
  final List<BasicsItem> children;
}

List<_BasicsPathEntryData> _nestBasicsMinigames(List<BasicsItem> items) {
  final childrenByParent = <String, List<BasicsItem>>{};
  final nestedIds = <String>{};

  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    if (!item.isEmojiSpeak) continue;
    final parentId = item.unlockAfterLessonIds.isNotEmpty
        ? item.unlockAfterLessonIds.last
        : () {
            for (var j = i - 1; j >= 0; j--) {
              if (!items[j].isEmojiSpeak) return items[j].id;
            }
            return null;
          }();
    if (parentId == null) continue;
    childrenByParent.putIfAbsent(parentId, () => []).add(item);
    nestedIds.add(item.id);
  }

  return [
    for (final item in items)
      if (!nestedIds.contains(item.id))
        _BasicsPathEntryData(
          item: item,
          children: childrenByParent[item.id] ?? const [],
        ),
  ];
}

class _BasicsPathEntry extends ConsumerWidget {
  const _BasicsPathEntry({
    required this.entry,
    required this.isFirst,
    required this.isLast,
    required this.locale,
    required this.statusOf,
  });

  final _BasicsPathEntryData entry;
  final bool isFirst;
  final bool isLast;
  final ContentLocale locale;
  final BasicsItemStatus Function(BasicsItem) statusOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parentStatus = statusOf(entry.item);
    final children = entry.children;

    return LessonTimelineRow(
      isFirst: isFirst,
      isLast: isLast,
      status: parentStatus.toNodeStatus,
      completedColor: LessonNodeColors.basicsCompleted,
      inProgressColor: LessonNodeColors.basicsInProgress,
      onTap: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BasicsLessonRowContent(
            item: entry.item,
            locale: locale,
            status: parentStatus,
          ),
          for (var i = 0; i < children.length; i++)
            _BasicsMinigameBranchRow(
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

class _BasicsLessonRowContent extends ConsumerWidget {
  const _BasicsLessonRowContent({
    required this.item,
    required this.locale,
    required this.status,
  });

  final BasicsItem item;
  final ContentLocale locale;
  final BasicsItemStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final isCompleted = status == BasicsItemStatus.completed;
    final isLocked = status == BasicsItemStatus.locked;
    final canOpen = !isLocked && item.isPlayable;

    final title = item.isEmojiSpeak
        ? item.titleFor(english: en)
        : '${item.code} ${item.titleFor(english: en)}';

    return LessonPathPressable(
      onTap: canOpen
          ? () {
              ref.read(analyticsServiceProvider).log(
                AnalyticsEvents.lessonCardClicked,
                {
                  AnalyticsParams.lessonId: item.id,
                  AnalyticsParams.chapterId: 'basics',
                },
              );
              if (item.isEmojiSpeak) {
                context.push('/learn/emoji-speak/${item.id}/intro');
              } else {
                context.push('/learn/lesson/${item.id}');
              }
            }
          : null,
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
    );
  }
}

class _BasicsMinigameBranchRow extends ConsumerWidget {
  const _BasicsMinigameBranchRow({
    required this.item,
    required this.locale,
    required this.status,
    required this.isLastChild,
    this.topGap = 0,
  });

  final BasicsItem item;
  final ContentLocale locale;
  final BasicsItemStatus status;
  final bool isLastChild;
  final double topGap;

  static const _chipBg = Color(0xFFF7F8FA);
  static const _chipBorder = Color(0xFFE6E8EC);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final isCompleted = status == BasicsItemStatus.completed;
    final isLocked = status == BasicsItemStatus.locked;
    final canOpen = !isLocked && item.isPlayable;
    final isPerfect = ref.watch(emojiSpeakPerfectProvider).contains(item.id);
    const branchColor = Color(0xFFD9D9D9);

    return LessonPathPressable(
      onTap: canOpen
          ? () {
              ref.read(analyticsServiceProvider).log(
                AnalyticsEvents.lessonCardClicked,
                {
                  AnalyticsParams.lessonId: item.id,
                  AnalyticsParams.chapterId: 'basics',
                },
              );
              context.push('/learn/emoji-speak/${item.id}/intro');
            }
          : null,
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
                      painter: _BasicsMinigameBranchPainter(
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
                      child: _BasicsMinigameChipLabel(
                        label: item.titleFor(english: en),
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

class _BasicsMinigameChipLabel extends StatelessWidget {
  const _BasicsMinigameChipLabel({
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

class _BasicsMinigameBranchPainter extends CustomPainter {
  _BasicsMinigameBranchPainter({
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
  bool shouldRepaint(covariant _BasicsMinigameBranchPainter oldDelegate) {
    return oldDelegate.lineColor != lineColor ||
        oldDelegate.isLastChild != isLastChild ||
        oldDelegate.topGap != topGap ||
        oldDelegate.stemOverlap != stemOverlap;
  }
}

extension on BasicsItemStatus {
  LessonNodeStatus get toNodeStatus {
    switch (this) {
      case BasicsItemStatus.completed:
        return LessonNodeStatus.completed;
      case BasicsItemStatus.inProgress:
        return LessonNodeStatus.inProgress;
      case BasicsItemStatus.notStarted:
        return LessonNodeStatus.notStarted;
      case BasicsItemStatus.locked:
        return LessonNodeStatus.locked;
    }
  }
}
