import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';
import '../../domain/entities/entities.dart';

/// Local preview of Pro / Pro Max. Null follows the server profile.
final subscriptionDebugOverrideProvider =
    StateProvider<SubscriptionTier?>((ref) => null);

final effectiveSubscriptionProvider = Provider<SubscriptionStatus>((ref) {
  final override = ref.watch(subscriptionDebugOverrideProvider);
  final server = ref.watch(userProfileProvider).valueOrNull?.subscription ??
      SubscriptionStatus.free;
  if (override == null) return server;
  return SubscriptionStatus(
    tier: override,
    expiresAt:
        server.expiresAt ?? DateTime.now().add(const Duration(days: 365)),
  );
});

/// Pro Max never spends bananas. Call from `build` so the screen rebuilds
/// when the tier changes.
bool watchCanAffordBananas(WidgetRef ref, int balance, int cost) {
  return _afford(ref.watch(effectiveSubscriptionProvider).tier, balance, cost);
}

/// Same check for tap handlers, which cannot `watch`.
bool canAffordBananas(WidgetRef ref, int balance, int cost) {
  return _afford(ref.read(effectiveSubscriptionProvider).tier, balance, cost);
}

bool _afford(SubscriptionTier tier, int balance, int cost) {
  if (cost <= 0) return true;
  if (tier == SubscriptionTier.proMax) return true;
  return balance >= cost;
}
