import 'package:banana_english/features/membership/domain/presale_config.dart';
import 'package:banana_english/features/membership/domain/presale_offer_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const config = PresaleConfig(offerEnabled: true);
  const specialConfig = PresaleConfig(
    specialOfferEnabled: true,
    offerDays: [1, 2, 3, 7],
  );

  bool show({
    PresalePhase phase = PresalePhase.reserve,
    PresaleConfig? cfg,
    bool reserved = false,
    int nodes = 3,
    String today = '2026-10-25',
    String? first,
    String? last,
    bool specialOfferEligible = true,
    bool subscribed = false,
  }) =>
      shouldShowPresaleOffer(
        phase: phase,
        config: cfg ?? config,
        reserved: reserved,
        nodesToday: nodes,
        today: today,
        firstOfferDay: first,
        lastShownDay: last,
        specialOfferEligible: specialOfferEligible,
        subscribed: subscribed,
      );

  group('shouldShowPresaleOffer', () {
    test('first offer after the 3rd node', () {
      expect(show(nodes: 2), isFalse);
      expect(show(), isTrue);
    });

    test('days 1, 2, 3, 7 from the first day shown (no day 5)', () {
      const first = '2026-10-25';
      expect(show(today: '2026-10-25', first: first, last: first), isFalse);
      // D2
      expect(show(today: '2026-10-26', first: first, last: first), isTrue);
      // D3
      expect(show(today: '2026-10-27', first: first, last: '2026-10-26'), isTrue);
      expect(show(today: '2026-10-28', first: first), isFalse);
      // Day 5 (index 5) is no longer an offer day.
      expect(show(today: '2026-10-29', first: first), isFalse);
      expect(show(today: '2026-10-31', first: first), isTrue);
      expect(show(today: '2026-11-02', first: first), isFalse);
    });

    test('never for reserved users during the reserve phase', () {
      expect(show(reserved: true), isFalse);
      expect(show(phase: PresalePhase.off), isFalse);
    });

    test('regular sale: plans paywall after 3 nodes on D1/D2/D3/D7, free users only',
        () {
      expect(show(phase: PresalePhase.normal, nodes: 2), isFalse);
      expect(show(phase: PresalePhase.normal), isTrue);
      expect(show(phase: PresalePhase.normal, subscribed: true), isFalse);
      // Not gated by the Special Offer cohort or reservations.
      expect(show(phase: PresalePhase.normal, specialOfferEligible: false), isTrue);
      const first = '2026-10-25';
      expect(
        show(phase: PresalePhase.normal, today: '2026-10-26', first: first),
        isTrue,
      );
      expect(
        show(phase: PresalePhase.normal, today: '2026-10-27', first: first),
        isTrue,
      );
    });

    test('Early Bird sale shows the purchase paywall after 3 nodes, even if reserved',
        () {
      expect(show(phase: PresalePhase.earlyBird, nodes: 2), isFalse);
      expect(show(phase: PresalePhase.earlyBird), isTrue);
      expect(show(phase: PresalePhase.earlyBird, reserved: true), isTrue);
      expect(
        show(
          phase: PresalePhase.earlyBird,
          today: '2026-10-25',
          last: '2026-10-25',
        ),
        isFalse,
      );
    });

    test('Special Offer shows on D1/D2/D3/D7 only for the eligible cohort', () {
      expect(
        show(phase: PresalePhase.specialOffer, cfg: specialConfig, nodes: 2),
        isFalse,
      );
      expect(
        show(phase: PresalePhase.specialOffer, cfg: specialConfig),
        isTrue,
      );
      expect(
        show(
          phase: PresalePhase.specialOffer,
          cfg: specialConfig,
          specialOfferEligible: false,
        ),
        isFalse,
      );
      expect(
        show(
          phase: PresalePhase.specialOffer,
          cfg: specialConfig,
          reserved: true,
        ),
        isFalse,
      );

      const first = '2026-10-25';
      expect(
        show(
          phase: PresalePhase.specialOffer,
          cfg: specialConfig,
          today: '2026-10-26',
          first: first,
          last: first,
        ),
        isTrue,
      );
      expect(
        show(
          phase: PresalePhase.specialOffer,
          cfg: specialConfig,
          today: '2026-10-27',
          first: first,
          last: '2026-10-26',
        ),
        isTrue,
      );
      expect(
        show(
          phase: PresalePhase.specialOffer,
          cfg: specialConfig,
          today: '2026-10-29',
          first: first,
          last: first,
        ),
        isFalse,
      );
      expect(
        show(
          phase: PresalePhase.specialOffer,
          cfg: specialConfig,
          today: '2026-10-31',
          first: first,
          last: first,
        ),
        isTrue,
      );
    });
  });

  group('PresaleOfferStore', () {
    test('first snapshot is a baseline, later diffs count', () async {
      SharedPreferences.setMockInitialValues({});
      final store = PresaleOfferStore(await SharedPreferences.getInstance());
      const day = '2026-10-25';
      expect(
          await store.recordCompletedNodes(
              pathId: 'f', completedNodeIds: {'a', 'b'}, today: day),
          0);
      expect(
          await store.recordCompletedNodes(
              pathId: 'f', completedNodeIds: {'a', 'b', 'c'}, today: day),
          1);
      expect(
          await store.recordCompletedNodes(
              pathId: 'f',
              completedNodeIds: {'a', 'b', 'c', 'd', 'e'},
              today: day),
          3);
      expect(store.nodesToday('2026-10-26'), 0);
      await store.markShown(day);
      await store.markShown('2026-10-27');
      expect(store.firstOfferDay, day);
      expect(store.lastShownDay, '2026-10-27');
    });

    test('Games-tab rounds add to the same daily count', () async {
      SharedPreferences.setMockInitialValues({});
      final store = PresaleOfferStore(await SharedPreferences.getInstance());
      const day = '2026-10-25';
      expect(await store.recordGamePlay(today: day), 1);
      expect(await store.recordGamePlay(today: day), 2);
      expect(
        await store.recordCompletedNodes(
          pathId: 'f',
          completedNodeIds: {'a'},
          today: day,
        ),
        2,
      ); // first snapshot is a baseline
      expect(
        await store.recordCompletedNodes(
          pathId: 'f',
          completedNodeIds: {'a', 'b'},
          today: day,
        ),
        3,
      );
    });

    test('cohort: new installs are eligible, Early Bird exposure is not',
        () async {
      SharedPreferences.setMockInitialValues({});
      final fresh = PresaleOfferStore(await SharedPreferences.getInstance());
      expect(fresh.isSpecialOfferEligible, isTrue);

      SharedPreferences.setMockInitialValues({
        'presale_offer_first_day': '2026-10-20',
      });
      final exposed = PresaleOfferStore(await SharedPreferences.getInstance());
      expect(exposed.isSpecialOfferEligible, isFalse);
    });
  });

  group('presalePhase from Remote Config JSON', () {
    const raw = '''
{"offerEnabled":true,"earlySaleEnabled":true,"saleOpensAt":"2026-10-01T10:00:00+07:00","saleClosesAt":"2026-11-08T10:00:00+07:00","priceThb":780,"showCountdown":true,"lessonsPerDay":3,"offerDays":[1,3,5,7]}
''';

    test('open window is earlyBird without 3 lessons', () {
      final parsed = PresaleConfig.parse(raw);
      expect(parsed.earlySaleEnabled, isTrue);
      expect(
        presalePhase(
          now: DateTime.parse('2026-10-23T20:00:00+07:00'),
          config: parsed,
          subscriptionSaleEnabled: false,
        ),
        PresalePhase.earlyBird,
      );
      expect(
        shouldShowPresaleOffer(
          phase: PresalePhase.earlyBird,
          config: parsed,
          reserved: false,
          nodesToday: 0,
          today: '2026-10-23',
        ),
        isFalse,
      );
      expect(
        shouldShowPresaleOffer(
          phase: PresalePhase.earlyBird,
          config: parsed,
          reserved: false,
          nodesToday: 3,
          today: '2026-10-23',
        ),
        isTrue,
      );
    });
  });
}
