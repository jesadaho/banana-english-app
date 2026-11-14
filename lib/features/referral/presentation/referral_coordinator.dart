import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../english_level_survey/domain/english_level_landing.dart';
import '../data/referral_repository.dart';
import '../../events/presentation/event_reward_sheet.dart';
import '../domain/referral_attribution.dart';
import 'referral_reward_sheet.dart';

/// Starts referral attribution, routes invite links for onboarded users, and
/// surfaces unseen referrer rewards on launch / resume.
class ReferralCoordinator extends ConsumerStatefulWidget {
  const ReferralCoordinator({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReferralCoordinator> createState() =>
      _ReferralCoordinatorState();
}

class _ReferralCoordinatorState extends ConsumerState<ReferralCoordinator>
    with WidgetsBindingObserver {
  static const _resumeCheckInterval = Duration(minutes: 5);

  DateTime? _lastRewardCheck;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual<PendingReferral?>(pendingReferralProvider, (prev, next) {
      if (next != null && next.source == 'link') {
        unawaited(_handleLinkForOnboardedUser(next));
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(referralAttributionProvider).start());
      unawaited(_checkRewards(force: true));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_checkRewards());
  }

  bool get _onboarded =>
      isOnboardingCompleted(ref.read(sharedPreferencesProvider));

  Future<void> _checkRewards({bool force = false}) async {
    if (!_onboarded) return;
    final now = DateTime.now();
    final last = _lastRewardCheck;
    if (!force && last != null && now.difference(last) < _resumeCheckInterval) {
      return;
    }
    _lastRewardCheck = now;
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    await presentUnseenReferralRewards(ref);
    if (!mounted) return;
    await presentUnseenEventRewards(ref);
  }

  /// Not-yet-onboarded users keep the pending code for the onboarding step.
  Future<void> _handleLinkForOnboardedUser(PendingReferral pending) async {
    if (!_onboarded) return;

    ReferralOverview overview;
    try {
      overview = await ref.read(referralRepositoryProvider).fetchOverview();
    } catch (e) {
      debugPrint('Referral overview fetch failed: $e');
      return;
    }

    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    final location =
        GoRouter.of(context).routerDelegate.currentConfiguration.uri.path;

    if (overview.canClaim && pending.code != overview.code) {
      if (location == '/referral-code') return;
      final next = Uri.encodeComponent(
        postOnboardingHomeRoute(ref.read(sharedPreferencesProvider)),
      );
      final code = Uri.encodeComponent(pending.code);
      unawaited(
        context.push('/referral-code?code=$code&source=link&next=$next'),
      );
      return;
    }

    await ref.read(referralAttributionProvider).clearPending();
    ref.read(pendingReferralProvider.notifier).state = null;
    if (!context.mounted || location == '/invite') return;
    unawaited(context.push('/invite'));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
