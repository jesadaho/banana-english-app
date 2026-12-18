import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../domain/entities/entities.dart';

enum PathTutorialStepId { path, banana, skipChapter, firstLesson }

enum PathTutorialGateDecision { show, hide, markDoneAndHide, wait }

abstract final class PathTutorialAssets {
  static const teacherAvatar =
      'assets/images/onboarding_v2/teacher_b_avatar.webp';
}

final pathTutorialStepProvider =
    StateProvider<PathTutorialStepId?>((ref) => null);

/// Bumped from Debug to re-open the Path tutorial overlay.
final pathTutorialReplayTickProvider = StateProvider<int>((ref) => 0);

/// Painted in [MainShellScreen] so it cannot outlive the tab shell.
final pathTutorialShouldShowProvider = StateProvider<bool>((ref) => false);

/// Live Path map, registered by [FoundationPathMapView] without a GlobalKey.
abstract class PathTutorialMapApi {
  bool get hasPathSpotlight;
  bool get hasTutorialSkipChapterTarget;
  Future<void> revealTutorialTarget(PathTutorialStepId step);
  void openTutorialFirstLesson();
  Rect? spotlightGlobalRect(PathTutorialStepId id);
}

final pathTutorialMapApiProvider = StateProvider<PathTutorialMapApi?>(
  (ref) => null,
);

/// Banana chip on Train — no GlobalKey; remounting the shell cannot collide.
abstract class PathTutorialBananaApi {
  Rect? get globalRect;
}

final pathTutorialBananaApiProvider = StateProvider<PathTutorialBananaApi?>(
  (ref) => null,
);

class PathTutorialBananaAnchor extends ConsumerStatefulWidget {
  const PathTutorialBananaAnchor({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PathTutorialBananaAnchor> createState() =>
      _PathTutorialBananaAnchorState();
}

class _PathTutorialBananaAnchorState
    extends ConsumerState<PathTutorialBananaAnchor>
    implements PathTutorialBananaApi {
  late final StateController<PathTutorialBananaApi?> _api;

  @override
  void initState() {
    super.initState();
    _api = ref.read(pathTutorialBananaApiProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _api.state = this;
    });
  }

  @override
  void dispose() {
    // `ref` throws inside dispose; clear after the tree is finalized.
    final api = _api;
    Future.microtask(() {
      if (api.state == this) api.state = null;
    });
    super.dispose();
  }

  @override
  Rect? get globalRect => pathTutorialRectForContext(mounted ? context : null);

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<void> persistPathTutorialFinished(SharedPreferences prefs) async {
  await prefs.setBool(AppConstants.pathTutorialDoneKey, true);
  await prefs.setBool(AppConstants.pathTutorialDebugReplayKey, false);
}

class PathTutorialStep {
  const PathTutorialStep({
    required this.id,
    required this.title,
    this.body,
    required this.hint,
    required this.cardBelow,
    required this.showNext,
  });

  final PathTutorialStepId id;
  final String title;
  final String? body;
  final String hint;
  final bool cardBelow;
  final bool showNext;
}

/// Root overlay must only sit on the visible Train tab.
/// IndexedStack keeps Train mounted on other tabs, so a root overlay
/// would blank Games / Conversation / Growth / Settings.
bool pathTutorialOverlayAllowed({
  required bool tabVisible,
  required String locationPath,
}) {
  return tabVisible && locationPath == '/train';
}

PathTutorialGateDecision decidePathTutorialGate({
  required bool onboardingCompleted,
  required bool tutorialDone,
  required bool referralPresenting,
  required bool pathProgressKnown,
  required bool hasCompletedPathNode,
  bool debugReplay = false,
}) {
  if (debugReplay) {
    if (!pathProgressKnown || referralPresenting) {
      return PathTutorialGateDecision.wait;
    }
    return PathTutorialGateDecision.show;
  }
  if (!onboardingCompleted || tutorialDone) {
    return PathTutorialGateDecision.hide;
  }
  if (!pathProgressKnown) return PathTutorialGateDecision.wait;
  if (hasCompletedPathNode) return PathTutorialGateDecision.markDoneAndHide;
  if (referralPresenting) return PathTutorialGateDecision.wait;
  return PathTutorialGateDecision.show;
}

String pathTutorialPlanName(SubscriptionTier tier) {
  return switch (tier) {
    SubscriptionTier.free => 'free',
    SubscriptionTier.pro => 'pro',
    SubscriptionTier.proMax => 'pro_max',
  };
}

List<PathTutorialStepId> pathTutorialStepIds({
  required bool includeBanana,
  required bool includeSkipChapter,
}) {
  return [
    PathTutorialStepId.path,
    if (includeBanana) PathTutorialStepId.banana,
    if (includeSkipChapter) PathTutorialStepId.skipChapter,
    PathTutorialStepId.firstLesson,
  ];
}

List<PathTutorialStep> pathTutorialSteps({
  required bool english,
  required bool includeBanana,
  required bool includeSkipChapter,
  required BananaTicketRules bananaRules,
}) {
  final ids = pathTutorialStepIds(
    includeBanana: includeBanana,
    includeSkipChapter: includeSkipChapter,
  );
  return [for (final id in ids) _step(id, english, bananaRules)];
}

PathTutorialStep _step(
  PathTutorialStepId id,
  bool english,
  BananaTicketRules bananaRules,
) {
  switch (id) {
    case PathTutorialStepId.path:
      return PathTutorialStep(
        id: id,
        title: english ? 'This is your path' : 'นี่คือเส้นทางของคุณ',
        body: english
            ? 'Learn one stage at a time — just a few minutes each.'
            : 'เรียนทีละด่าน ด่านละไม่กี่นาที',
        hint: PathTutorialStepId.path.name,
        cardBelow: true,
        showNext: true,
      );
    case PathTutorialStepId.banana:
      return PathTutorialStep(
        id: id,
        title: english
            ? 'Each stage costs ${bananaRules.missionCost} banana'
            : 'เล่น 1 ด่าน ใช้ ${bananaRules.missionCost} กล้วย 🍌',
        body: english
            ? 'Bananas refill every ${bananaRules.refillHours}h, up to ${bananaRules.maxBalance}. Replaying a finished stage costs a banana too.'
            : 'กล้วยเติมเองทุก ${bananaRules.refillHours} ชม. เก็บได้สูงสุด ${bananaRules.maxBalance} ลูก · เล่นด่านที่ผ่านแล้วซ้ำก็ใช้กล้วย',
        hint: PathTutorialStepId.banana.name,
        cardBelow: true,
        showNext: true,
      );
    case PathTutorialStepId.skipChapter:
      return PathTutorialStep(
        id: id,
        title:
            english ? 'Too easy? You can skip ahead' : 'บทไหนง่ายไป? กดข้ามได้',
        body: english
            ? 'Tap the first stage of the next chapter and pass the quiz.'
            : 'แตะด่านแรกของบทถัดไป แล้วทำ quiz ให้ผ่าน',
        hint: PathTutorialStepId.skipChapter.name,
        cardBelow: false,
        showNext: true,
      );
    case PathTutorialStepId.firstLesson:
      return PathTutorialStep(
        id: id,
        title: english ? "Let's start the first stage!" : 'เริ่มด่านแรกกันเลย!',
        body: null,
        hint: english ? '👆 Tap the pulsing stage' : '👆 แตะด่านที่กระพริบ',
        cardBelow: true,
        showNext: false,
      );
  }
}

String pathTutorialAnalyticsStep(PathTutorialStepId id) {
  return switch (id) {
    PathTutorialStepId.path => 'path',
    PathTutorialStepId.banana => 'banana',
    PathTutorialStepId.skipChapter => 'skip_chapter',
    PathTutorialStepId.firstLesson => 'first_lesson',
  };
}

Rect? pathTutorialRectForContext(BuildContext? context) {
  if (context == null || !context.mounted) return null;
  try {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  } catch (_) {
    return null;
  }
}
