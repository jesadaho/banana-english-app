import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../learn/data/foundation_path_providers.dart';
import '../../learn/domain/foundation_path.dart';
import '../domain/presale_config.dart';
import '../domain/presale_offer_schedule.dart';
import '../membership_providers.dart';
import 'membership_routes.dart';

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
    final nodesToday = await store.recordCompletedNodes(
      pathId: path.pathId,
      completedNodeIds: path.progress.completedNodeIds,
      today: today,
    );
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
    final route = phase == PresalePhase.reserve
        ? MembershipRoutes.offerFor('offer_day_$day')
        : MembershipRoutes.buy;
    await router.push(route);
    _opening = false;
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
