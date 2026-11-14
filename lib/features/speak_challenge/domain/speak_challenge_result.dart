import 'speak_challenge_item.dart';
import 'speak_challenge_match.dart';

enum SpeakChallengeRoundOutcome { success, revealed }

class SpeakChallengeRoundResult {
  const SpeakChallengeRoundResult({
    required this.type,
    required this.answerEn,
    required this.outcome,
    required this.tier,
    this.emoji,
    this.promptTh,
  });

  final SpeakChallengeType type;
  final String answerEn;
  final SpeakChallengeRoundOutcome outcome;
  final SpeakChallengeAnswerTier tier;
  final String? emoji;
  final String? promptTh;

  bool get isSuccess => outcome == SpeakChallengeRoundOutcome.success;

  double get scoreWeight => isSuccess ? tier.scoreWeight : 0;

  factory SpeakChallengeRoundResult.fromItem(
    SpeakChallengeItem item, {
    required SpeakChallengeRoundOutcome outcome,
    SpeakChallengeAnswerTier tier = SpeakChallengeAnswerTier.perfect,
  }) {
    return SpeakChallengeRoundResult(
      type: item.type,
      answerEn: item.answerEn,
      emoji: item.emoji,
      promptTh: item.promptTh,
      outcome: outcome,
      tier: outcome == SpeakChallengeRoundOutcome.success
          ? tier
          : SpeakChallengeAnswerTier.retry,
    );
  }
}

/// Passed via go_router `extra` to the result screen.
class SpeakChallengeResultArgs {
  const SpeakChallengeResultArgs({
    required this.poolId,
    required this.rounds,
  });

  final String poolId;
  final List<SpeakChallengeRoundResult> rounds;

  int get correctCount => rounds.where((r) => r.isSuccess).length;

  int get totalCount => rounds.length;

  double get scoreSum => rounds.fold(0, (sum, r) => sum + r.scoreWeight);

  double get scoreFraction => totalCount == 0 ? 0 : scoreSum / totalCount;

  bool get isPerfect =>
      rounds.isNotEmpty &&
      rounds.every(
        (r) => r.isSuccess && r.tier != SpeakChallengeAnswerTier.closeEnough,
      );
}
