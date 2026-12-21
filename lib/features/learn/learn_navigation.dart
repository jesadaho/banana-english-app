import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data/foundation_path_providers.dart';
import 'domain/learn_chapters.dart';
import 'domain/basics_course.dart';
import 'domain/everyday_english_course.dart';
import 'domain/foundation_path.dart';
import 'domain/foundation_path_version.dart';
import 'domain/selected_learn_course_tab.dart';

/// Back to Path without remounting the tab shell.
///
/// `context.go('/train')` builds a second [StatefulShellRoute]. On web the
/// previous shell often stays in the navigator, and go_router's branch
/// [GlobalKey]s then collide (`Duplicate GlobalKey` / inactive element).
void returnToTrainTab(BuildContext context) {
  final router = GoRouter.of(context);
  final nav = Navigator.of(context, rootNavigator: true);
  if (nav.canPop()) {
    nav.popUntil((route) => route.isFirst);
    return;
  }
  final path = router.routerDelegate.currentConfiguration.uri.path;
  if (path == '/train' || path == '/learn/basics') return;
  router.replace('/train');
}

/// Home / Learn tab — the Foundation map already lives here.
void goLearnBasics(BuildContext context) {
  returnToTrainTab(context);
}

void goLearnEverydayEnglish(BuildContext context) {
  goLearnChapter(context, LearnChapters.everydayEnglish);
}

/// Foundation ends at Teacher John's Final Interview. The next course is A2.
bool opensAdventureA2AfterScenario(String? scenarioId) =>
    scenarioId == 'final_interview_john';

/// Select the Adventure A2 map and open its first section.
void selectAdventureA2Map(WidgetRef ref) {
  ref.read(learnPathZoneRequestProvider(adventureA2CourseId).notifier).state = 1;
  ref.read(selectedLearnCourseTabProvider.notifier).select('everyday_english');
}

/// Leave the current Learn overlay and land on the Adventure A2 map.
void openAdventureA2Map(WidgetRef ref, BuildContext context) {
  selectAdventureA2Map(ref);
  returnToTrainTab(context);
}

void goLearnPronunciation(BuildContext context) {
  goLearnChapter(context, LearnChapters.pronunciation);
}

void goLearnChapter(BuildContext context, String chapterId) {
  if (chapterId == LearnChapters.basics) {
    returnToTrainTab(context);
    return;
  }
  final router = GoRouter.of(context);
  final route = LearnChapters.chapterRoute(chapterId);
  final shell = chapterId == LearnChapters.pronunciation ? '/games' : '/train';
  router.go(shell);
  SchedulerBinding.instance.addPostFrameCallback((_) {
    router.push(route);
  });
}

void goLearnChapterForLesson(BuildContext context, String lessonId) {
  // Lessons on a path map (Foundation, Adventure A2 …) go back to that map on
  // Home. Without this, an a2_* lesson resolved to the old Everyday English
  // (A2 v1) chapter screen, e.g. after "Leave" in the chat room.
  if (lessonId.startsWith('a2_') ||
      activeLearnPathFor(lessonId)?.nodeByContentId(lessonId) != null) {
    returnToTrainTab(context);
    return;
  }
  goLearnChapter(context, LearnChapters.chapterIdForLesson(lessonId));
}

bool _isShellRoute(String route) {
  final path = Uri.parse(route).path;
  return path == '/train' ||
      path == '/learn/basics' ||
      path == '/games' ||
      path == '/missions' ||
      path == '/journey' ||
      path == '/settings';
}

/// Open a Foundation / Learn continue target so Back returns to the map.
///
/// Result screens use `go()`, which can leave a stack where [GoRouter.canPop]
/// is true but [Navigator.pop] does not leave the next intro. Sit the overlay
/// on Train, same as tapping a node on the map.
void goLearnPathRoute(BuildContext context, String route) {
  pinLearnPathZoneForRoute(route);
  if (_isShellRoute(route)) {
    if (route == '/learn/basics' || route == '/train') {
      returnToTrainTab(context);
      return;
    }
    context.go(route);
    return;
  }
  if (route == '/learn/everyday-english') {
    goLearnEverydayEnglish(context);
    return;
  }
  if (route == '/learn/pronunciation') {
    goLearnPronunciation(context);
    return;
  }
  final router = GoRouter.of(context);
  returnToTrainTab(context);
  SchedulerBinding.instance.addPostFrameCallback((_) {
    router.push(route);
  });
}

/// True when this page is actually stacked above another route.
bool learnOverlayCanPop(BuildContext context) {
  final route = ModalRoute.of(context);
  return route != null && !route.isFirst && Navigator.of(context).canPop();
}

/// Pop a Learn overlay if it sits on a stack; otherwise return to Train.
void leaveLearnOverlay(BuildContext context, {String? contentId}) {
  if (contentId != null) pinLearnPathZoneForContent(contentId);
  returnToTrainTab(context);
}

void pinLearnPathZoneForRoute(String route) {
  final segments = Uri.parse(route).path.split('/').where((s) => s.isNotEmpty);
  for (final id in segments.toList().reversed) {
    final path = activeLearnPathFor(id);
    if (path?.nodeByContentId(id) == null) continue;
    pinLearnPathZoneForContent(id);
    return;
  }
}

FoundationPathNode? _foundationNodeForId(FoundationPath path, String itemId) {
  final direct = path.nodeById(itemId);
  if (direct != null) return direct;
  for (final n in path.flatNodes) {
    if (n.simulationId == itemId ||
        n.lessonId == itemId ||
        n.topicId == itemId ||
        n.poolId == itemId) {
      return n;
    }
  }
  return null;
}

/// Route for the next Learn path row after [itemId] (Emoji Speak, mission, lesson…).
String? learnPathRouteAfter(String itemId) {
  markLearnPathNodeCompleted(itemId);
  final path = activeLearnPathFor(itemId);
  if (path != null) {
    final node = _foundationNodeForId(path, itemId);
    if (node != null) {
      final next = path.nextPathItemAfter(node.id);
      if (next != null) return FoundationPath.routeForNode(next);
    } else {
      final next = path.nextPathItemAfter(itemId);
      if (next != null) return FoundationPath.routeForNode(next);
    }
  }
  final ee = EverydayEnglishCourse.nextPathItemAfter(itemId);
  if (ee != null) return EverydayEnglishCourse.routeForItem(ee);
  final basics = BasicsCourse.nextPathItemAfter(itemId);
  if (basics != null) return BasicsCourse.routeForItem(basics);
  return null;
}

/// Route for a known Learn item id (falls back to lesson chat).
String learnPathRouteForId(String itemId) {
  final path = activeLearnPathFor(itemId);
  if (path != null) {
    final node = _foundationNodeForId(path, itemId);
    if (node != null) return FoundationPath.routeForNode(node);
  }
  final ee = EverydayEnglishCourse.itemById(itemId);
  if (ee != null) return EverydayEnglishCourse.routeForItem(ee);
  final basics = BasicsCourse.itemById(itemId);
  if (basics != null) return BasicsCourse.routeForItem(basics);
  return '/learn/lesson/$itemId';
}

/// In-app / system back from a Learn chapter: pop if possible, otherwise Train.
void leaveLearnChapter(BuildContext context) {
  if (learnOverlayCanPop(context)) {
    context.pop();
    return;
  }
  final path = GoRouterState.of(context).uri.path;
  if (path.startsWith('/learn/pronunciation')) {
    context.go('/games');
    return;
  }
  returnToTrainTab(context);
}
