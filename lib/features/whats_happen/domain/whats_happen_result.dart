import 'whats_happen_item.dart';
import 'whats_happen_match.dart';

enum WhatsHappenRoundOutcome { success, revealed }

class WhatsHappenRoundResult {
  const WhatsHappenRoundResult({
    required this.imageAsset,
    required this.answerEn,
    required this.outcome,
    required this.tier,
  });

  final String imageAsset;
  final String answerEn;
  final WhatsHappenRoundOutcome outcome;
  final WhatsHappenAnswerTier tier;

  bool get isSuccess => outcome == WhatsHappenRoundOutcome.success;

  double get scoreWeight => isSuccess ? tier.scoreWeight : 0;

  factory WhatsHappenRoundResult.fromItem(
    WhatsHappenItem item, {
    required WhatsHappenRoundOutcome outcome,
    WhatsHappenAnswerTier tier = WhatsHappenAnswerTier.perfect,
  }) {
    return WhatsHappenRoundResult(
      imageAsset: item.imageAsset,
      answerEn: item.answerEn,
      outcome: outcome,
      tier: outcome == WhatsHappenRoundOutcome.success
          ? tier
          : WhatsHappenAnswerTier.retry,
    );
  }
}

class WhatsHappenResultArgs {
  const WhatsHappenResultArgs({
    required this.poolId,
    required this.rounds,
  });

  final String poolId;
  final List<WhatsHappenRoundResult> rounds;

  int get correctCount => rounds.where((r) => r.isSuccess).length;

  int get totalCount => rounds.length;

  double get scoreSum => rounds.fold(0, (sum, r) => sum + r.scoreWeight);

  bool get isPerfect =>
      rounds.isNotEmpty &&
      rounds.every(
        (r) => r.isSuccess && r.tier != WhatsHappenAnswerTier.closeEnough,
      );
}
