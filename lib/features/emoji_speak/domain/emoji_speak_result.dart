import '../domain/emoji_speak_pools.dart';

enum EmojiSpeakRoundOutcome { success, revealed }

class EmojiSpeakRoundResult {
  const EmojiSpeakRoundResult({
    required this.emoji,
    required this.answer,
    required this.meaningTh,
    required this.outcome,
  });

  final String emoji;
  final String answer;
  final String meaningTh;
  final EmojiSpeakRoundOutcome outcome;

  bool get isSuccess => outcome == EmojiSpeakRoundOutcome.success;

  factory EmojiSpeakRoundResult.fromItem(
    EmojiSpeakItem item, {
    required EmojiSpeakRoundOutcome outcome,
  }) {
    return EmojiSpeakRoundResult(
      emoji: item.emoji,
      answer: item.answer,
      meaningTh: item.meaningTh,
      outcome: outcome,
    );
  }
}

/// Passed via go_router `extra` to the result screen.
class EmojiSpeakResultArgs {
  const EmojiSpeakResultArgs({
    required this.poolId,
    required this.rounds,
    this.fromWorldMap = false,
    this.skipRewards = false,
    this.replayRoute,
    this.elapsedSec,
  });

  /// Seconds from the first word to the end, for the v2 result.
  final int? elapsedSec;

  final String poolId;
  final List<EmojiSpeakRoundResult> rounds;

  /// Opened from Games → Emoji Speak world map (not Learn path).
  final bool fromWorldMap;

  /// Demo / uncatalogued packs should not claim mini-game rewards.
  final bool skipRewards;

  /// Override Play Again destination (e.g. New Words).
  final String? replayRoute;

  int get correctCount => rounds.where((r) => r.isSuccess).length;

  int get totalCount => rounds.length;

  bool get isPerfect => rounds.isNotEmpty && correctCount == rounds.length;
}
