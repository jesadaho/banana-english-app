import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../membership/presentation/membership_routes.dart';
import '../subscription_access.dart';

/// Keeps premium game routes protected even when opened from a link or Path.
class ProGameGate extends ConsumerWidget {
  const ProGameGate({super.key, required this.child, this.allowFree});

  final Widget child;

  /// Lets a free learner through (e.g. an in·on·at round started from the
  /// learning path, which stays open to everyone).
  final bool Function(WidgetRef ref)? allowFree;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (allowFree?.call(ref) ?? false) return child;
    final profile = ref.watch(userProfileProvider);
    final override = ref.watch(subscriptionDebugOverrideProvider);

    // Only block on the *first* load. A refresh keeps hasValue=true with
    // isLoading=true — blanking here made Time Hop (and other Pro games)
    // flash white after Play while bananas re-synced.
    if (override == null && !profile.hasValue) {
      if (profile.isLoading) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      if (profile.hasError) {
        return Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => ref.invalidate(userProfileProvider),
              child: const Text('Retry'),
            ),
          ),
        );
      }
    }

    if (ref.watch(effectiveSubscriptionProvider).tier ==
        SubscriptionTier.free) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go(MembershipRoutes.plansFor(proMax: false));
        }
      });
      // Never leave a blank white frame while redirecting to the paywall.
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return child;
  }
}
