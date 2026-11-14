import 'word_choice_item.dart';
import 'word_choice_match.dart';

enum WordChoiceRoundOutcome { success, revealed }

class WordChoiceRoundResult {
  const WordChoiceRoundResult({
    required this.answerSentence,
    required this.emoji,
    required this.correctLabel,
    required this.outcome,
    this.tier = WordChoiceAnswerTier.perfect,
  });

  final String answerSentence;
  final String emoji;
  final String correctLabel;
  final WordChoiceRoundOutcome outcome;
  final WordChoiceAnswerTier tier;

  bool get isSuccess => outcome == WordChoiceRoundOutcome.success;

  bool get isPerfectTier => isSuccess && tier == WordChoiceAnswerTier.perfect;

  factory WordChoiceRoundResult.fromItem(
    WordChoiceItem item, {
    required WordChoiceRoundOutcome outcome,
    WordChoiceAnswerTier tier = WordChoiceAnswerTier.perfect,
  }) {
    return WordChoiceRoundResult(
      answerSentence: item.answerSentence,
      emoji: item.resultEmoji,
      correctLabel: item.correctOption.label,
      outcome: outcome,
      tier: outcome == WordChoiceRoundOutcome.success
          ? tier
          : WordChoiceAnswerTier.miss,
    );
  }
}

class WordChoiceResultArgs {
  const WordChoiceResultArgs({
    required this.poolId,
    required this.rounds,
  });

  final String poolId;
  final List<WordChoiceRoundResult> rounds;

  int get totalCount => rounds.length;

  int get successCount => rounds.where((r) => r.isSuccess).length;

  int get perfectCount => rounds.where((r) => r.isPerfectTier).length;

  double get scoreSum => successCount.toDouble();

  bool get isPerfect =>
      rounds.isNotEmpty && rounds.every((r) => r.isPerfectTier);
}
