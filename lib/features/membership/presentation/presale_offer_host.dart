import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../domain/presale_config.dart';
import '../domain/presale_offer_schedule.dart';
import '../../../domain/entities/entities.dart';
import '../../subscription/subscription_access.dart';
import '../membership_providers.dart';
import 'membership_routes.dart';
import '../../../core/services/notification_service.dart';
import '../../onboarding_v2/domain/onboarding_version.dart';
import '../../onboarding_v2/presentation/ov2_flow_screens.dart' show Ov2NotifyScreen;

/// Counts learn-path nodes finished today (diffing completed node ids each
/// time the map reloads) and opens the Special Offer / Early Bird paywall
/// when the learner is back on the path after the Nth node. Running on the
/// path itself keeps it clear of the rating / streak screens that sit between
/// a node and the map.
class PresaleOfferHost extends ConsumerStatefulWidget {
  const PresaleOfferHost({super.key, required this.courseId, required this.child});

  final String courseId;
  final Widget child;

  @override
  ConsumerState<PresaleOfferHost> createState() => _PresaleOfferHostState();
}

class _PresaleOfferHostState extends ConsumerState<PresaleOfferHost> {
  FoundationPath? _lastPath;
  bool _opening = false;

  Future<void> _onPath(FoundationPath path) async {
    final store = PresaleOfferStore(ref.read(sharedPreferencesProvider));
    final today = presaleDayKey(DateTime.now());
    final lessonDone = await _finishedNewLesson(path);
    final nodesToday = await store.recordCompletedNodes(
      pathId: path.pathId,
      completedNodeIds: path.progress.completedNodeIds,
      today: today,
    );
    if (!mounted || _opening) return;
    // Just finished a Lesson node (not a game): the moment to ask for
    // notifications (max twice, the 2nd on a later day). Before the paywall.
    if (lessonDone && await _maybeAskNotifications(today)) return;
    if (!mounted || _opening) return;
    // Unknown reservation state until the profile loads.
    if (ref.read(userProfileProvider).valueOrNull == null) return;
    final config = ref.read(presaleConfigProvider);
    final phase = ref.read(presalePhaseProvider);
    final show = shouldShowPresaleOffer(
      phase: phase,
      config: config,
      reserved: ref.read(earlyBirdReservationProvider).reserved,
      nodesToday: nodesToday,
      today: today,
      firstOfferDay: store.firstOfferDay,
      lastShownDay: store.lastShownDay,
      specialOfferEligible: ref.read(specialOfferEligibleProvider),
      subscribed: ref.read(effectiveSubscriptionProvider).tier !=
          SubscriptionTier.free,
    );
    if (!show) return;
    final router = GoRouter.of(context);
    if (router.routerDelegate.currentConfiguration.uri.path != '/train') return;
    final day = presaleOfferDayIndex(
      today: today,
      firstOfferDay: store.firstOfferDay,
    );
    _opening = true;
    await store.markShown(today);
    if (!mounted) return;
    // Regular sale: the plans page, whose preselected plan is the paywall
    // A/B test (GET /membership/paywall).
    final route = switch (phase) {
      PresalePhase.reserve => MembershipRoutes.offerFor('offer_day_$day'),
      PresalePhase.normal =>
        MembershipRoutes.plansFor(source: 'after_${config.lessonsPerDay}_sessions'),
      _ => MembershipRoutes.buy,
    };
    await router.push(route);
    _opening = false;
  }


  /// True when this path snapshot has more finished Lesson nodes than the last
  /// one we saw. The first snapshot of a path is only a baseline.
  Future<bool> _finishedNewLesson(FoundationPath path) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final key = 'notify_lessons_done_${path.pathId}';
    final done = path.progress.completedNodeIds;
    final count = path.flatNodes
        .where((n) => n.type == FoundationNodeType.lesson && done.contains(n.id))
        .length;
    final before = prefs.getInt(key);
    if (before != count) await prefs.setInt(key, count);
    return before != null && count > before;
  }

  /// Opens the notification ask after a finished lesson. Max 2 asks, at
  /// least 2 days apart; never when already allowed. True = opened.
  Future<bool> _maybeAskNotifications(String today) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final count = prefs.getInt(Ov2NotifyScreen.askCountKey) ?? 0;
    final last = prefs.getString(Ov2NotifyScreen.askDayKey);
    if (count >= 2 || last == today) return false;
    if (count == 1 && last != null) {
      final gap = DateTime.parse(today).difference(DateTime.parse(last)).inDays;
      if (gap < 2) return false;
    }
    try {
      final r = await ref.read(notificationServiceProvider).checkPermission();
      if (r.isGranted) {
        await prefs.setInt(Ov2NotifyScreen.askCountKey, 99);
        return false;
      }
    } catch (_) {
      return false;
    }
    if (!mounted) return false;
    final router = GoRouter.of(context);
    if (router.routerDelegate.currentConfiguration.uri.path != '/train') {
      return false;
    }
    _opening = true;
    // The screen records the ask (count + day) itself.
    await router.push(
      '${OnboardingV2Routes.notify}?from=${count == 0 ? 'lesson' : 'lesson_again'}',
    );
    _opening = false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final path = ref.watch(learnPathProviderFor(widget.courseId)).valueOrNull;
    if (path != null && !identical(path, _lastPath)) {
      _lastPath = path;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onPath(path);
      });
    }
    return widget.child;
  }
}
