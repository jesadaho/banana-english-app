import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'membership_catalog.dart';

/// Banana Pro Launch Offer display prices from Remote Config `pro_launch_offer`.
///
/// Checkout still uses the store product (`pro_yearly`); this only drives UI
/// copy so price can change without an app release.
@immutable
class ProLaunchOfferConfig {
  const ProLaunchOfferConfig({
    this.priceThb = proLaunchPriceThb,
    this.wasPriceThb = proLaunchWasPriceThb,
  });

  final int priceThb;
  final int wasPriceThb;

  static const defaults = ProLaunchOfferConfig();

  static const defaultJson =
      '{"priceThb":$proLaunchPriceThb,"wasPriceThb":$proLaunchWasPriceThb}';

  /// Yearly price spread over 12 months, e.g. 299 → "24.92".
  String get monthlyText => (priceThb / 12).toStringAsFixed(2);

  static ProLaunchOfferConfig parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return defaults;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map) return defaults;
      final map = Map<String, dynamic>.from(decoded);
      return ProLaunchOfferConfig(
        priceThb: _positiveInt(map['priceThb']) ?? proLaunchPriceThb,
        wasPriceThb: _positiveInt(map['wasPriceThb']) ?? proLaunchWasPriceThb,
      );
    } catch (e) {
      debugPrint('pro_launch_offer parse failed (defaults): $e');
      return defaults;
    }
  }

  static int? _positiveInt(Object? v) {
    final n = switch (v) {
      final num n => n.toInt(),
      final String s => int.tryParse(s.trim()),
      _ => null,
    };
    if (n == null || n <= 0) return null;
    return n;
  }
}
