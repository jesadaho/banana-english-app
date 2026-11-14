import 'package:banana_english/features/journey/domain/user_level.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserLevelProgress.fromTotalXp', () {
    test('0 XP is level 1 with empty progress', () {
      final p = UserLevelProgress.fromTotalXp(0);
      expect(p.level, 1);
      expect(p.xpInLevel, 0);
      expect(p.xpRequired, 1000);
      expect(p.xpToNextLevel, 1000);
      expect(p.progressFraction, 0);
    });

    test('negative XP is treated as 0', () {
      final p = UserLevelProgress.fromTotalXp(-50);
      expect(p.level, 1);
      expect(p.xpInLevel, 0);
    });

    test('mid level 1', () {
      final p = UserLevelProgress.fromTotalXp(400);
      expect(p.level, 1);
      expect(p.xpInLevel, 400);
      expect(p.xpRequired, 1000);
      expect(p.xpToNextLevel, 600);
    });

    test('exactly 1000 XP enters level 2', () {
      final p = UserLevelProgress.fromTotalXp(1000);
      expect(p.level, 2);
      expect(p.xpInLevel, 0);
      expect(p.xpRequired, 1000);
      expect(p.xpToNextLevel, 1000);
    });

    test('exactly 2000 XP enters level 3', () {
      final p = UserLevelProgress.fromTotalXp(2000);
      expect(p.level, 3);
      expect(p.xpInLevel, 0);
      expect(p.xpRequired, 2000);
      expect(p.xpToNextLevel, 2000);
    });

    test('mockup case: 3280 XP is level 3 at 1280/2000', () {
      final p = UserLevelProgress.fromTotalXp(3280);
      expect(p.level, 3);
      expect(p.xpInLevel, 1280);
      expect(p.xpRequired, 2000);
      expect(p.xpToNextLevel, 720);
    });

    test('level 4 uses 2000 XP threshold', () {
      final p = UserLevelProgress.fromTotalXp(4000);
      expect(p.level, 4);
      expect(p.xpInLevel, 0);
      expect(p.xpRequired, 2000);
    });

    test('high XP continues scaling', () {
      // Levels 1-2: 2000, then 3 levels of 2000 each = 8000 → start of level 6
      final p = UserLevelProgress.fromTotalXp(8000);
      expect(p.level, 6);
      expect(p.xpInLevel, 0);
      expect(p.xpRequired, 2000);
    });
  });

  group('UserLevelProgress.xpRequiredForLevel', () {
    test('levels 1 and 2 require 1000', () {
      expect(UserLevelProgress.xpRequiredForLevel(1), 1000);
      expect(UserLevelProgress.xpRequiredForLevel(2), 1000);
    });

    test('level 3+ requires 2000', () {
      expect(UserLevelProgress.xpRequiredForLevel(3), 2000);
      expect(UserLevelProgress.xpRequiredForLevel(10), 2000);
    });
  });
}
