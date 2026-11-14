import 'dart:io';

import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/journey/presentation/widgets/achievement_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Achievement _achievement({
  required String id,
  required AchievementCategory category,
  String iconKey = 'open_book',
  bool isUnlocked = true,
}) {
  return Achievement(
    achievementId: id,
    category: category,
    rarity: AchievementRarity.common,
    titleEn: id,
    titleTh: id,
    descriptionEn: '',
    descriptionTh: '',
    iconKey: iconKey,
    target: 3,
    progress: isUnlocked ? 3 : 0,
    isUnlocked: isUnlocked,
  );
}

Widget _harness(Achievement achievement) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: AchievementBadge(
          achievement: achievement,
          size: AchievementBadge.boxFor(64),
        ),
      ),
    ),
  );
}

void main() {
  const artBadges = <String, AchievementCategory>{
    'first_hello': AchievementCategory.gettingStarted,
    'first_lesson': AchievementCategory.gettingStarted,
    'first_mission': AchievementCategory.gettingStarted,
    'beginner': AchievementCategory.gettingStarted,
    'study_time': AchievementCategory.learning,
    'bookworm': AchievementCategory.learning,
    'scholar': AchievementCategory.learning,
    'banana_graduate': AchievementCategory.learning,
    'clear_voice': AchievementCategory.learning,
    'say_hello': AchievementCategory.speaking,
    'talkative': AchievementCategory.speaking,
    'smooth_speaker': AchievementCategory.speaking,
    'conversation_master': AchievementCategory.speaking,
    'streak_3': AchievementCategory.consistency,
    'streak_7': AchievementCategory.consistency,
    'streak_14': AchievementCategory.consistency,
    'streak_30': AchievementCategory.consistency,
    'crystal_clear': AchievementCategory.skill,
    'no_hint_hero': AchievementCategory.skill,
    'english_only': AchievementCategory.skill,
    'perfect_mission': AchievementCategory.skill,
    'perfect_drill': AchievementCategory.skill,
    'daily_life_explorer': AchievementCategory.explorer,
    'travel_explorer': AchievementCategory.explorer,
    'social_explorer': AchievementCategory.explorer,
    'work_career_explorer': AchievementCategory.explorer,
    'survival_explorer': AchievementCategory.explorer,
  };

  test('every mapped badge artwork is on disk', () {
    for (final id in artBadges.keys) {
      final path = AchievementBadge.artForAchievement(id);
      expect(path, isNotNull, reason: '$id has no artwork mapped');
      expect(
        File(path!).existsSync(),
        isTrue,
        reason: 'missing asset file for $id at $path',
      );
    }
  });

  testWidgets('every badge with artwork draws it', (tester) async {
    for (final entry in artBadges.entries) {
      final id = entry.key;
      await tester.pumpWidget(
        _harness(_achievement(id: id, category: entry.value)),
      );

      expect(
        find.image(AssetImage(AchievementBadge.artForAchievement(id)!)),
        findsOneWidget,
        reason: '$id should render artwork',
      );
    }
  });

  testWidgets('a locked badge still draws its artwork', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        _achievement(
          id: 'scholar',
          category: AchievementCategory.learning,
          isUnlocked: false,
        ),
      ),
    );

    expect(
      find.image(const AssetImage('assets/images/badges/scholar_unified.webp')),
      findsOneWidget,
    );
  });

  testWidgets('a badge without artwork keeps the drawn hexagon', (
    tester,
  ) async {
    // The server can introduce a badge before its art ships with the app, and
    // shared icon keys mean it must not borrow another badge's artwork either.
    await tester.pumpWidget(
      _harness(
        _achievement(
          id: 'badge_shipped_without_art',
          category: AchievementCategory.explorer,
          iconKey: 'two_speech_bubbles',
        ),
      ),
    );

    expect(find.byType(Image), findsNothing);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
