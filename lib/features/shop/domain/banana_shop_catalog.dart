/// Banana Ticket IAP packs. Display amounts come from `GET /purchases/catalog`.
/// [fallback] is only used when the API is unreachable.
abstract final class BananaShopCatalog {
  static const fallback = [
    BananaShopCatalogEntry(
      productId: 'banana_tickets_28',
      bananas: 100,
      fallbackPrice: '฿79',
      isBestValue: true,
    ),
  ];

  static List<String> productIdsOf(List<BananaShopCatalogEntry> catalog) =>
      catalog.map((pack) => pack.productId).toList(growable: false);
}

class BananaShopCatalogEntry {
  const BananaShopCatalogEntry({
    required this.productId,
    required this.bananas,
    required this.fallbackPrice,
    required this.isBestValue,
  });

  final String productId;
  final int bananas;
  final String fallbackPrice;
  final bool isBestValue;

  factory BananaShopCatalogEntry.fromJson(Map<String, dynamic> json) {
    return BananaShopCatalogEntry(
      productId: json['productId'] as String? ?? '',
      bananas: json['bananas'] as int? ?? 0,
      fallbackPrice: json['fallbackPrice'] as String? ?? '',
      isBestValue: json['bestValue'] as bool? ?? false,
    );
  }
}

class BananaShopPack {
  const BananaShopPack({
    required this.productId,
    required this.bananas,
    required this.priceLabel,
    required this.isBestValue,
    this.purchasable = true,
  });

  final String productId;
  final int bananas;
  final String priceLabel;
  final bool isBestValue;
  final bool purchasable;
}

class PurchaseClaimResult {
  const PurchaseClaimResult({
    required this.bananasGranted,
    required this.bananaBalance,
    required this.alreadyClaimed,
  });

  final int bananasGranted;
  final int bananaBalance;
  final bool alreadyClaimed;

  factory PurchaseClaimResult.fromJson(Map<String, dynamic> json) {
    return PurchaseClaimResult(
      bananasGranted: json['bananasGranted'] as int? ?? 0,
      bananaBalance: json['bananaBalance'] as int? ?? 0,
      alreadyClaimed: json['alreadyClaimed'] as bool? ?? false,
    );
  }
}
