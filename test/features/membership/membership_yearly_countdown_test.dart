import 'package:banana_english/features/membership/domain/yearly_offer_deadline.dart';
import 'package:banana_english/features/membership/presentation/membership_theme.dart';
import 'package:banana_english/features/membership/presentation/widgets/membership_yearly_countdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpCountdown(
    WidgetTester tester, {
    required DateTime Function() now,
    bool compact = false,
    DateTime? endsAt,
    bool hide = false,
  }) {
    return tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 268,
            child: MembershipYearlyCountdown(
              palette:
                  compact ? MembershipPalette.proMax : MembershipPalette.pro,
              compact: compact,
              endsAt: hide ? null : (endsAt ?? yearlyOfferEndsAtDefault),
              now: now,
            ),
          ),
        ),
      ),
    ));
  }

  testWidgets('paywall shows the deal headline and time in Thailand',
      (tester) async {
    await pumpCountdown(
      tester,
      now: () => DateTime.parse('2026-12-09T12:00:00+07:00'),
    );

    expect(find.textContaining('ราคาพิเศษรายปีสิ้นสุดใน', findRichText: true),
        findsOneWidget);
    expect(find.text('31 ธ.ค. 23:59 น.'), findsOneWidget);
    expect(find.text('22'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('00'), findsOneWidget);
  });

  testWidgets('compact deal ticks down and disappears exactly at midnight',
      (tester) async {
    var now = DateTime.parse('2026-12-31T23:58:30+07:00');
    await pumpCountdown(tester, now: () => now, compact: true);

    expect(find.textContaining('ราคาพิเศษรายปี', findRichText: true),
        findsOneWidget);
    expect(find.text('0 วัน 00 ชม. 02 นาที'), findsOneWidget);
    now = now.add(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('0 วัน 00 ชม. 01 นาที'), findsOneWidget);

    now = now.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(find.textContaining('ราคาพิเศษรายปี', findRichText: true),
        findsNothing);
  });

  testWidgets('a remote deadline replaces the date and hides after it',
      (tester) async {
    final endsAt = DateTime.parse('2027-02-01T10:30:00+07:00');
    await pumpCountdown(
      tester,
      now: () => DateTime.parse('2027-01-20T09:00:00+07:00'),
      endsAt: endsAt,
    );
    expect(find.text('1 ก.พ. 10:30 น.'), findsOneWidget);

    await pumpCountdown(
      tester,
      now: () => endsAt,
      endsAt: endsAt,
      compact: true,
    );
    expect(find.textContaining('ราคาพิเศษรายปี', findRichText: true),
        findsNothing);

    await pumpCountdown(tester, now: () => endsAt, hide: true);
    expect(find.textContaining('ราคาพิเศษรายปี', findRichText: true),
        findsNothing);
  });

  test('empty remote config hides the offer and a bad value keeps the default',
      () {
    expect(parseYearlyOfferEndsAt(''), isNull);
    expect(parseYearlyOfferEndsAt('   '), isNull);
    expect(parseYearlyOfferEndsAt('not-a-date'), yearlyOfferEndsAtDefault);
    expect(
      parseYearlyOfferEndsAt('2027-01-01T00:00:00+07:00'),
      DateTime.utc(2026, 12, 31, 17),
    );
    expect(yearlyOfferEndsClock(yearlyOfferEndsAtDefault), '31 ธ.ค. 23:59 น.');
    expect(yearlyOfferEndsDay(yearlyOfferEndsAtDefault), 'ถึง 31 ธ.ค.');
  });

  testWidgets('opening either screen after the cutoff starts without a timer',
      (tester) async {
    final ended = DateTime.parse('2027-01-01T00:00:00+07:00');
    for (final compact in [false, true]) {
      await pumpCountdown(tester, now: () => ended, compact: compact);
      expect(find.textContaining('ราคาพิเศษรายปี', findRichText: true),
          findsNothing);
    }
  });
}
