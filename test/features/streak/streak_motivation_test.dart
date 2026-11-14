import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/streak/domain/streak_motivation.dart';
import 'package:flutter_test/flutter_test.dart';

const _balances = RewardBalances(bananas: 0, xp: 0, seeds: 0);

SessionRewardSummary _rewards({
  int streakDays = 1,
  int previousStreakDays = 0,
  bool? streakIncreased,
}) {
  return SessionRewardSummary(
    xpEarned: 10,
    seedsEarned: 1,
    ratingLabel: 'Speak Today',
    streakDays: streakDays,
    previousStreakDays: previousStreakDays,
    balances: _balances,
    isDailyMission: false,
    streakIncreased: streakIncreased,
  );
}

void main() {
  group('shouldShowStreakScreen', () {
    test('returns false for null rewards', () {
      expect(shouldShowStreakScreen(null), isFalse);
    });

    test('prefers streakIncreased from API', () {
      expect(
        shouldShowStreakScreen(
          _rewards(streakDays: 3, previousStreakDays: 3, streakIncreased: true),
        ),
        isTrue,
      );
      expect(
        shouldShowStreakScreen(
          _rewards(
              streakDays: 4, previousStreakDays: 3, streakIncreased: false),
        ),
        isFalse,
      );
    });

    test('shows when streak continues on a new day', () {
      expect(
          shouldShowStreakScreen(
              _rewards(streakDays: 3, previousStreakDays: 2)),
          isTrue);
    });

    test('shows when streak resets to day 1 after a gap', () {
      expect(
          shouldShowStreakScreen(
              _rewards(streakDays: 1, previousStreakDays: 5)),
          isTrue);
    });

    test('hides when streak unchanged for the day', () {
      expect(
          shouldShowStreakScreen(
              _rewards(streakDays: 4, previousStreakDays: 4)),
          isFalse);
    });
  });
}
