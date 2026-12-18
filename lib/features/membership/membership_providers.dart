import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/meta_ads.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/purchase_service.dart';
import '../../domain/entities/entities.dart';
import '../subscription/subscription_access.dart';
import 'domain/presale_config.dart';
import 'domain/presale_offer_schedule.dart';
import 'domain/pro_launch_offer_config.dart';
import 'domain/yearly_offer_deadline.dart';

final presaleConfigProvider = Provider<PresaleConfig>((ref) {
  return ref.watch(featureFlagsProvider).valueOrNull?.presale ??
      PresaleConfig.disabled;
});

final proLaunchOfferConfigProvider = Provider<ProLaunchOfferConfig>((ref) {
  return ref.watch(featureFlagsProvider).valueOrNull?.proLaunchOffer ??
      ProLaunchOfferConfig.defaults;
});

/// Instant the yearly-price countdown disappears. Null hides it.
/// While Remote Config is still loading, the default deadline stays visible.
final yearlyOfferEndsAtProvider = Provider<DateTime?>((ref) {
  final flags = ref.watch(featureFlagsProvider);
  if (!flags.hasValue) return yearlyOfferEndsAtDefault;
  return parseYearlyOfferEndsAt(flags.requireValue.yearlyOfferEndsAt);
});

final subscriptionSaleEnabledProvider = Provider<bool>((ref) {
  return ref.watch(featureFlagsProvider).valueOrNull?.subscriptionSaleEnabled ??
      false;
});

/// Re-evaluates the phase as `saleOpensAt` / `saleClosesAt` pass.
final presaleClockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});

/// Debug panel override; null follows Remote Config.
final presalePhaseDebugOverrideProvider =
    StateProvider<PresalePhase?>((ref) => null);

/// Phase for this user. Pro Max members never see presale or sales UI.
final presalePhaseProvider = Provider<PresalePhase>((ref) {
  if (ref.watch(effectiveSubscriptionProvider).tier ==
      SubscriptionTier.proMax) {
    return PresalePhase.off;
  }
  final override = ref.watch(presalePhaseDebugOverrideProvider);
  if (override != null) return override;
  final now = ref.watch(presaleClockProvider).valueOrNull ?? DateTime.now();
  return presalePhase(
    now: now,
    config: ref.watch(presaleConfigProvider),
    subscriptionSaleEnabled: ref.watch(subscriptionSaleEnabledProvider),
  );
});

/// Set right after a successful reserve so UI updates before the profile reloads.
final _localReservedAtProvider = StateProvider<DateTime?>((ref) => null);

final earlyBirdReservationProvider = Provider<EarlyBirdReservation>((ref) {
  final server = ref.watch(userProfileProvider).valueOrNull?.earlyBird ??
      EarlyBirdReservation.none;
  if (server.reserved) return server;
  final local = ref.watch(_localReservedAtProvider);
  return local == null
      ? server
      : EarlyBirdReservation(reserved: true, reservedAt: local);
});

/// Special Offer cohort: never saw Early Bird locally, and never reserved.
final specialOfferEligibleProvider = Provider<bool>((ref) {
  if (ref.watch(earlyBirdReservationProvider).reserved) return false;
  final store = PresaleOfferStore(ref.watch(sharedPreferencesProvider));
  return store.isSpecialOfferEligible;
});
/// Store products of a RevenueCat offering (`membership` / `early_bird`).
final membershipStoreProductsProvider = FutureProvider.autoDispose
    .family<Map<String, MembershipStoreProduct>, String>((ref, offering) {
  return ref.read(purchaseServiceProvider).fetchSubscriptionProducts(offering);
});

final membershipActionsProvider =
    Provider<MembershipActions>((ref) => MembershipActions(ref));

class MembershipActions {
  MembershipActions(this._ref);

  final Ref _ref;

  Future<void> reserve({required String source}) async {
    final result = await _ref
        .read(purchaseRepositoryProvider)
        .reserveEarlyBird(source: source);
    _ref.read(_localReservedAtProvider.notifier).state =
        result.reservedAt ?? DateTime.now();
    unawaited(_ref.read(analyticsServiceProvider).log(
      'presale_reserved',
      {'source': source},
    ));
    _ref.invalidate(userProfileProvider);
  }

  /// Store purchase → server sync → profile refresh. Throws
  /// [PurchaseCancelledException] when the user backs out.
  Future<SubscriptionStatus> purchase(
    MembershipStoreProduct product, {
    required String screen,
    String? paywallArm,
  }) async {
    final analytics = _ref.read(analyticsServiceProvider);
    final params = {
      'product_id': product.productId,
      'screen': screen,
      if (paywallArm != null) 'paywall_arm': paywallArm,
    };
    unawaited(analytics.log('membership_purchase_started', params));
    try {
      await _ref.read(purchaseServiceProvider).purchaseSubscription(product);
    } on PurchaseCancelledException {
      rethrow;
    } catch (e) {
      unawaited(analytics.log('membership_purchase_failed', {
        ...params,
        'error': '$e'.substring(0, '$e'.length.clamp(0, 90)),
      }));
      rethrow;
    }
    final status = await _syncWithRetry();
    unawaited(analytics.log('membership_purchase_completed', {
      ...params,
      'tier': status.tier.name,
      'platform': kIsWeb ? 'web' : Platform.operatingSystem,
    }));
    final storeProduct = product.package.storeProduct;
    final paid = storeProduct.introductoryPrice?.price ?? storeProduct.price;
    final currency = storeProduct.currencyCode.trim();
    unawaited(MetaAds.logSubscribe(
      price: paid,
      currency: currency.isEmpty ? 'THB' : currency,
      orderId: product.productId,
    ));
    return status;
  }

  Future<SubscriptionStatus> restore() async {
    await _ref.read(purchaseServiceProvider).restoreSubscriptions();
    return _syncWithRetry();
  }

  /// RevenueCat can lag a few seconds behind the store receipt.
  Future<SubscriptionStatus> _syncWithRetry() async {
    final repo = _ref.read(purchaseRepositoryProvider);
    var status = SubscriptionStatus.free;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        status = await repo.syncSubscriptions();
        if (status.tier != SubscriptionTier.free) break;
      } catch (e) {
        debugPrint('subscriptions/sync attempt $attempt failed: $e');
      }
      await Future<void>.delayed(Duration(seconds: 2 * (attempt + 1)));
    }
    _ref.invalidate(userProfileProvider);
    return status;
  }
}

/// Count a Games-tab round toward today's presale offer (3 nodes/games).
Future<void> recordPresaleGamePlay(WidgetRef ref) async {
  final store = PresaleOfferStore(ref.read(sharedPreferencesProvider));
  await store.recordGamePlay(today: presaleDayKey(DateTime.now()));
}
