import 'dart:math';

import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/ui_v2/domain/ui_v2_game_result_copy.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_game_result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('tiers', () {
    test('all right is perfect, under half is rough', () {
      expect(uiV2GameTierFor(correct: 8, total: 8), UiV2GameTier.perfect);
      expect(uiV2GameTierFor(correct: 6, total: 8), UiV2GameTier.mixed);
      expect(uiV2GameTierFor(correct: 4, total: 8), UiV2GameTier.mixed);
      expect(uiV2GameTierFor(correct: 3, total: 8), UiV2GameTier.rough);
      expect(uiV2GameTierFor(correct: 0, total: 0), UiV2GameTier.rough);
    });
  });

  group('gold sign', () {
    const seasoned = UiV2GoldSignState(results: 40, sinceGold: 3, everGold: true);

    test('drops below the chance, not above', () {
      expect(uiV2ShouldDropGold(seasoned, 0.07), isTrue);
      expect(uiV2ShouldDropGold(seasoned, 0.08), isFalse);
    });

    test('pity: guaranteed after a long dry run', () {
      const dry = UiV2GoldSignState(
          results: 80, sinceGold: uiV2GoldSignPity - 1, everGold: true);
      expect(uiV2ShouldDropGold(dry, 0.99), isTrue);
    });

    test('new learners see one by their fifth result', () {
      const fresh = UiV2GoldSignState(
          results: uiV2GoldSignFirstBy - 1, sinceGold: uiV2GoldSignFirstBy - 1);
      expect(uiV2ShouldDropGold(fresh, 0.99), isTrue);
      const early = UiV2GoldSignState(results: 1, sinceGold: 1);
      expect(uiV2ShouldDropGold(early, 0.99), isFalse);
    });

    test('rate over many seasoned results is about 7.5%', () {
      final rng = Random(7);
      var gold = 0;
      for (var i = 0; i < 20000; i++) {
        if (uiV2ShouldDropGold(seasoned, rng.nextDouble())) gold++;
      }
      expect(gold / 20000, closeTo(0.075, 0.01));
    });

    test('take saves counters and never repeats the last sign', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      String? last;
      var sawGold = false;
      for (var i = 0; i < 12; i++) {
        final copy = takeUiV2GameResultCopy(
          prefs: prefs,
          tier: UiV2GameTier.mixed,
          locale: ContentLocale.th,
          unit: 'ประโยค',
          random: Random(i),
        );
        expect(copy.sign, isNot(last));
        expect(copy.headline, isNot(contains('{u}')));
        last = copy.sign;
        sawGold |= copy.rare;
      }
      expect(sawGold, isTrue, reason: 'first gold by the fifth result');
      expect(readUiV2GoldSignState(prefs).results, 12);
    });
  });

  group('streak from the API', () {
    test('reads streak fields and builds the streak page summary', () {
      final s = StreakActivity.fromJson({
        'streakDays': 5,
        'previousStreakDays': 4,
        'streakIncreased': true,
      })!;
      final r = s.toRewardSummary();
      expect(r.streakDays, 5);
      expect(r.streakIncreased, isTrue);
      expect(StreakActivity.fromJson({'xpEarned': 3}), isNull);
    });
  });

  group('page', () {
    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    Widget host({
      required int correct,
      required UiV2GameResultCopy copy,
      List<UiV2GameMiss> misses = const [],
      VoidCallback? onContinue,
    }) =>
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: UiV2GameResultBody(
                locale: ContentLocale.th,
                gameName: 'Say It in English',
                unit: 'ประโยค',
                correct: correct,
                total: 8,
                elapsedSec: 168,
                copy: copy,
                misses: misses,
                leaving: false,
                onContinue: onContinue ?? () {},
                onReplay: () {},
                onSpeak: (_) {},
                onShare: (_) {},
              ),
            ),
          ),
        );

    testWidgets('mixed: sign, headline, practice pill opens the sheet',
        (tester) async {
      phone(tester);
      await tester.pumpWidget(host(
        correct: 6,
        copy: const UiV2GameResultCopy(
            sign: 'ดีย์', headline: 'ทำถึงอยู่นะ!', rare: false),
        misses: const [
          UiV2GameMiss(text: 'Turn left.', translation: 'เลี้ยวซ้าย'),
          UiV2GameMiss(text: 'Go straight.', translation: 'ตรงไป'),
        ],
      ));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('ดีย์'), findsOneWidget);
      expect(find.text('ทำถึงอยู่นะ!'), findsOneWidget);
      expect(find.text('2:48'), findsOneWidget);
      expect(find.text('เวลาที่ใช้'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.byKey(UiV2GameResultBody.practiceKey), findsOneWidget);
      expect(find.byKey(const ValueKey('ui_v2_game_rare_chip')), findsNothing);

      await tester.tap(find.byKey(UiV2GameResultBody.practiceKey));
      await tester.pumpAndSettle();
      expect(find.text('Turn left.'), findsOneWidget);
      expect(find.text('ฝึกอีกนิด'), findsOneWidget);
    });

    testWidgets('perfect + gold: no practice pill, rare chip shows',
        (tester) async {
      phone(tester);
      var next = 0;
      await tester.pumpWidget(host(
        correct: 8,
        copy: const UiV2GameResultCopy(
            sign: 'GOAT', headline: 'หายากกว่าคนตื่นเช้า', rare: true),
        onContinue: () => next++,
      ));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(UiV2GameResultBody.practiceKey), findsNothing);
      expect(find.byKey(const ValueKey('ui_v2_game_rare_chip')), findsOneWidget);
      expect(find.textContaining('PERFECT'), findsOneWidget);
      expect(find.byKey(UiV2GameResultBody.shareKey), findsOneWidget);
      await tester.tap(find.byKey(UiV2GameResultBody.continueKey));
      expect(next, 1);
    });

    test('every sign fits the board without wrapping', () {
      for (final s in uiV2AllGameSigns()) {
        expect(s.contains('\n'), isFalse);
        expect(s.length, lessThanOrEqualTo(10), reason: s);
      }
    });
  });
}
