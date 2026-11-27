import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../config/revenue_cat_config.dart';
import '../../features/shop/domain/banana_shop_catalog.dart';

/// Result of loading Banana Shop packs (includes on-screen debug lines).
class BananaShopFetchResult {
  const BananaShopFetchResult({
    required this.packs,
    required this.debugLines,
  });

  final List<BananaShopPack> packs;
  final List<String> debugLines;
}

/// RevenueCat wrapper for Banana Shop consumable packs.
class PurchaseService {
  PurchaseService();

  static const _tag = '[BananaShop]';

  bool _configured = false;
  final List<String> _debugLines = [];

  bool get isAvailable => RevenueCatConfig.isConfigured && !kIsWeb;

  List<String> get lastDebugLines => List.unmodifiable(_debugLines);

  void _log(String message) {
    final line = message;
    _debugLines.add(line);
    // Cap so the on-screen panel stays readable.
    while (_debugLines.length > 40) {
      _debugLines.removeAt(0);
    }
    debugPrint('$_tag $line');
  }

  void clearDebugLines() => _debugLines.clear();

  Future<void> configure() async {
    if (!isAvailable) {
      _log(
        'configure skipped: isConfigured=${RevenueCatConfig.isConfigured} '
        'kIsWeb=$kIsWeb platform=$defaultTargetPlatform',
      );
      return;
    }
    if (_configured) {
      _log('configure skipped: already configured');
      return;
    }
    final apiKey = RevenueCatConfig.platformApiKey;
    if (apiKey == null || apiKey.isEmpty) {
      _log('configure skipped: empty API key');
      return;
    }

    final keyPreview = apiKey.length <= 12
        ? apiKey
        : '${apiKey.substring(0, 8)}…${apiKey.substring(apiKey.length - 4)}';
    _log('configure start key=$keyPreview');

    try {
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.warn);
      final config = PurchasesConfiguration(apiKey);
      await Purchases.configure(config);
      _configured = true;
      _log('configure OK');
    } catch (e, st) {
      _log('configure FAILED: $e');
      debugPrint('$_tag configure FAILED stack:\n$st');
      rethrow;
    }
  }

  Future<void> syncAppUserId(String? appUserId) async {
    if (!isAvailable) return;
    await configure();
    if (appUserId == null || appUserId.isEmpty) {
      _log('syncAppUserId: logging out (no appUserId)');
      try {
        await Purchases.logOut();
      } catch (e) {
        _log('logOut failed: $e');
      }
      return;
    }
    try {
      _log(
        'logIn id=${appUserId.substring(0, appUserId.length.clamp(0, 14))}…',
      );
      await Purchases.logIn(appUserId);
      _log('logIn OK');
    } catch (e, st) {
      _log('logIn failed: $e');
      debugPrint('$_tag logIn stack:\n$st');
    }
  }

  Future<BananaShopFetchResult> fetchPacks({
    List<BananaShopCatalogEntry>? catalog,
  }) async {
    final entries = catalog ?? BananaShopCatalog.fallback;
    clearDebugLines();
    _log(
      'fetchPacks start isAvailable=$isAvailable '
      'want=${BananaShopCatalog.productIdsOf(entries).join(",")}',
    );

    if (!isAvailable) {
      _log('→ fallback (SDK unavailable), Buy DISABLED');
      return BananaShopFetchResult(
        packs: _fallbackPacks(entries, purchasable: false),
        debugLines: lastDebugLines,
      );
    }

    try {
      await configure();
    } catch (e) {
      _log('→ fallback after configure fail: $e');
      return BananaShopFetchResult(
        packs: _fallbackPacks(entries, purchasable: false),
        debugLines: lastDebugLines,
      );
    }

    try {
      final offerings = await Purchases.getOfferings();
      final allIds = offerings.all.keys.toList();
      final current = offerings.current;
      _log(
        'offerings: current=${current?.identifier ?? "(null)"} '
        'all=$allIds '
        'packages=${current?.availablePackages.length ?? 0}',
      );

      if (current == null || current.availablePackages.isEmpty) {
        _log(
          '→ fallback: no current offering / empty packages. '
          'Set Offering "default" as Current in RevenueCat.',
        );
        return BananaShopFetchResult(
          packs: _fallbackPacks(entries, purchasable: false),
          debugLines: lastDebugLines,
        );
      }

      final byProductId = <String, Package>{};
      for (final package in current.availablePackages) {
        final id = package.storeProduct.identifier;
        byProductId[id] = package;
        _log(
          'RC pkg id=$id pkg=${package.identifier} '
          'price=${package.storeProduct.priceString}',
        );
      }

      final packs = <BananaShopPack>[];
      for (final entry in entries) {
        final package = byProductId[entry.productId];
        if (entry.bananas <= 0) continue;
        final purchasable = package != null;
        if (!purchasable) {
          _log(
            'MISSING "${entry.productId}" (have: ${byProductId.keys.join(", ")}). '
            'Buy DISABLED.',
          );
        }
        packs.add(
          BananaShopPack(
            productId: entry.productId,
            bananas: entry.bananas,
            priceLabel:
                package?.storeProduct.priceString ?? entry.fallbackPrice,
            isBestValue: entry.isBestValue,
            purchasable: purchasable,
          ),
        );
      }

      if (packs.isEmpty) {
        _log('→ fallback: mapped packs empty');
        return BananaShopFetchResult(
          packs: _fallbackPacks(entries, purchasable: false),
          debugLines: lastDebugLines,
        );
      }

      final buyable = packs.where((p) => p.purchasable).length;
      _log(
        'done: ${packs.length} packs, $buyable purchasable '
        '(${packs.map((p) => '${p.productId}:${p.purchasable ? "ON" : "OFF"}').join(", ")})',
      );
      return BananaShopFetchResult(
        packs: packs,
        debugLines: lastDebugLines,
      );
    } catch (e, st) {
      _log('getOfferings FAILED: $e');
      debugPrint('$_tag getOfferings stack:\n$st');
      return BananaShopFetchResult(
        packs: _fallbackPacks(entries, purchasable: false),
        debugLines: lastDebugLines,
      );
    }
  }

  /// Returns store transaction id + product id after a successful purchase.
  Future<({String productId, String storeTransactionId})> purchasePack(
    String productId,
  ) async {
    _log('purchasePack start productId=$productId');
    if (!isAvailable) {
      _log('purchasePack blocked: not configured');
      throw StateError('Purchases are not configured');
    }
    await configure();

    final offerings = await Purchases.getOfferings();
    final packages = offerings.current?.availablePackages ?? [];
    Package? target;
    for (final package in packages) {
      if (package.storeProduct.identifier == productId) {
        target = package;
        break;
      }
    }
    if (target == null) {
      final have = packages.map((p) => p.storeProduct.identifier).join(', ');
      _log('product not in offering. want=$productId have=[$have]');
      throw StateError('Product not found in RevenueCat offering');
    }

    try {
      _log('purchase calling…');
      final purchaseResult = await Purchases.purchase(
        PurchaseParams.package(target),
      );
      final tx = purchaseResult.storeTransaction;
      final transactionId = tx.transactionIdentifier.isNotEmpty
          ? tx.transactionIdentifier
          : _latestTransactionId(purchaseResult.customerInfo, productId);
      if (transactionId == null || transactionId.isEmpty) {
        _log(
          'missing transactionId. '
          'storeTx=${tx.transactionIdentifier} '
          'nonSubs=${purchaseResult.customerInfo.nonSubscriptionTransactions.length}',
        );
        throw StateError('Missing store transaction id');
      }
      _log('purchasePack OK tx=$transactionId');
      return (productId: productId, storeTransactionId: transactionId);
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      _log('PlatformException code=$code message=${e.message}');
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        throw PurchaseCancelledException();
      }
      rethrow;
    } catch (e, st) {
      _log('purchasePack FAILED: $e');
      debugPrint('$_tag purchasePack stack:\n$st');
      rethrow;
    }
  }

  /// Store prices for a membership offering (`membership` / `early_bird`),
  /// keyed by bare product id (Play's `productId:basePlan` is trimmed).
  /// Empty when the SDK or offering is unavailable.
  Future<Map<String, MembershipStoreProduct>> fetchSubscriptionProducts(
    String offeringId,
  ) async {
    if (!isAvailable) return const {};
    try {
      await configure();
      final offerings = await Purchases.getOfferings();
      final offering = offerings.getOffering(offeringId);
      final packages = offering?.availablePackages ?? const <Package>[];
      final introEligible = await _introEligibility(packages);
      final out = <String, MembershipStoreProduct>{};
      for (final package in packages) {
        final product = package.storeProduct;
        final id = membershipProductId(product.identifier);
        out[id] = MembershipStoreProduct(
          productId: id,
          priceString: product.priceString,
          package: package,
          introPriceString: _introPriceFor(product, introEligible),
        );
        final opts = product.subscriptionOptions ?? const [];
        final optSummary = opts
            .map((o) {
              final tag = o.isBasePlan ? 'base' : 'offer';
              final intro = o.introPhase?.price.formatted ?? '-';
              final first = o.pricingPhases.isEmpty
                  ? '-'
                  : o.pricingPhases.first.price.formatted;
              return '${o.id}:$tag intro=$intro first=$first';
            })
            .join(' | ');
        _log(
          'price $id: ${product.priceString} '
          'intro=${out[id]!.introPriceString ?? '-'} '
          'ios=${product.introductoryPrice?.priceString ?? '-'} '
          'opt=${product.defaultOption?.id ?? '-'} '
          'introPhase=${product.defaultOption?.introPhase?.price.formatted ?? '-'} '
          'opts=${opts.length} [$optSummary]',
        );
      }
      _log('subscription offering=$offeringId products=${out.keys.join(",")}');
      return out;
    } catch (e) {
      _log('fetchSubscriptionProducts($offeringId) FAILED: $e');
      return const {};
    }
  }

  /// iOS: which products' introductory offers this user can still use (one
  /// intro per subscription group). Android needs no check: Play only returns
  /// offers the user is eligible for.
  Future<Set<String>> _introEligibility(List<Package> packages) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return const {};
    final ids = [
      for (final p in packages)
        if (p.storeProduct.introductoryPrice != null) p.storeProduct.identifier,
    ];
    if (ids.isEmpty) return const {};
    try {
      final result = await Purchases.checkTrialOrIntroductoryPriceEligibility(ids);
      return {
        for (final e in result.entries)
          // Unknown (e.g. no receipt yet) = never subscribed in practice.
          if (e.value.status ==
                  IntroEligibilityStatus.introEligibilityStatusEligible ||
              e.value.status ==
                  IntroEligibilityStatus.introEligibilityStatusUnknown)
            e.key,
      };
    } catch (e) {
      _log('intro eligibility FAILED: $e');
      return const {};
    }
  }

  String? _introPriceFor(StoreProduct product, Set<String> iosEligible) {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final intro = product.introductoryPrice;
      if (intro == null || !iosEligible.contains(product.identifier)) return null;
      return intro.price > 0 ? intro.priceString : null;
    }
    // Android: Play only returns offers this Google account may use. Prefer
    // defaultOption (RC: cheapest intro / longest trial), then any option
    // with an intro phase — some base-plan setups leave defaultOption as the
    // bare plan while the promo still sits in subscriptionOptions.
    PricingPhase? phase = product.defaultOption?.introPhase;
    if (phase == null || (phase.price.amountMicros) <= 0) {
      PricingPhase? best;
      for (final option in product.subscriptionOptions ?? const []) {
        final intro = option.introPhase;
        if (intro == null || intro.price.amountMicros <= 0) continue;
        if (best == null ||
            intro.price.amountMicros < best.price.amountMicros) {
          best = intro;
        }
      }
      phase = best;
    }
    final formatted = phase?.price.formatted;
    if (formatted == null || (phase?.price.amountMicros ?? 0) <= 0) return null;
    return formatted;
  }

  /// Buys a store subscription. The server grants the plan via
  /// `/subscriptions/sync` and the RevenueCat webhook.
  Future<void> purchaseSubscription(MembershipStoreProduct product) async {
    _log('purchaseSubscription start ${product.productId}');
    if (!isAvailable) throw StateError('Purchases are not configured');
    await configure();
    try {
      await Purchases.purchase(PurchaseParams.package(product.package));
      _log('purchaseSubscription OK ${product.productId}');
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      _log('purchaseSubscription code=$code message=${e.message}');
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        throw PurchaseCancelledException();
      }
      rethrow;
    }
  }

  /// Re-links store subscriptions to the current RevenueCat user.
  Future<void> restoreSubscriptions() async {
    if (!isAvailable) return;
    await configure();
    await Purchases.restorePurchases();
  }

  static String membershipProductId(String storeIdentifier) =>
      storeIdentifier.split(':').first.trim();

  static const _knownPackIds = {
    'banana_tickets_28',
    'banana_tickets_70',
  };

  /// Completed store transactions that the API can credit (idempotent).
  Future<List<({String productId, String storeTransactionId})>>
      completedPackPurchases() async {
    if (!isAvailable) return const [];
    await configure();
    try {
      await Purchases.restorePurchases();
    } catch (e) {
      _log('restorePurchases failed: $e');
    }
    final info = await Purchases.getCustomerInfo();
    final seen = <String>{};
    final completed = <({String productId, String storeTransactionId})>[];
    for (final tx in info.nonSubscriptionTransactions) {
      final productId = tx.productIdentifier.trim();
      final transactionId = tx.transactionIdentifier.trim();
      if (!_knownPackIds.contains(productId)) continue;
      if (transactionId.isEmpty || !seen.add(transactionId)) continue;
      completed.add(
        (productId: productId, storeTransactionId: transactionId),
      );
    }
    _log(
      'completedPackPurchases count=${completed.length} '
      '${completed.map((t) => '${t.productId}:${t.storeTransactionId}').join(', ')}',
    );
    return completed;
  }

  String? _latestTransactionId(CustomerInfo info, String productId) {
    for (final tx in info.nonSubscriptionTransactions) {
      if (tx.productIdentifier == productId) {
        return tx.transactionIdentifier;
      }
    }
    return info.nonSubscriptionTransactions.isNotEmpty
        ? info.nonSubscriptionTransactions.last.transactionIdentifier
        : null;
  }

  List<BananaShopPack> _fallbackPacks(
    List<BananaShopCatalogEntry> catalog, {
    required bool purchasable,
  }) {
    return catalog
        .map(
          (entry) => BananaShopPack(
            productId: entry.productId,
            bananas: entry.bananas,
            priceLabel: entry.fallbackPrice,
            isBestValue: entry.isBestValue,
            purchasable: purchasable,
          ),
        )
        .toList();
  }
}

class PurchaseCancelledException implements Exception {}

class MembershipStoreProduct {
  const MembershipStoreProduct({
    required this.productId,
    required this.priceString,
    required this.package,
    this.introPriceString,
  });

  final String productId;

  /// Regular (renewal) price, e.g. "฿360.00".
  final String priceString;
  final Package package;

  /// First-period price this user will actually pay (App Store introductory
  /// offer / Play offer such as `pro-launch-299`), or null when the product
  /// has none or the user is not eligible. The store applies it at purchase.
  final String? introPriceString;

  bool get hasIntroOffer => introPriceString != null;
}
