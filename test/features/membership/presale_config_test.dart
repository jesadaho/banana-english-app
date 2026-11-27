import 'package:banana_english/features/membership/domain/presale_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final opens = DateTime.parse('2026-11-01T10:00:00+07:00');
  final closes = DateTime.parse('2026-11-08T10:00:00+07:00');
  final config = PresaleConfig(
    offerEnabled: true,
    earlySaleEnabled: true,
    saleOpensAt: opens,
    saleClosesAt: closes,
  );

  PresalePhase phase(DateTime now,
          {PresaleConfig? c, bool sale = false}) =>
      presalePhase(
          now: now, config: c ?? config, subscriptionSaleEnabled: sale);

  group('PresaleConfig.parse', () {
    test('full JSON', () {
      final c = PresaleConfig.parse(
          '{"offerEnabled":true,"earlySaleEnabled":true,'
          '"specialOfferEnabled":true,'
          '"saleOpensAt":"2026-11-01T10:00:00+07:00",'
          '"saleClosesAt":"2026-11-08T10:00:00+07:00","priceThb":780,'
          '"showCountdown":false,"lessonsPerDay":3,"offerDays":[1,2,3,7]}');
      expect(c.offerEnabled, isTrue);
      expect(c.earlySaleEnabled, isTrue);
      expect(c.specialOfferEnabled, isTrue);
      expect(c.saleOpensAt, opens);
      expect(c.saleClosesAt, closes);
      expect(c.priceThb, 780);
      expect(c.showCountdown, isFalse);
      expect(c.offerDays, [1, 2, 3, 7]);
      expect(c.monthlyText, '65.00');
    });

    test('default offerDays are 1, 2, 3, 7', () {
      final c = PresaleConfig.parse(
          '{"offerEnabled":true,"earlySaleEnabled":true}');
      expect(c.offerDays, [1, 2, 3, 7]);
      expect(c.specialOfferEnabled, isFalse);
      expect(c.priceThb, 780);
    });

    test('legacy 280 / typo 2800 / 7800 map to ฿780', () {
      for (final price in [280, 2800, 7800]) {
        final c = PresaleConfig.parse(
            '{"offerEnabled":true,"earlySaleEnabled":true,"priceThb":$price}');
        expect(c.priceThb, 780, reason: '$price');
        expect(c.monthlyText, '65.00', reason: '$price');
      }
    });

    test('invalid or empty JSON is fully off', () {
      for (final raw in ['', '{}', 'nope', '[1]']) {
        final c = PresaleConfig.parse(raw);
        expect(c.offerEnabled, isFalse, reason: raw);
        expect(c.earlySaleEnabled, isFalse, reason: raw);
        expect(c.specialOfferEnabled, isFalse, reason: raw);
      }
    });
  });

  group('presalePhase', () {
    test('reserve before open, earlyBird in window, off after', () {
      expect(phase(opens.subtract(const Duration(days: 2))),
          PresalePhase.reserve);
      expect(phase(opens), PresalePhase.earlyBird);
      expect(phase(closes.subtract(const Duration(seconds: 1))),
          PresalePhase.earlyBird);
      expect(phase(closes), PresalePhase.off);
      expect(phase(closes, sale: true), PresalePhase.normal);
    });

    test('specialOfferEnabled wins over the date-window stages', () {
      final special = PresaleConfig(
        offerEnabled: true,
        earlySaleEnabled: true,
        specialOfferEnabled: true,
        saleOpensAt: opens,
        saleClosesAt: closes,
      );
      expect(phase(opens.subtract(const Duration(days: 2)), c: special),
          PresalePhase.specialOffer);
      expect(phase(opens, c: special), PresalePhase.specialOffer);
      expect(phase(closes, c: special), PresalePhase.specialOffer);
      expect(phase(opens, c: special, sale: true), PresalePhase.normal);
    });

    test('each stage flag is independent', () {
      final noOffer = PresaleConfig(
          earlySaleEnabled: true, saleOpensAt: opens, saleClosesAt: closes);
      expect(phase(opens.subtract(const Duration(hours: 1)), c: noOffer),
          PresalePhase.off);
      expect(phase(opens, c: noOffer), PresalePhase.earlyBird);

      final noEarly = PresaleConfig(
          offerEnabled: true, saleOpensAt: opens, saleClosesAt: closes);
      expect(phase(opens, c: noEarly), PresalePhase.off);
      expect(phase(opens, c: noEarly, sale: true), PresalePhase.normal);
    });

    test('no dates: only normal sale or specialOffer can show', () {
      const c = PresaleConfig(offerEnabled: true, earlySaleEnabled: true);
      expect(phase(opens, c: c), PresalePhase.off);
      expect(phase(opens, c: c, sale: true), PresalePhase.normal);
      const special = PresaleConfig(specialOfferEnabled: true);
      expect(phase(opens, c: special), PresalePhase.specialOffer);
    });
  });

  group('normal sale override', () {
    test('subscription_sale_enabled wins over every presale stage', () {
      final opens = DateTime.parse('2026-11-01T10:00:00+07:00');
      final config = PresaleConfig.parse(
        '{"offerEnabled":true,"earlySaleEnabled":true,'
        '"specialOfferEnabled":true,'
        '"saleOpensAt":"2026-11-01T10:00:00+07:00",'
        '"saleClosesAt":"2026-11-08T10:00:00+07:00"}',
      );
      for (final now in [
        opens.subtract(const Duration(days: 1)),
        opens,
        opens.add(const Duration(days: 30)),
      ]) {
        expect(
          presalePhase(now: now, config: config, subscriptionSaleEnabled: true),
          PresalePhase.normal,
        );
      }
    });
  });
}
