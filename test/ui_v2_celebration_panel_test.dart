import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/ui_v2/domain/ui_v2_lesson_stats.dart';
import 'package:banana_english/features/ui_v2/presentation/flutter_celebration/flutter_celebration_film.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SessionRewardSummary _rewards({int xp = 20, int gems = 5}) => SessionRewardSummary(
      xpEarned: xp,
      seedsEarned: gems,
      ratingLabel: 'Lesson Complete',
      streakDays: 2,
      previousStreakDays: 1,
      balances: const RewardBalances(bananas: 0, xp: 100, seeds: 10),
      isDailyMission: false,
    );

Widget _host({SessionRewardSummary? rewards, bool settled = false}) => MaterialApp(
      home: Scaffold(
        body: UiV2Celebration(
          locale: ContentLocale.th,
          level: UiV2CelebrationLevel.normal,
          rewards: rewards,
          rewardsSettled: settled,
          playSound: false,
          onContinue: () {},
        ),
      ),
    );

bool _panelUp(WidgetTester tester) =>
    tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset == Offset.zero;

void main() {
  testWidgets('panel waits for the film, then for XP and Gems', (tester) async {
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 1000));
    expect(_panelUp(tester), isFalse, reason: 'too early: film still playing');

    await tester.pump(const Duration(milliseconds: 800));
    expect(_panelUp(tester), isFalse, reason: 'rewards not back yet');

    await tester.pumpWidget(_host(rewards: _rewards(), settled: true));
    await tester.pump();
    expect(_panelUp(tester), isTrue);
    expect(find.text('+20 XP'), findsOneWidget);
    expect(find.text('+5 Gems'), findsOneWidget);
  });

  testWidgets('panel still shows if the save never answers', (tester) async {
    await tester.pumpWidget(_host());
    await tester.pump(UiV2Celebration.panelDelay(UiV2CelebrationLevel.normal));
    await tester.pump(UiV2Celebration.rewardsWait);
    await tester.pump();
    expect(_panelUp(tester), isTrue);
  });

  testWidgets('replay with no reward says why', (tester) async {
    await tester.pumpWidget(_host(rewards: _rewards(xp: 0, gems: 0), settled: true));
    await tester.pump(const Duration(milliseconds: 1700));
    expect(_panelUp(tester), isTrue);
    expect(find.text('วันนี้รับรางวัลรอบทบทวนไปแล้วครับ'), findsOneWidget);
  });

  for (final film in UiV2BigFilm.values) {
    testWidgets('Perfect! waits for the ${film.name} payoff, then the panel',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: UiV2Celebration(
            locale: ContentLocale.th,
            level: UiV2CelebrationLevel.perfect,
            perfectFilm: film,
            rewards: _rewards(),
            rewardsSettled: true,
            playSound: false,
            onContinue: () {},
          ),
        ),
      ));
      final at = (uiV2PerfectWordAt(film) * 1000).round();
      await tester.pump();
      expect(find.text('Perfect!'), findsNothing);
      await tester.pump(Duration(milliseconds: at - 100));
      expect(find.text('Perfect!'), findsNothing, reason: 'gives it away');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Perfect!'), findsOneWidget);
      expect(_panelUp(tester), isFalse, reason: 'word lands first');
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump();
      expect(_panelUp(tester), isTrue);
    });
  }
}
