import 'dart:async';

import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/core/services/feature_flags_remote_config.dart';
import 'package:banana_english/features/year_recap/year_recap.dart';
import 'package:banana_english/features/year_recap/year_recap_deadline.dart';
import 'package:banana_english/features/events/data/events_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => yearRecapNow = () => DateTime.utc(2026, 12, 9, 8));
  tearDown(() => yearRecapNow = DateTime.now);

  test('an empty recap payload is not a card', () {
    expect(YearRecap.tryParse({'year': 2026, 'recap': null}), isNull);
    expect(YearRecap.tryParse(null), isNull);
  });

  test('parses the approved Level Test card from a published snapshot', () {
    final card = YearRecap.fromJson({
      'recap': {
        'achievement': {
          'headline': 'ปีนี้เราติด Top 5% ด้านการสนทนาภาษาอังกฤษ',
          'footer': 'ใน Banana English เลยนะ',
          'title': 'ดาวเด่นภาษาอังกฤษ',
          'award': 'star',
        },
        'stats': {'speaking': 1248, 'streak': 32, 'practiceDays': 64},
        'displayName': 'Bogy',
        'avatarId': null,
      },
    });
    expect(card.stats, [1248, 32, 64]);
    expect(card.award, 'star');
    expect(card.footer, 'ใน Banana English เลยนะ');
  });

  testWidgets('entry is hidden for a learner without a published snapshot',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [yearRecapProvider.overrideWith((ref) async => null)],
        child: const MaterialApp(home: Scaffold(body: YearRecapEntry())),
      ),
    );
    await tester.pump();
    expect(find.text('ที่สุดแห่งปี 2026'), findsNothing);
  });

  testWidgets('the entry stays hidden until the card arrives', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final gate = Completer<YearRecap?>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          eventAvatarsProvider.overrideWithValue(const {}),
          yearRecapProvider.overrideWith((ref) => gate.future),
        ],
        child: const MaterialApp(home: Scaffold(body: YearRecapEntry())),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('กำลังโหลดการ์ด'), findsNothing);
    expect(find.text('ที่สุดแห่งปี 2026'), findsNothing);

    gate.complete(const YearRecap(
      headline: 'ปีนี้เราจอย Live Talk ไป 12 ห้อง',
      footer: 'ใน Banana English เลยนะ',
      title: 'ขาประจำ Live Talk',
      award: 'none',
      stats: [10, 2, 3],
    ));
    await tester.pumpAndSettle();
    expect(find.text('ที่สุดแห่งปี 2026'), findsOneWidget);
  });

  testWidgets('Path and Me entry labels and PNGs in both share sizes',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          eventAvatarsProvider.overrideWithValue(const {}),
          yearRecapProvider.overrideWith((ref) async => const YearRecap(
                headline: 'ปีนี้เราจอย Live Talk ไป 12 ห้อง',
                footer: 'ใน Banana English เลยนะ',
                title: 'ขาประจำ Live Talk',
                award: 'none',
                stats: [10, 2, 3],
              )),
        ],
        child: const MaterialApp(
            home: Scaffold(
                body: Column(children: [
          YearRecapEntry(),
          YearRecapEntry(compact: true),
        ]))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ดูสรุปของฉัน'), findsOneWidget);
    expect(find.text('สรุปการเรียนปี 2026'), findsOneWidget);

    final preview = find.byWidgetPredicate(
      (widget) => widget is Image && widget.image is MemoryImage,
    );
    Future<void> expectPreview(int height) async {
      for (var frame = 0; frame < 100 && preview.evaluate().isEmpty; frame++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      final image = tester.widget<Image>(preview);
      final header = (image.image as MemoryImage).bytes.buffer.asByteData();
      expect(header.getUint32(16), 1080);
      expect(header.getUint32(20), height);
    }

    await tester.tap(find.text('ดูสรุปของฉัน'));
    await tester.pump(const Duration(milliseconds: 250));
    await expectPreview(1350);
    await tester.pumpAndSettle();
    expect(find.text('โพสต์'), findsOneWidget);
    await tester.tap(find.text('สตอรี่'));
    await tester.pump();
    await expectPreview(1920);
    await tester.tap(find.byTooltip('ปิด'));
    await tester.pumpAndSettle();
    expect(find.text('ดูสรุปของฉัน'), findsNothing);
  });

  testWidgets('Path close hides that account and Me stays', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_entries(prefs));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('ซ่อน'));
    await tester.pumpAndSettle();

    expect(find.text('ที่สุดแห่งปี 2026'), findsNothing);
    expect(find.text('สรุปการเรียนปี 2026'), findsOneWidget);
    expect(find.byTooltip('ซ่อน'), findsNothing);
  });

  testWidgets('both entries stay through 31 Jan 2027 23:59 Thailand',
      (tester) async {
    yearRecapNow = () => DateTime.parse('2027-01-31T23:59:00+07:00');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_entries(prefs));
    await tester.pumpAndSettle();

    expect(find.text('ที่สุดแห่งปี 2026'), findsOneWidget);
    expect(find.text('สรุปการเรียนปี 2026'), findsOneWidget);
  });

  testWidgets('the campaign hides Path and Me at 1 Feb 2027 00:00 Thailand',
      (tester) async {
    yearRecapNow = () => DateTime.parse('2027-02-01T00:00:00+07:00');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_entries(prefs));
    await tester.pumpAndSettle();

    expect(find.text('ที่สุดแห่งปี 2026'), findsNothing);
    expect(find.text('สรุปการเรียนปี 2026'), findsNothing);
  });

  test('empty remote config hides the cards and a bad value keeps the default',
      () {
    expect(parseYearRecapHidesAt(null), yearRecapHidesAtDefault);
    expect(parseYearRecapHidesAt(''), isNull);
    expect(parseYearRecapHidesAt('   '), isNull);
    expect(parseYearRecapHidesAt('not-a-date'), yearRecapHidesAtDefault);
    expect(
      parseYearRecapHidesAt('2027-03-01T17:00:00.000Z'),
      DateTime.utc(2027, 3, 1, 17),
    );
  });

  testWidgets('a remote deadline replaces 31 Jan and an empty value hides now',
      (tester) async {
    yearRecapNow = () => DateTime.parse('2027-02-15T12:00:00+07:00');
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      _entries(prefs, hidesAt: '2027-03-01T17:00:00.000Z'),
    );
    await tester.pumpAndSettle();
    expect(find.text('ที่สุดแห่งปี 2026'), findsOneWidget);
    expect(find.text('สรุปการเรียนปี 2026'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_entries(prefs, hidesAt: ''));
    await tester.pumpAndSettle();
    expect(find.text('ที่สุดแห่งปี 2026'), findsNothing);
    expect(find.text('สรุปการเรียนปี 2026'), findsNothing);
  });
}

Widget _entries(SharedPreferences prefs, {String? hidesAt}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      eventAvatarsProvider.overrideWithValue(const {}),
      if (hidesAt != null)
        featureFlagsProvider.overrideWith((ref) async => FeatureFlags(
              iapEnabled: true,
              lineOpenChatEnabled: true,
              foundationPathVersion: 'v7',
              yearRecapHidesAt: hidesAt,
            )),
      yearRecapProvider.overrideWith((ref) async => const YearRecap(
            headline: 'ปีนี้เราจอย Live Talk ไป 12 ห้อง',
            footer: 'ใน Banana English เลยนะ',
            title: 'ขาประจำ Live Talk',
            award: 'none',
            stats: [10, 2, 3],
          )),
    ],
    child: const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          YearRecapEntry(),
          YearRecapEntry(compact: true),
        ]),
      ),
    ),
  );
}
