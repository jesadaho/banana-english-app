class DescribeItRoundResult {
  const DescribeItRoundResult({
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

class DescribeItResultArgs {
  const DescribeItResultArgs({
    required this.poolId,
    required this.rounds,
    this.fromFoundation = false,
  });

  final String poolId;
  final List<DescribeItRoundResult> rounds;
  final bool fromFoundation;

  int get correctCount => rounds.where((r) => r.success).length;

  int get totalCount => rounds.length;
}
