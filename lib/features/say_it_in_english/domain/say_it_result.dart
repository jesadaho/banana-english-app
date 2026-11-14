class SayItRoundResult {
  const SayItRoundResult({
    required this.itemId,
    required this.promptTh,
    required this.answerEn,
    required this.success,
  });

  final String itemId;
  final String promptTh;
  final String answerEn;
  final bool success;
}

class SayItResultArgs {
  const SayItResultArgs({
    required this.topicId,
    required this.rounds,
    this.discoveredBefore,
    this.poolSize,
  });

  /// Known pool size when the round dealt the whole pool (Adventure A2).
  final int? poolSize;

  final String topicId;
  final List<SayItRoundResult> rounds;

  /// Discovered count when the round started, for the before → after count-up.
  final int? discoveredBefore;

  int get correctCount => rounds.where((r) => r.success).length;

  int get totalCount => rounds.length;
}
