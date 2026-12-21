class SayItRoundResult {
  const SayItRoundResult({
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

class SayItResultArgs {
  const SayItResultArgs({
    required this.topicId,
    required this.rounds,
    this.discoveredBefore,
    this.poolSize,
    this.elapsedSec,
  });

  /// Seconds from the first item to the end, for the v2 result.
  final int? elapsedSec;

  /// Known pool size when the round dealt the whole pool (Adventure A2).
  final int? poolSize;

  final String topicId;
  final List<SayItRoundResult> rounds;

  /// Discovered count when the round started, for the before → after count-up.
  final int? discoveredBefore;

  int get correctCount => rounds.where((r) => r.success).length;

  int get totalCount => rounds.length;

  /// Answers given with a hint on screen (sent as `hintsUsed`).
  int get hintsUsed => rounds.where((r) => r.assisted).length;
}
