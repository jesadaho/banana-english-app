import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/data/models/models.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_lesson_result.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_rewards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

UiV2RewardItem _item(int i) => UiV2RewardItem(
      art: const ColoredBox(color: Colors.purple),
      label: 'เหรียญตราใหม่',
      title: 'Badge $i',
      detail: 'เหตุผลที่ได้ $i',
      where: 'ดูได้ในหน้า Journey',
    );

Widget _host(int count, {VoidCallback? onContinue}) => MaterialApp(
      home: Scaffold(
        body: UiV2Rewards(
          locale: ContentLocale.th,
          items: [for (var i = 0; i < count; i++) _item(i)],
          onContinue: onContinue ?? () {},
          playSound: false,
        ),
      ),
    );

double _ctaOpacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('เก็บรางวัล'),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

/// Box drops in, then the learner taps it open.
Future<void> _open(WidgetTester tester) async {
  await tester.pump();
  // Box waits for the page fade, then drops onto the pedestal.
  for (var i = 0; i < 11; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.text('แตะเพื่อเปิด'), findsOneWidget);
  await tester.tap(find.byKey(UiV2Rewards.boxKey));
  await tester.pump();
}

void main() {
  test('layout follows the reward count', () {
    expect(uiV2RewardsLayoutFor(1), UiV2RewardsLayout.one);
    expect(uiV2RewardsLayoutFor(3), UiV2RewardsLayout.list);
    expect(uiV2RewardsLayoutFor(4), UiV2RewardsLayout.compactList);
    expect(uiV2RewardsLayoutFor(5), UiV2RewardsLayout.compactList);
  });

  testWidgets('one reward: hero with where line, Continue waits for it',
      (tester) async {
    var tapped = 0;
    await tester.pumpWidget(_host(1, onContinue: () => tapped++));
    await tester.pump();
    expect(find.text('เก็บรางวัล'), findsNothing, reason: 'box still closed');
    await _open(tester);
    expect(find.text('ได้รับรางวัลพิเศษ!'), findsOneWidget);
    expect(find.text('เหตุผลที่ได้ 0'), findsOneWidget);
    expect(find.text('ดูได้ในหน้า Journey'), findsOneWidget);
    expect(_ctaOpacity(tester), 0);

    await tester.tap(find.text('เก็บรางวัล'), warnIfMissed: false);
    expect(tapped, 0, reason: 'button is not tappable before it shows');

    await tester.pump(UiV2Rewards.totalFor(1));
    expect(_ctaOpacity(tester), 1);
    await tester.tap(find.text('เก็บรางวัล'));
    expect(tapped, 1);
  });

  testWidgets('three rewards: list with count in the heading', (tester) async {
    await tester.pumpWidget(_host(3));
    await _open(tester);
    expect(find.text('ได้รับรางวัลพิเศษ 3 อย่าง!'), findsOneWidget);
    expect(find.text('ดูได้ในหน้า Journey'), findsNothing);
    expect(find.text('เหรียญตราใหม่'), findsOneWidget, reason: 'label once');
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('reward_tile_$i')), findsOneWidget);
    }
    await tester.pump(UiV2Rewards.totalFor(3));
    expect(_ctaOpacity(tester), 1);
  });

  testWidgets('five rewards fit as a list with no overflow', (tester) async {
    tester.view.physicalSize = const Size(375 * 3, 667 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(5));
    await _open(tester);
    await tester.pump(UiV2Rewards.totalFor(5));
    expect(tester.takeException(), isNull);
    final last = tester.getRect(find.byKey(const ValueKey('reward_tile_4')));
    final cta = tester.getRect(find.text('เก็บรางวัล'));
    expect(last.bottom, lessThan(cta.top),
        reason: 'all five fit above Collect');
    expect(
      tester.getSize(find.byKey(const ValueKey('reward_tile_0'))).width,
      tester.getSize(find.byKey(const ValueKey('reward_tile_4'))).width,
    );
  });

  testWidgets('box opens by itself after one shake', (tester) async {
    await tester.pumpWidget(_host(2));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('ได้รับรางวัลพิเศษ 2 อย่าง!'), findsNothing);
    await tester.pump(UiV2Rewards.autoOpenAfter);
    await tester.pump();
    expect(find.text('ได้รับรางวัลพิเศษ 2 อย่าง!'), findsOneWidget);
    await tester.pump(UiV2Rewards.totalFor(2));
  });

  test('lesson end badges are parsed as unlocked', () {
    final badges = newAchievementsFromJson([
      {
        'achievementId': 'first_lesson',
        'category': 'learning',
        'rarity': 'common',
        'titleEn': 'First lesson',
        'titleTh': 'เรียนบทแรกสำเร็จ',
        'descriptionEn': '',
        'descriptionTh': '',
        'iconKey': 'first_lesson',
        'target': 1,
        'progress': 1,
      },
    ]);
    expect(badges, hasLength(1));
    expect(badges.single.isUnlocked, isTrue);
    expect(badges.single.titleTh, 'เรียนบทแรกสำเร็จ');
  });

  testWidgets('result page has a single Next button', (tester) async {
    var next = 0;
    var home = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UiV2LessonResultBody(
            locale: ContentLocale.th,
            lessonTitle: 'Greetings',
            stats: null,
            hasNext: false,
            leaving: false,
            onReplay: () {},
            onContinue: () => next++,
            onHome: () => home++,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(ContentLocaleResolver.uiV2Continue(ContentLocale.th)),
        findsOneWidget);
    expect(
        find.text(
            ContentLocaleResolver.learnBackToLearnLabel(ContentLocale.th)),
        findsNothing);
    await tester
        .tap(find.text(ContentLocaleResolver.uiV2Continue(ContentLocale.th)));
    expect(home, 1); // last lesson: Next goes back to the path
    expect(next, 0);
  });
}
