import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'membership_catalog.dart';

/// Pro Max Early Bird / Special Offer stages, driven by Remote Config
/// `pro_max_presale` and `subscription_sale_enabled`.
enum PresalePhase {
  /// Nothing presale-related is shown.
  off,

  /// Before `saleOpensAt`: post-lesson reserve offer + reservation card.
  reserve,

  /// `saleOpensAt` .. `saleClosesAt`: Early Bird purchase for everyone.
  earlyBird,

  /// Ongoing Special Offer paywall for users who never saw Early Bird.
  specialOffer,

  /// Whenever `subscription_sale_enabled` is on (overrides every presale stage).
  normal,
}

@immutable
class PresaleConfig {
  const PresaleConfig({
    this.offerEnabled = false,
    this.earlySaleEnabled = false,
    this.specialOfferEnabled = false,
    this.saleOpensAt,
    this.saleClosesAt,
    this.priceThb = earlyBirdPriceThb,
    this.showCountdown = true,
    this.lessonsPerDay = 3,
    this.offerDays = const [1, 2, 3, 7],
  });

  final bool offerEnabled;
  final bool earlySaleEnabled;

  /// New-user Special Offer (buy-now) outside the Early Bird date window.
  final bool specialOfferEnabled;
  final DateTime? saleOpensAt;
  final DateTime? saleClosesAt;
  final int priceThb;
  final bool showCountdown;
  final int lessonsPerDay;

  /// 1-based days counted from the first day the offer was shown.
  final List<int> offerDays;

  static const disabled = PresaleConfig();

  static const defaultJson = '{}';

  /// Fail-closed: invalid JSON or missing fields keep every stage off.
  static PresaleConfig parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return disabled;
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map) return disabled;
      final map = Map<String, dynamic>.from(decoded);
      final days = map['offerDays'];
      final offerDays = days is List
          ? days
              .map((e) => e is num ? e.toInt() : int.tryParse('$e'))
              .whereType<int>()
              .where((d) => d > 0)
              .toList()
          : const [1, 2, 3, 7];
      return PresaleConfig(
        offerEnabled: map['offerEnabled'] == true,
        earlySaleEnabled: map['earlySaleEnabled'] == true,
        specialOfferEnabled: map['specialOfferEnabled'] == true,
        saleOpensAt: _date(map['saleOpensAt']),
        saleClosesAt: _date(map['saleClosesAt']),
        priceThb: _earlyBirdPriceThb(_int(map['priceThb'])),
        showCountdown: map['showCountdown'] != false,
        lessonsPerDay: (_int(map['lessonsPerDay']) ?? 3).clamp(1, 50),
        offerDays: offerDays.isEmpty ? const [1, 2, 3, 7] : offerDays,
      );
    } catch (e) {
      debugPrint('pro_max_presale parse failed (disabled): $e');
      return disabled;
    }
  }

  static DateTime? _date(Object? v) {
    if (v is! String || v.trim().isEmpty) return null;
    return DateTime.tryParse(v.trim());
  }

  static int? _int(Object? v) {
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  /// RC may ship typo extras zeros (2800 / 7800). Special Offer is ฿780/year.
  static int _earlyBirdPriceThb(int? raw) {
    if (raw == null ||
        raw == 280 ||
        raw == 2800 ||
        raw == 28000 ||
        raw == 7800 ||
        raw == 78000 ||
        raw <= 0) {
      return earlyBirdPriceThb;
    }
    return raw;
  }

  /// Yearly price spread over 12 months, e.g. 780 → "65.00".
  String get monthlyText => (priceThb / 12).toStringAsFixed(2);
}

/// Pure phase decision. [subscriptionSaleEnabled] is the separate RC bool.
PresalePhase presalePhase({
  required DateTime now,
  required PresaleConfig config,
  required bool subscriptionSaleEnabled,
}) {
  // Normal sale wins over every presale stage: once it is on, the presale
  // config is ignored (product decision, Oct 2026).
  if (subscriptionSaleEnabled) return PresalePhase.normal;

  // Special Offer replaces the timed Early Bird campaign for new users.
  if (config.specialOfferEnabled) return PresalePhase.specialOffer;

  final opens = config.saleOpensAt;
  final closes = config.saleClosesAt;
  final beforeOpen = opens != null && now.isBefore(opens);
  final inWindow = opens != null &&
      !now.isBefore(opens) &&
      (closes == null || now.isBefore(closes));

  if (beforeOpen && config.offerEnabled) return PresalePhase.reserve;
  if (inWindow && config.earlySaleEnabled) return PresalePhase.earlyBird;
  return PresalePhase.off;
}
