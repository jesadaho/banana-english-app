import 'story_builder_item.dart';
import 'story_builder_match.dart';

enum StoryBuilderRoundOutcome { success, revealed }

class StoryBuilderRoundResult {
  const StoryBuilderRoundResult({
    required this.emoji,
    required this.answerEn,
    required this.outcome,
    required this.tier,
  });

  final String emoji;
  final String answerEn;
  final StoryBuilderRoundOutcome outcome;
  final StoryBuilderAnswerTier tier;

  bool get isSuccess => outcome == StoryBuilderRoundOutcome.success;

  double get scoreWeight => isSuccess ? tier.scoreWeight : 0;

  factory StoryBuilderRoundResult.fromItem(
    StoryBuilderItem item, {
    required StoryBuilderRoundOutcome outcome,
    StoryBuilderAnswerTier tier = StoryBuilderAnswerTier.perfect,
  }) {
    return StoryBuilderRoundResult(
      emoji: item.emoji,
      answerEn: item.answerEn,
      outcome: outcome,
      tier: outcome == StoryBuilderRoundOutcome.success
          ? tier
          : StoryBuilderAnswerTier.retry,
    );
  }
}

class StoryBuilderResultArgs {
  const StoryBuilderResultArgs({
    required this.poolId,
    required this.rounds,
  });

  final String poolId;
  final List<StoryBuilderRoundResult> rounds;

  int get correctCount => rounds.where((r) => r.isSuccess).length;

  int get totalCount => rounds.length;

  double get scoreSum => rounds.fold(0, (sum, r) => sum + r.scoreWeight);

  bool get isPerfect =>
      rounds.isNotEmpty &&
      rounds.every(
        (r) => r.isSuccess && r.tier != StoryBuilderAnswerTier.closeEnough,
      );
}
