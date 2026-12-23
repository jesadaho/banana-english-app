class DescribeItRoundResult {
  const DescribeItRoundResult({
    required this.itemId,
    required this.promptTh,
    required this.answerEn,
    required this.success,
    this.assisted = false,
  });

  final String itemId;
  final String promptTh;
  final String answerEn;
  final bool success;

  /// A hint was on screen for this answer (word bank, letter hint, or the
  /// full frame on a missed item's second try).
  final bool assisted;
}

class DescribeItResultArgs {
  const DescribeItResultArgs({
    required this.poolId,
    required this.rounds,
    this.fromFoundation = false,
    this.elapsedSec,
  });

  final String poolId;
  final List<DescribeItRoundResult> rounds;
  final bool fromFoundation;

  /// Seconds from the first picture to the end, for the v2 result.
  final int? elapsedSec;

  int get correctCount => rounds.where((r) => r.success).length;

  int get totalCount => rounds.length;

  /// Answers given with a hint on screen (sent as `hintsUsed`).
  int get hintsUsed => rounds.where((r) => r.assisted).length;
}
