import 'package:banana_english/features/minigames/presentation/minigame_result_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MinigameResultTier tier(int correct, int total, {bool perfect = false}) =>
      MinigameResultTier.of(
        correct: correct,
        total: total,
        forcePerfect: perfect,
      );

  test('no misses is Perfect', () {
    expect(tier(5, 5), MinigameResultTier.perfect);
  });

  test('one miss is Great Job', () {
    expect(tier(4, 5), MinigameResultTier.greatJob);
  });

  test('two or more misses is Complete', () {
    expect(tier(3, 5), MinigameResultTier.complete);
    expect(tier(0, 5), MinigameResultTier.complete);
  });

  test('empty round is Complete unless perfect is persisted', () {
    expect(tier(0, 0), MinigameResultTier.complete);
    expect(tier(0, 0, perfect: true), MinigameResultTier.perfect);
  });
}
