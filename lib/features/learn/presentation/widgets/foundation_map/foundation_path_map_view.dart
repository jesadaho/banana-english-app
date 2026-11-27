import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/analytics/analytics_events.dart';
import '../../../../../core/config/content_locale.dart';
import '../../../../../core/feedback/app_haptics.dart';
import '../../../../../core/providers/app_providers.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../core/widgets/app_page_header.dart';
import '../../../../../domain/entities/entities.dart';
import '../../../../describe_it/domain/describe_it_pools.dart';
import '../../../../emoji_speak/domain/emoji_speak_economy.dart';
import '../../../../home/presentation/widgets/out_of_bananas_sheet.dart';
import '../../../../new_words/domain/new_words_pools.dart';
import '../../../../in_on_at/domain/in_on_at_content.dart';
import '../../../../in_on_at/presentation/in_on_at_start.dart';
import '../../../../say_it_in_english/domain/say_it_topics.dart';
import '../../../data/foundation_path_providers.dart';
import '../../../domain/foundation_path.dart';
import '../../../domain/foundation_path_version.dart';
import '../../../domain/foundation_v5_content.dart';
import '../../../domain/learn_chapters.dart';
import '../../../domain/selected_learn_course_tab.dart';
import '../../scenario_intro_screen.dart';
import '../../skip_quiz/skip_quiz_confirm_sheet.dart';
import 'foundation_path_layout.dart';
import 'foundation_path_node_button.dart';
import 'foundation_path_node_sheet.dart';
import 'foundation_path_trail_painter.dart';
import 'foundation_path_zone_sheet.dart';
import 'path_tutorial.dart';
import '../../../../subscription/subscription_access.dart';

class FoundationPathMapView extends ConsumerStatefulWidget {
  const FoundationPathMapView({
    super.key,
    this.courseId = 'foundation',
  });

  /// `foundation` (Basics) or `adventure_a2` (Adventure tab).
  final String courseId;

  bool get _isAdventure => courseId == 'adventure_a2';

  @override
  ConsumerState<FoundationPathMapView> createState() =>
      FoundationPathMapViewState();
}

enum _MapAnchorId { path, skip, firstLesson, current }

class FoundationPathMapViewState extends ConsumerState<FoundationPathMapView>
    implements PathTutorialMapApi {
  final _scrollController = ScrollController();
  final _anchors = <_MapAnchorId, State>{};
  var _didScrollToCurrent = false;
  String? _followedCurrentId;
  String? _jumpedNodeId;
  int? _zoneIndex;

  late final StateController<PathTutorialMapApi?> _mapApi;

  @override
  void initState() {
    super.initState();
    _mapApi = ref.read(pathTutorialMapApiProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapApi.state = this;
    });
  }

  @override
  void dispose() {
    // `ref` throws inside dispose; clear after the tree is finalized.
    final mapApi = _mapApi;
    Future.microtask(() {
      if (mapApi.state == this) mapApi.state = null;
    });
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(FoundationPathMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.courseId == widget.courseId) return;
    _zoneIndex = null;
    _jumpedNodeId = null;
    _followedCurrentId = null;
    _didScrollToCurrent = false;
  }

  Key _chapterTitleKey(int number) =>
      ValueKey('foundation-chapter-title-$number');

  void _attachAnchor(_MapAnchorId id, State state) {
    _anchors[id] = state;
  }

  void _detachAnchor(_MapAnchorId id, State state) {
    if (_anchors[id] == state) _anchors.remove(id);
  }

  BuildContext? _anchorContext(_MapAnchorId id) {
    final state = _anchors[id];
    if (state == null || !state.mounted) return null;
    return state.context;
  }

  @override
  bool get hasPathSpotlight => _anchorContext(_MapAnchorId.path) != null;

  @override
  Rect? spotlightGlobalRect(PathTutorialStepId id) {
    switch (id) {
      case PathTutorialStepId.path:
        return pathTutorialRectForContext(_anchorContext(_MapAnchorId.path));
      case PathTutorialStepId.banana:
        return null;
      case PathTutorialStepId.skipChapter:
        return pathTutorialRectForContext(_anchorContext(_MapAnchorId.skip));
      case PathTutorialStepId.firstLesson:
        return pathTutorialRectForContext(
          _anchorContext(_MapAnchorId.firstLesson),
        );
    }
  }

  FoundationPathNode? _tutorialFirstLesson(FoundationPath path) {
    // Level Test placement: point at the entry stage, not chapter 1.
    final currentId = _currentNodeId(
      path,
      ref.read(debugUnlockAllLessonsProvider),
    );
    final current = currentId == null ? null : path.nodeById(currentId);
    if (current != null && current.countsTowardProgress && current.isPlayable) {
      return current;
    }
    for (final chapter in path.chapters) {
      if (chapter.number != 1 && chapter != path.chapters.first) continue;
      for (final node in chapter.items) {
        if (node.countsTowardProgress && node.isPlayable) return node;
      }
    }
    return path.zones.isEmpty ? null : path.zones.first.firstPlayableNode;
  }

  FoundationPathChapter? _tutorialSkipChapter(FoundationPath path) {
    final currentId = _currentNodeId(
      path,
      ref.read(debugUnlockAllLessonsProvider),
    );
    final zone = _visibleZone(path, currentId, path.zones);
    // The chapter right after the one the learner starts in.
    final startIndex = currentId == null
        ? -1
        : zone.chapters.indexWhere(
            (chapter) => chapter.items.any((node) => node.id == currentId),
          );
    if (startIndex > 0) {
      final next = startIndex + 1;
      if (next < zone.chapters.length && zone.chapters[next].items.isNotEmpty) {
        return zone.chapters[next];
      }
      return null;
    }
    for (final chapter in zone.chapters) {
      if (chapter.number == 2 && chapter.items.isNotEmpty) return chapter;
    }
    if (zone.chapters.length > 1 && zone.chapters[1].items.isNotEmpty) {
      return zone.chapters[1];
    }
    return null;
  }

  @override
  bool get hasTutorialSkipChapterTarget {
    final path = ref.read(learnPathProviderFor(widget.courseId)).valueOrNull;
    if (path == null) return false;
    return _tutorialSkipChapter(path) != null;
  }

  @override
  Future<void> revealTutorialTarget(PathTutorialStepId step) async {
    final target = switch (step) {
      PathTutorialStepId.path => _anchorContext(_MapAnchorId.path),
      PathTutorialStepId.banana => null,
      PathTutorialStepId.skipChapter => _anchorContext(_MapAnchorId.skip),
      PathTutorialStepId.firstLesson =>
        _anchorContext(_MapAnchorId.firstLesson),
    };
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
      alignment: step == PathTutorialStepId.skipChapter ? 0.56 : 0.22,
    );
    if (step != PathTutorialStepId.skipChapter) return;
    if (!_scrollController.hasClients) return;
    final extra = 88.0;
    final next = (_scrollController.offset + extra).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    if ((next - _scrollController.offset).abs() < 1) return;
    await _scrollController.animateTo(
      next,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void openTutorialFirstLesson() {
    final path = ref.read(learnPathProviderFor(widget.courseId)).valueOrNull;
    if (path == null) return;
    final node = _tutorialFirstLesson(path);
    if (node == null) return;
    _openNode(node, path, ref.read(lessonProgressProvider).valueOrNull);
  }

  void _scrollToKey(BuildContext? target) {
    if (target == null || !target.mounted) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
      alignment: 0.22,
    );
  }

  bool _isFirstPathNode(FoundationPath path, String? nodeId) {
    if (nodeId == null) return false;
    for (final node in path.flatNodes) {
      if (!node.countsTowardProgress) continue;
      return node.id == nodeId;
    }
    return false;
  }

  void _maybeScrollToCurrent(
    FoundationPath path,
    String? currentId,
    FoundationZone zone,
  ) {
    if (_didScrollToCurrent) return;
    if (currentId == null || !zone.containsNode(currentId)) {
      _didScrollToCurrent = true;
      return;
    }
    if (_isFirstPathNode(path, currentId) && zone.number == 1) {
      _didScrollToCurrent = true;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _didScrollToCurrent) return;
      final target = _anchorContext(_MapAnchorId.firstLesson) ??
          _anchorContext(_MapAnchorId.current);
      if (target != null) {
        _didScrollToCurrent = true;
        _scrollToKey(target);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pathAsync = ref.watch(learnPathProviderFor(widget.courseId));
    final forceUnlock = ref.watch(debugUnlockAllLessonsProvider);
    final lessonProgress = ref.watch(lessonProgressProvider).valueOrNull;
    final locale = ref.watch(contentLocaleProvider);
    final en = ContentLocaleResolver.isEnglish(locale);

    return ClipRect(
      child: ColoredBox(
        color: widget._isAdventure
            ? FoundationPathLayout.adventureMapColor
            : FoundationPathLayout.mapGrass,
        child: pathAsync.when(
          skipLoadingOnReload: true,
          skipLoadingOnRefresh: true,
          loading: () => const Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: TextButton(
                onPressed: () => refreshLearnPaths(ref),
                child: Text(
                  en
                      ? 'Could not load the path · Try again'
                      : 'โหลดเส้นทางไม่สำเร็จ · ลองใหม่',
                  textAlign: TextAlign.center,
                  style: (en ? AppTheme.latin : AppTheme.thai)(
                    fontSize: 15,
                    color: FoundationPathLayout.muted,
                  ),
                ),
              ),
            ),
          ),
          data: (path) => _buildMap(
            path: path,
            forceUnlock: forceUnlock,
            lessonProgress: lessonProgress,
            english: en,
          ),
        ),
      ),
    );
  }

  Widget _buildMap({
    required FoundationPath path,
    required bool forceUnlock,
    required LessonProgress? lessonProgress,
    required bool english,
  }) {
    final zones = path.zones;
    _restoreSavedResume(path, zones);
    final currentId = _currentNodeId(path, forceUnlock);
    final tutorialFirstLessonId = _tutorialFirstLesson(path)?.id;
    final tutorialSkipItems = _tutorialSkipChapter(path)?.items;
    final tutorialSkipNodeId =
        tutorialSkipItems == null || tutorialSkipItems.isEmpty
            ? null
            : tutorialSkipItems.first.id;
    _followCurrentProgress(path, currentId, zones);
    final zone = _visibleZone(path, currentId, zones);
    _maybeScrollToCurrent(path, currentId, zone);
    final chapters = zone.chapters;
    final zoneIndex = zones.indexWhere((item) => item.number == zone.number);
    final nextZone = zoneIndex >= 0 && zoneIndex + 1 < zones.length
        ? zones[zoneIndex + 1]
        : null;
    final nextUnlocked = nextZone == null ||
        path.isZoneUnlocked(nextZone, forceUnlock: forceUnlock);
    // Last Foundation section: point at the next course (Adventure A2).
    // Shown from the start; the button opens once the path is finished.
    final showNextCourse = nextZone == null &&
        widget.courseId == 'foundation' &&
        ref.watch(learnMapCourseIdForTabProvider('everyday_english')) != null;
    final pathFinished = forceUnlock || _pathFinished(path);
    _syncZoneWithDropdown(
      path: path,
      zones: zones,
      zoneIndex: zoneIndex,
      visibleZoneNumber: zone.number,
      forceUnlock: forceUnlock,
      english: english,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: ClipRect(
                child: IgnorePointer(
                  child: _VerticalLoopingGrass(
                    asset: widget._isAdventure
                        ? FoundationPathLayout.adventureMapAsset
                        : FoundationPathLayout.mapGrassAsset,
                    scrollController: _scrollController,
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                  ),
                ),
              ),
            ),
            CustomScrollView(
              controller: _scrollController,
              slivers: [
                for (var index = 0; index < chapters.length; index++) ...[
                  if (index > 0)
                    const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  SliverMainAxisGroup(
                    slivers: [
                      PinnedHeaderSliver(
                        child: KeyedSubtree(
                          key: _chapterTitleKey(chapters[index].number),
                          child: _FoundationChapterTitleBar(
                            chapter: chapters[index],
                            palette: FoundationChapterPalette.forNumber(
                              chapters[index].number,
                              adventure: widget._isAdventure,
                            ),
                            english: english,
                            backdrop: widget._isAdventure
                                ? FoundationPathLayout.adventureMapColor
                                : FoundationPathLayout.mapCream,
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: KeyedSubtree(
                          key: ValueKey(
                            'foundation-chapter-map-${chapters[index].number}',
                          ),
                          child: _wrapPathAnchor(
                            enabled: tutorialFirstLessonId != null &&
                                chapters[index]
                                    .items
                                    .any((n) => n.id == tutorialFirstLessonId),
                            child: _FoundationPathChapterMap(
                              owner: this,
                              path: path,
                              adventure: widget._isAdventure,
                              chapter: chapters[index],
                              currentNodeId: currentId,
                              firstLessonId: tutorialFirstLessonId,
                              skipNodeId: tutorialSkipNodeId,
                              showStartLabel:
                                  ref.watch(pathTutorialStepProvider) ==
                                      PathTutorialStepId.firstLesson,
                              forceUnlock: forceUnlock,
                              lessonProgress: lessonProgress,
                              onNodeTap: (
                                node,
                                visual, {
                                required bool isChapterEntry,
                              }) {
                                final unlocked = path.isNodeUnlocked(
                                  node,
                                  forceUnlock: forceUnlock,
                                );
                                final canOpen = FoundationPathLayout.canOpen(
                                  visual,
                                  node,
                                  unlocked: unlocked,
                                );
                                if (canOpen) {
                                  _openNode(node, path, lessonProgress);
                                  return;
                                }
                                if (isChapterEntry &&
                                    ref.read(pathTutorialStepProvider) !=
                                        null) {
                                  return;
                                }
                                if (isChapterEntry) {
                                  final chapter = path.chapterForNode(node.id);
                                  if (chapter != null && chapter.number > 1) {
                                    unawaited(
                                      showSkipChapterQuizSheet(
                                        context: context,
                                        ref: ref,
                                        targetChapter: chapter,
                                      ),
                                    );
                                    return;
                                  }
                                  _jumpToChapterEntry(path, node);
                                  return;
                                }
                                showFoundationPathNodeSheet(
                                  context: context,
                                  node: node,
                                  visual: visual,
                                  unlocked: unlocked,
                                  analytics: ref.read(analyticsServiceProvider),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (showNextCourse)
                  SliverToBoxAdapter(
                    child: _FoundationZoneJumpCard(
                      badge: english ? 'Next course' : 'คอร์สต่อไป',
                      title: 'Adventure A2',
                      blurb: english
                          ? 'Keep going at A2 with a brand-new adventure.'
                          : 'เรียนต่อระดับ A2 กับการผจญภัยบทใหม่',
                      cta: pathFinished
                          ? (english ? 'Start Adventure A2' : 'ไปเรียนต่อเลย')
                          : (english
                              ? 'Finish the Final Interview to unlock'
                              : 'ผ่าน Final Interview เพื่อปลดล็อก'),
                      locked: !pathFinished,
                      english: english,
                      onJump: pathFinished
                          ? () {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(
                                    learnPathZoneRequestProvider(
                                      adventureA2CourseId,
                                    ).notifier,
                                  )
                                  .state = 1;
                              ref
                                  .read(selectedLearnCourseTabProvider.notifier)
                                  .select('everyday_english');
                            }
                          : null,
                    ),
                  ),
                if (nextZone != null)
                  SliverToBoxAdapter(
                    child: _FoundationZoneJumpCard(
                      badge: english ? 'Up next' : 'ส่วนต่อไป',
                      title: nextZone.sectionTitle(english: english),
                      blurb: nextZone.rangeBlurb(english: english),
                      cta: english ? 'Jump here?' : 'ข้ามมาที่นี่?',
                      locked: !nextUnlocked,
                      english: english,
                      onJump: () => _onSelectZone(
                        path: path,
                        zones: zones,
                        index: zoneIndex + 1,
                        forceUnlock: forceUnlock,
                        english: english,
                        fromSkipButton: true,
                      ),
                    ),
                  ),
                const SliverPadding(padding: EdgeInsets.only(bottom: 64)),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Every Path Finale node (or, without a finale, the last chapter) is done.
  bool _pathFinished(FoundationPath path) {
    final done = path.progress.doneNodeIds;
    final finale = path.pathFinale;
    final items = finale != null && finale.items.isNotEmpty
        ? finale.items
        : (path.chapters.isEmpty
            ? const <FoundationPathNode>[]
            : path.chapters.last.items);
    return items.isNotEmpty && items.every((n) => done.contains(n.id));
  }

  FoundationZone _visibleZone(
    FoundationPath path,
    String? currentId,
    List<FoundationZone> zones,
  ) {
    if (zones.isEmpty) {
      return FoundationZone(number: 1, chapters: path.chapters);
    }
    final selected = _zoneIndex;
    if (selected != null) {
      return zones[selected.clamp(0, zones.length - 1)];
    }
    final resume = path.preferredResumeZoneNumber(currentId);
    if (resume != null) {
      for (final zone in zones) {
        if (zone.number == resume) return zone;
      }
    }
    return zones.first;
  }

  /// Keep the section the learner just opened. Do not reuse a skipped
  /// leftover (e.g. Section 1 Final Interview) as the current node.
  void _restoreSavedResume(FoundationPath path, List<FoundationZone> zones) {
    if (_zoneIndex != null || zones.isEmpty) return;
    final pinnedNode = takePinnedLearnPathNode(widget.courseId);
    final pinnedZone = takePinnedLearnPathZone(widget.courseId);
    final fromNode =
        pinnedNode == null ? null : path.zoneForNode(pinnedNode)?.number;
    final saved = pinnedZone ??
        fromNode ??
        ref.read(learnPathVisibleZoneProvider(widget.courseId));
    if (saved == null) return;
    final index = zones.indexWhere((zone) => zone.number == saved);
    if (index >= 0) _zoneIndex = index;
  }

  /// When progress moves to another section, show that section and re-scroll.
  /// A leftover earlier current id must not yank Section 2 back to Section 1.
  void _followCurrentProgress(
    FoundationPath path,
    String? currentId,
    List<FoundationZone> zones,
  ) {
    if (currentId == null || currentId == _followedCurrentId) return;
    final matching = path.zoneForNode(currentId);
    if (matching == null) return;
    final selectedNumber = _zoneIndex != null && _zoneIndex! < zones.length
        ? zones[_zoneIndex!].number
        : null;
    if (selectedNumber != null && matching.number < selectedNumber) {
      _followedCurrentId = currentId;
      return;
    }
    final furthest = path.preferredResumeZoneNumber(currentId);
    if (furthest != null && matching.number < furthest) {
      _followedCurrentId = currentId;
      return;
    }
    final index = zones.indexWhere((zone) => zone.number == matching.number);
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || currentId == _followedCurrentId) return;
      setState(() {
        _followedCurrentId = currentId;
        _zoneIndex = index;
        _didScrollToCurrent = false;
      });
    });
  }

  void _syncZoneWithDropdown({
    required FoundationPath path,
    required List<FoundationZone> zones,
    required int zoneIndex,
    required int visibleZoneNumber,
    required bool forceUnlock,
    required bool english,
  }) {
    final visible = learnPathVisibleZoneProvider(widget.courseId);
    final requested = ref.watch(learnPathZoneRequestProvider(widget.courseId));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(visible) != visibleZoneNumber) {
        ref.read(visible.notifier).state = visibleZoneNumber;
      }
      if (requested == null) return;
      final request = learnPathZoneRequestProvider(widget.courseId);
      if (ref.read(request) != requested) return;
      ref.read(request.notifier).state = null;
      final index = zones.indexWhere((z) => z.number == requested);
      if (index < 0 || index == zoneIndex) return;
      unawaited(
        _onSelectZone(
          path: path,
          zones: zones,
          index: index,
          forceUnlock: forceUnlock,
          english: english,
          fromSkipButton: true,
        ),
      );
    });
  }

  Future<void> _onSelectZone({
    required FoundationPath path,
    required List<FoundationZone> zones,
    required int index,
    required bool forceUnlock,
    required bool english,
    bool fromSkipButton = false,
  }) async {
    if (index < 0 || index >= zones.length) return;
    final zone = zones[index];
    final unlocked = path.isZoneUnlocked(zone, forceUnlock: forceUnlock);
    if (!unlocked && fromSkipButton) {
      final previous = path.zoneByNumber(zone.number - 1);
      if (previous != null) {
        final viewAnyway = await showFoundationZoneUnlockSheet(
          context: context,
          zone: zone,
          previous: previous,
          english: english,
        );
        if (!mounted || !viewAnyway) return;
      }
    }
    setState(() {
      _zoneIndex = index;
      _didScrollToCurrent = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(0);
    });
  }

  String? _currentNodeId(FoundationPath path, bool forceUnlock) {
    final resume = path.nextPlayableCoreNodeId(forceUnlock: forceUnlock);
    if (resume != null) return resume;
    final jumped = _jumpedNodeId;
    if (jumped != null) {
      final node = path.nodeById(jumped);
      if (node != null && !path.progress.doneNodeIds.contains(jumped)) {
        return jumped;
      }
    }
    return null;
  }

  void _jumpToChapterEntry(FoundationPath path, FoundationPathNode node) {
    setState(() => _jumpedNodeId = node.id);
    if (_isFirstPathNode(path, node.id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToKey(_anchorContext(_MapAnchorId.current));
    });
  }

  Widget _wrapPathAnchor({
    required bool enabled,
    required Widget child,
  }) {
    if (!enabled) return child;
    return _MapAnchor(
      id: _MapAnchorId.path,
      owner: this,
      child: child,
    );
  }

  void _openNode(
    FoundationPathNode node,
    FoundationPath path,
    LessonProgress? lessonProgress,
  ) {
    AppHaptics.light();
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.lessonCardClicked,
      {
        AnalyticsParams.lessonId: node.id,
        AnalyticsParams.chapterId: learnCourseAnalyticsId(node.id),
      },
    );
    if (node.type == FoundationNodeType.inOnAt) {
      final topicId = node.topicId ?? node.poolId;
      final topic = topicId == null ? null : InOnAtContent.topicById(topicId);
      if (topic == null) {
        // Do not substitute a broad game topic for an unshipped path pack.
        final en =
            ContentLocaleResolver.isEnglish(ref.read(contentLocaleProvider));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(en
              ? 'This practice is not available yet'
              : 'ชุดฝึกนี้ยังไม่พร้อมใช้งานครับ'),
        ));
        return;
      }
      unawaited(showInOnAtConfirmSheet(context, ref, topic: topic, fromPath: true));
      return;
    }
    final cost = _bananaCostForNode(node, path, lessonProgress);
    if (cost != null &&
        cost > 0 &&
        !canAffordBananas(
            ref, ref.read(homeProfileProvider).bananaBalance, cost)) {
      unawaited(showOutOfBananasSheet(context, cost: cost));
      return;
    }
    context.push(FoundationPath.routeForNode(node));
  }

  /// Mirrors the cost shown on each intro screen. Null when the cost is only
  /// known after opening the node (missions) or the node is free.
  static int? _bananaCostForNode(
    FoundationPathNode node,
    FoundationPath path,
    LessonProgress? lessonProgress,
  ) {
    final resolved = FoundationV5Content.resolve(node);
    final replayFree = path.isMiniGameReplayFree(node.id);
    switch (node.type) {
      case FoundationNodeType.lesson:
      case FoundationNodeType.pronunciation:
        return LearnChapters.bananaCostForLesson(
          resolved?.lessonId ?? node.id,
          progress: lessonProgress,
          path: path,
        );
      case FoundationNodeType.emojiSpeak:
        return replayFree ? 0 : EmojiSpeakEconomy.bananaCost;
      case FoundationNodeType.newWords:
        return replayFree ? 0 : NewWordsPools.bananaCost;
      case FoundationNodeType.describeIt:
        return replayFree ? 0 : DescribeItPools.bananaCost;
      case FoundationNodeType.sayIt:
        return replayFree ? 0 : SayItTopics.bananaCost;
      case FoundationNodeType.listenUp:
      case FoundationNodeType.listenDrill:
      case FoundationNodeType.storyBites:
      case FoundationNodeType.infoTask:
        return replayFree ? 0 : 1;
      case FoundationNodeType.interactiveScenario:
        return ScenarioIntroScreen.bananaCostFor(
          resolved?.scenarioId ?? node.scenarioId ?? node.id,
        );
      default:
        return null;
    }
  }
}

/// Grass texture that tiles vertically and moves with map scroll.
class _VerticalLoopingGrass extends StatelessWidget {
  const _VerticalLoopingGrass({
    required this.asset,
    required this.scrollController,
    required this.width,
    required this.height,
  });

  final String asset;
  final ScrollController scrollController;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tileH = FoundationPathLayout.mapGrassTileHeightFor(width);
    if (width <= 0 || height <= 0 || tileH <= 0) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: scrollController,
      builder: (context, _) {
        final offset =
            scrollController.hasClients ? scrollController.offset : 0.0;
        final y = -(offset % tileH);
        final tileCount = (height / tileH).ceil() + 2;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (var i = 0; i < tileCount; i++)
              Positioned(
                top: y + i * tileH,
                left: 0,
                width: width,
                height: tileH,
                child: Image.asset(
                  asset,
                  fit: BoxFit.fill,
                  alignment: Alignment.topCenter,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                  gaplessPlayback: true,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// "Up next" card under the map: the next section, or the next course.
class _FoundationZoneJumpCard extends StatelessWidget {
  const _FoundationZoneJumpCard({
    required this.badge,
    required this.title,
    required this.blurb,
    required this.cta,
    required this.locked,
    required this.english,
    required this.onJump,
  });

  final String badge;
  final String title;
  final String blurb;
  final String cta;
  final bool locked;
  final bool english;

  /// Null disables the button (next course before the path is finished).
  final VoidCallback? onJump;

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF322814).withValues(alpha: 0.07),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F1EC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: textStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: FoundationPathLayout.muted,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (locked) ...[
                    Icon(
                      Icons.lock_rounded,
                      size: 22,
                      color: FoundationPathLayout.ink,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: textStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: FoundationPathLayout.ink,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                blurb,
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF8A8B91),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onJump,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.headingBrown,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFFD2CEC5), width: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    textStyle: textStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(cta),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoundationPathChapterMap extends StatelessWidget {
  const _FoundationPathChapterMap({
    required this.owner,
    required this.path,
    required this.adventure,
    required this.chapter,
    required this.currentNodeId,
    this.firstLessonId,
    this.skipNodeId,
    this.showStartLabel = false,
    required this.forceUnlock,
    required this.lessonProgress,
    required this.onNodeTap,
  });

  final FoundationPathMapViewState owner;
  final FoundationPath path;
  final bool adventure;
  final FoundationPathChapter chapter;
  final String? currentNodeId;
  final String? firstLessonId;
  final String? skipNodeId;
  final bool showStartLabel;
  final bool forceUnlock;
  final LessonProgress? lessonProgress;
  final void Function(
    FoundationPathNode node,
    FoundationMapNodeVisual visual, {
    required bool isChapterEntry,
  }) onNodeTap;

  Widget _anchoredNode(
    FoundationPathNode item, {
    required bool isCurrent,
    required Widget child,
  }) {
    final id = item.id == firstLessonId
        ? _MapAnchorId.firstLesson
        : item.id == skipNodeId
            ? _MapAnchorId.skip
            : isCurrent
                ? _MapAnchorId.current
                : null;
    if (id == null) return child;
    return _MapAnchor(id: id, owner: owner, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final items = chapter.items;
    final palette = FoundationChapterPalette.forNumber(
      chapter.number,
      adventure: adventure,
    );
    final layout = FoundationPathLayout.layoutFor(chapter.number, items.length);
    final pathHeight = FoundationPathLayout.pathHeightFor(items.length);
    var completedThrough = -1;
    for (var i = 0; i < items.length; i++) {
      final status = path.nodeStatus(
        items[i],
        lessonProgress: lessonProgress,
        forceUnlock: forceUnlock,
      );
      if (status == FoundationNodeStatus.completed ||
          status == FoundationNodeStatus.skipped) {
        completedThrough = i + 1;
      } else {
        break;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return SizedBox(
            height: pathHeight +
                FoundationPathLayout.currentHaloPad +
                FoundationPathLayout.depth +
                16,
            width: width,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < items.length; i++)
                  if (items[i].id == currentNodeId)
                    _positionedHalo(
                      item: items[i],
                      isChapterBoss: i == items.length - 1,
                      point: layout[i],
                      pathWidth: width,
                      color: palette.face,
                    ),
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: FoundationPathTrailPainter(
                        points: layout,
                        completedThroughIndex: completedThrough,
                        doneColor: palette.face,
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < items.length; i++)
                  if (items[i].id != currentNodeId)
                    _positionedNode(
                      item: items[i],
                      indexInChapter: i,
                      isChapterBoss: i == items.length - 1,
                      point: layout[i],
                      pathWidth: width,
                      palette: palette,
                    ),
                for (var i = 0; i < items.length; i++)
                  if (items[i].id == currentNodeId)
                    _positionedNode(
                      item: items[i],
                      indexInChapter: i,
                      isChapterBoss: i == items.length - 1,
                      point: layout[i],
                      pathWidth: width,
                      palette: palette,
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _positionedHalo({
    required FoundationPathNode item,
    required bool isChapterBoss,
    required FoundationPathPoint point,
    required double pathWidth,
    required Color color,
  }) {
    final size = FoundationPathLayout.nodeSizeFor(
      item,
      isChapterBoss: isChapterBoss,
    );
    final offset = FoundationPathLayout.screenOffset(
      point: point,
      pathWidth: pathWidth,
    );
    final pad = FoundationPathLayout.currentHaloPad;
    return Positioned(
      left: offset.dx - size / 2 - pad,
      top: offset.dy - size / 2 - pad + FoundationPathLayout.depth,
      width: size + pad * 2,
      height: size + pad * 2,
      child: IgnorePointer(
        child: FoundationCurrentNodeHalo(
          size: size,
          color: color,
        ),
      ),
    );
  }

  Widget _positionedNode({
    required FoundationPathNode item,
    required int indexInChapter,
    required bool isChapterBoss,
    required FoundationPathPoint point,
    required double pathWidth,
    required FoundationChapterPalette palette,
  }) {
    final status = path.nodeStatus(
      item,
      lessonProgress: lessonProgress,
      forceUnlock: forceUnlock,
    );
    final isCurrent = item.id == currentNodeId;
    final visual = FoundationPathLayout.visualFor(
      status: status,
      isCurrent: isCurrent,
    );
    final isChapterEntry = FoundationPathLayout.isChapterEntry(
      indexInChapter: indexInChapter,
      visual: visual,
    );
    final size = FoundationPathLayout.nodeSizeFor(
      item,
      isChapterBoss: isChapterBoss,
    );
    final offset = FoundationPathLayout.screenOffset(
      point: point,
      pathWidth: pathWidth,
    );
    return Positioned(
      key: ValueKey('foundation-node-${item.id}'),
      left: offset.dx - size / 2,
      top: offset.dy - size / 2,
      width: size,
      height: size + FoundationPathLayout.depth,
      child: _anchoredNode(
        item,
        isCurrent: isCurrent,
        child: FoundationPathNodeButton(
          node: item,
          visual: visual,
          palette: palette,
          isChapterEntry: isChapterEntry,
          isChapterBoss: isChapterBoss,
          showStartLabel: showStartLabel && item.id == firstLessonId,
          onTap: () => onNodeTap(item, visual, isChapterEntry: isChapterEntry),
        ),
      ),
    );
  }
}

class _FoundationChapterTitleBar extends StatelessWidget {
  const _FoundationChapterTitleBar({
    required this.chapter,
    required this.palette,
    required this.english,
    required this.backdrop,
  });

  final FoundationPathChapter chapter;
  final FoundationChapterPalette palette;
  final bool english;
  final Color backdrop;

  @override
  Widget build(BuildContext context) {
    final labelStyle = english ? AppTheme.latin : AppTheme.thai;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            backdrop.withValues(alpha: 0.94),
            backdrop.withValues(alpha: 0.78),
            backdrop.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.7, 1.0],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppPageHeaderMetrics.horizontalPaddingOf(context),
          6,
          AppPageHeaderMetrics.horizontalPaddingOf(context),
          22,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              chapter.isFinale
                  ? (english ? 'PATH FINALE' : 'ปิดท้ายเส้นทาง')
                  : (english
                      ? 'CHAPTER ${chapter.number}'
                      : 'บทที่ ${chapter.number}'),
              style: labelStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: palette.edge,
                letterSpacing: english ? 0.08 * 12 : 0,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              chapter.isFinale && !english
                  ? chapter.titleTh
                  : chapter.titleFor(english: english),
              style: AppTheme.h2(
                english: english,
                color: FoundationPathLayout.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapAnchor extends StatefulWidget {
  const _MapAnchor({
    required this.id,
    required this.owner,
    required this.child,
  });

  final _MapAnchorId id;
  final FoundationPathMapViewState owner;
  final Widget child;

  @override
  State<_MapAnchor> createState() => _MapAnchorState();
}

class _MapAnchorState extends State<_MapAnchor> {
  @override
  void initState() {
    super.initState();
    widget.owner._attachAnchor(widget.id, this);
  }

  @override
  void didUpdateWidget(_MapAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.owner != widget.owner) {
      oldWidget.owner._detachAnchor(oldWidget.id, this);
      widget.owner._attachAnchor(widget.id, this);
    }
  }

  @override
  void dispose() {
    widget.owner._detachAnchor(widget.id, this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
