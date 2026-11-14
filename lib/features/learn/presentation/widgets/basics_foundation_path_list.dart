import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/simulation_display.dart';
import '../../domain/foundation_path.dart';
import '../../domain/lesson_briefings.dart';
import 'chapter_emoji_badge.dart';
import 'chapter_header_background.dart';
import 'learn_mission_path_card.dart';
import 'lesson_node_status.dart';
import 'lesson_timeline_row.dart';

extension on FoundationNodeStatus {
  LessonNodeStatus get toNodeStatus {
    switch (this) {
      case FoundationNodeStatus.completed:
      case FoundationNodeStatus.skipped:
        return LessonNodeStatus.completed;
      case FoundationNodeStatus.inProgress:
        return LessonNodeStatus.inProgress;
      case FoundationNodeStatus.notStarted:
        return LessonNodeStatus.notStarted;
      case FoundationNodeStatus.locked:
      case FoundationNodeStatus.comingSoon:
        return LessonNodeStatus.locked;
    }
  }
}

String? foundationChapterHeaderBgAsset(String chapterId) {
  switch (chapterId) {
    case 'first_conversation':
    case 'first_contact':
    case 'polite_survival':
      return 'assets/images/learn/first_contact_header_bg.webp';
    case 'people_feelings_family':
    case 'people_family':
    case 'people_around_you':
      return 'assets/images/learn/people_around_you_header_bg.webp';
    case 'numbers_shopping':
    case 'numbers_time_shopping':
    case 'numbers_daily_utility':
      return 'assets/images/learn/numbers_daily_utility_header_bg.webp';
    case 'talk_about_yourself':
    case 'about_me':
    case 'ask_find_close':
    case 'ask_review':
    case 'expressing_yourself':
      return 'assets/images/learn/expressing_yourself_header_bg.webp';
    default:
      return null;
  }
}

/// Path Finale — after numbered chapters, no chapter index.
class FoundationPathFinaleBlock extends StatelessWidget {
  const FoundationPathFinaleBlock({
    super.key,
    required this.path,
    required this.finale,
    required this.locale,
    required this.lessonProgress,
    required this.forceUnlock,
    required this.expanded,
    required this.onToggle,
  });

  final FoundationPath path;
  final FoundationPathChapter finale;
  final ContentLocale locale;
  final LessonProgress? lessonProgress;
  final bool forceUnlock;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return FoundationChapterBlock(
      path: path,
      chapter: finale,
      locale: locale,
      lessonProgress: lessonProgress,
      forceUnlock: forceUnlock,
      expanded: expanded,
      onToggle: onToggle,
    );
  }
}

class FoundationChapterBlock extends StatelessWidget {
  const FoundationChapterBlock({
    super.key,
    required this.path,
    required this.chapter,
    required this.locale,
    required this.lessonProgress,
    required this.forceUnlock,
    required this.expanded,
    required this.onToggle,
  });

  final FoundationPath path;
  final FoundationPathChapter chapter;
  final ContentLocale locale;
  final LessonProgress? lessonProgress;
  final bool forceUnlock;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final coreItems =
        chapter.items.where((n) => n.countsTowardProgress).toList();
    final completed =
        coreItems.where((n) => path.progress.doneNodeIds.contains(n.id)).length;
    final total = coreItems.length;
    final unlocked = forceUnlock ||
        chapter.items.any(
          (n) =>
              path.isNodeUnlocked(n, forceUnlock: forceUnlock) ||
              path.progress.doneNodeIds.contains(n.id),
        );
    final fraction = total == 0 ? 0.0 : completed / total;
    final isChapterComplete = unlocked && total > 0 && completed >= total;
    const progressBarColor = AppColors.journeyProgress;
    final headerBgAsset = foundationChapterHeaderBgAsset(chapter.id);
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
                          style: ChapterIcons.forBasics(
                            _legacyStyleId(chapter.id),
                          ),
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
                            ),
                          ),
                        ),
                        if (!unlocked)
                          const Icon(
                            Icons.lock_rounded,
                            size: 18,
                            color: AppColors.mutedGray,
                          )
                        else
                          Icon(
                            expanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: showHeaderBg
                                ? Colors.white
                                : AppColors.mutedGray,
                          ),
                      ],
                    ),
                  ),
                  if (expanded && unlocked)
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 10,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 5,
                          backgroundColor: Colors.white.withValues(alpha: 0.35),
                          valueColor: const AlwaysStoppedAnimation(
                            progressBarColor,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (expanded && unlocked)
            _FoundationNodeList(
              path: path,
              chapter: chapter,
              locale: locale,
              lessonProgress: lessonProgress,
              forceUnlock: forceUnlock,
            ),
        ],
      ),
    );
  }

  static String _legacyStyleId(String chapterId) {
    switch (chapterId) {
      case 'first_conversation':
      case 'polite_survival':
        return 'first_contact';
      case 'people_feelings_family':
      case 'people_family':
        return 'people_around_you';
      case 'numbers_shopping':
      case 'numbers_time_shopping':
        return 'numbers_daily_utility';
      case 'talk_about_yourself':
      case 'about_me':
      case 'ask_find_close':
      case 'ask_review':
        return 'expressing_yourself';
      default:
        return chapterId;
    }
  }
}

class _FoundationNodeList extends ConsumerWidget {
  const _FoundationNodeList({
    required this.path,
    required this.chapter,
    required this.locale,
    required this.lessonProgress,
    required this.forceUnlock,
  });

  final FoundationPath path;
  final FoundationPathChapter chapter;
  final ContentLocale locale;
  final LessonProgress? lessonProgress;
  final bool forceUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = chapter.items;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            LessonTimelineRow(
              isFirst: i == 0,
              isLast: i == items.length - 1,
              status: path
                  .nodeStatus(
                    items[i],
                    lessonProgress: lessonProgress,
                    forceUnlock: forceUnlock,
                  )
                  .toNodeStatus,
              completedColor: LessonNodeColors.basicsCompleted,
              inProgressColor: LessonNodeColors.basicsInProgress,
              onTap: null,
              child: _FoundationNodeRow(
                path: path,
                node: items[i],
                locale: locale,
                lessonProgress: lessonProgress,
                forceUnlock: forceUnlock,
              ),
            ),
        ],
      ),
    );
  }
}

class _FoundationNodeRow extends ConsumerWidget {
  const _FoundationNodeRow({
    required this.path,
    required this.node,
    required this.locale,
    required this.lessonProgress,
    required this.forceUnlock,
  });

  final FoundationPath path;
  final FoundationPathNode node;
  final ContentLocale locale;
  final LessonProgress? lessonProgress;
  final bool forceUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final textStyle = en ? AppTheme.latin : AppTheme.thai;
    final status = path.nodeStatus(
      node,
      lessonProgress: lessonProgress,
      forceUnlock: forceUnlock,
    );
    final isCompleted = status == FoundationNodeStatus.completed ||
        status == FoundationNodeStatus.skipped;
    final isLocked = status == FoundationNodeStatus.locked ||
        status == FoundationNodeStatus.comingSoon;
    final canOpen = !isLocked && node.isPlayable;

    void open() {
      ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.lessonCardClicked,
        {
          AnalyticsParams.lessonId: node.id,
          AnalyticsParams.chapterId: 'basics',
        },
      );
      context.push(FoundationPath.routeForNode(node));
    }

    if (node.type == FoundationNodeType.mission) {
      return LearnMissionPathCard(
        simulationId: node.simulationId ?? node.id,
        locale: locale,
        isLocked: isLocked,
        isCompleted: isCompleted,
        fallbackTitleEn: node.titleEn,
        fallbackTitleTh: node.titleTh,
        onTap: canOpen ? open : null,
      );
    }

    final title = node.displayTitleFor(english: en);

    return LessonPathPressable(
      onTap: canOpen ? open : null,
      minHeight: LessonPathRowMetrics.lessonTitleMinHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (node.mapIconAsset() != null) ...[
            Opacity(
              opacity: isLocked ? 0.45 : 1,
              child: Image.asset(
                node.mapIconAsset()!,
                width: 22,
                height: 22,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Text(
                  node.mapEmoji() ?? '🎮',
                  style: AppTheme.emoji(18),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              status == FoundationNodeStatus.comingSoon
                  ? '$title · ${en ? 'Coming soon' : 'เร็วๆ นี้'}'
                  : title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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
              estimatedMinutes: node.estimatedMinutes ?? 3,
              estimatedSeconds: node.estimatedSeconds,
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

class FoundationContinueStripData {
  const FoundationContinueStripData({
    required this.node,
    required this.hasStarted,
  });

  final FoundationPathNode node;
  final bool hasStarted;
}

FoundationContinueStripData? foundationContinueData(FoundationPath path) {
  final id = path.nextPlayableCoreNodeId();
  if (id == null) return null;
  final node = path.nodeById(id);
  if (node == null || !node.isPlayable) return null;
  final hasStarted = path.progress.completedCount > 0 ||
      path.progress.currentNodeId == node.id;
  return FoundationContinueStripData(node: node, hasStarted: hasStarted);
}

String? foundationContinueIcon(FoundationPathNode node) {
  if (node.type == FoundationNodeType.lesson ||
      node.type == FoundationNodeType.pronunciation) {
    return LessonBriefings.byId(node.lessonId ?? node.id)?.iconAsset;
  }
  if (node.type == FoundationNodeType.mission) {
    final sim = node.simulationId ?? node.id;
    return SimulationBriefings.bannerAssetFor(sim);
  }
  return node.mapIconAsset();
}

String? foundationContinueEmoji(FoundationPathNode node) {
  if (node.type == FoundationNodeType.lesson ||
      node.type == FoundationNodeType.pronunciation) {
    return LessonBriefings.byId(node.lessonId ?? node.id)?.emoji;
  }
  if (node.type == FoundationNodeType.mission) {
    final sim = node.simulationId ?? node.id;
    return SimulationBriefings.bannerEmojiFor(sim);
  }
  if (node.mapIconAsset() != null) return null;
  return node.mapEmoji() ?? '📘';
}
