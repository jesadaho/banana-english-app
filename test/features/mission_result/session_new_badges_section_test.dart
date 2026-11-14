import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/data/models/models.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/mission_result/presentation/widgets/session_new_badges_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Achievement _achievement({
  String id = 'perfect_mission',
  String titleEn = 'Perfect Mission',
  String titleTh = 'ภารกิจไร้ที่ติ',
  String descriptionEn = 'Finish a mission with a perfect score!',
  String descriptionTh = 'ทำภารกิจได้สมบูรณ์แบบ!',
}) {
  return Achievement(
    achievementId: id,
    category: AchievementCategory.skill,
    rarity: AchievementRarity.rare,
    titleEn: titleEn,
    titleTh: titleTh,
    descriptionEn: descriptionEn,
    descriptionTh: descriptionTh,
    iconKey: 'target',
    target: 1,
    progress: 1,
    isUnlocked: true,
  );
}

Widget _harness(List<Achievement> achievements, {ContentLocale? locale}) {
  return MaterialApp(
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SessionNewBadgesSection(
          achievements: achievements,
          locale: locale ?? ContentLocale.en,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a session that unlocked a badge announces it', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_harness([_achievement()]));

    expect(find.text('NEW BADGE UNLOCKED!'), findsOneWidget);
    expect(find.text('Perfect Mission'), findsOneWidget);
    expect(find.text('Finish a mission with a perfect score!'), findsOneWidget);
  });

  testWidgets('two badges share one headline, pluralised', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness([
        _achievement(),
        _achievement(id: 'first_mission', titleEn: 'First Mission'),
      ]),
    );

    expect(find.text('NEW BADGES UNLOCKED!'), findsOneWidget);
    expect(find.text('Perfect Mission'), findsOneWidget);
    expect(find.text('First Mission'), findsOneWidget);
  });

  testWidgets('a session that unlocked nothing takes no space', (tester) async {
    await tester.pumpWidget(_harness(const []));

    expect(find.textContaining('UNLOCKED'), findsNothing);
    expect(tester.getSize(find.byType(SessionNewBadgesSection)), Size.zero);
  });

  testWidgets('a Thai learner reads the Thai title', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness([_achievement()], locale: ContentLocale.th),
    );

    expect(find.text('ปลดล็อกเหรียญใหม่!'), findsOneWidget);
    expect(find.text('ภารกิจไร้ที่ติ'), findsOneWidget);
    expect(find.text('Perfect Mission'), findsNothing);
  });

  test('a reported new badge counts as unlocked even without the flag', () {
    // The endpoint's documented payload for newAchievements omits isUnlocked,
    // and an unlocked-looking badge is the whole point of the card.
    final result = MissionResultModel.fromJson({
      'sessionId': 's1',
      'feedbackEn': 'Nice work',
      'feedbackTh': 'เก่งมาก',
      'grammarTip': '',
      'vocab': <dynamic>[],
      'durationSeconds': 120,
      'newAchievements': [
        {
          'achievementId': 'perfect_mission',
          'titleEn': 'Perfect Mission',
          'titleTh': 'ภารกิจไร้ที่ติ',
          'iconKey': 'target',
          'category': 'skill',
          'rarity': 'rare',
        },
      ],
    });

    expect(result.newAchievements, hasLength(1));
    expect(result.newAchievements.single.isUnlocked, isTrue);
    expect(result.newAchievements.single.titleEn, 'Perfect Mission');
  });

  test('a session with no unlocks parses to an empty list', () {
    final result = MissionResultModel.fromJson({
      'sessionId': 's1',
      'feedbackEn': 'Nice work',
      'feedbackTh': 'เก่งมาก',
      'grammarTip': '',
      'vocab': <dynamic>[],
      'durationSeconds': 120,
    });

    expect(result.newAchievements, isEmpty);
  });
}
