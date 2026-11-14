import 'explain_it_score.dart';

class ExplainItRoundResult {
  const ExplainItRoundResult({
    required this.itemId,
    required this.emoji,
    required this.exampleDescriptionEn,
    required this.score,
    required this.transcript,
  });

  final String itemId;
  final String emoji;
  final String exampleDescriptionEn;
  final ExplainItScore score;
  final String transcript;

  bool get success => score.passes;
}

class ExplainItResultArgs {
  const ExplainItResultArgs({
    required this.topicId,
    required this.rounds,
  });

  final String topicId;
  final List<ExplainItRoundResult> rounds;

  int get correctCount => rounds.where((r) => r.success).length;

  int get totalCount => rounds.length;

  int get averageScore {
    if (rounds.isEmpty) return 0;
    final sum = totalScore;
    return (sum / rounds.length).round();
  }

  int get totalScore =>
      rounds.fold<int>(0, (sum, round) => sum + round.score.total);
}
