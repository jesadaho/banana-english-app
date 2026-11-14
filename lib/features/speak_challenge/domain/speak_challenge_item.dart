/// Prompt style for one Speak Challenge round.
enum SpeakChallengeType {
  /// Thai (+ optional emoji) → speak English.
  thaiToEnglish,

  /// Emoji only → speak English.
  emojiToEnglish,

  /// NPC says a line → learner replies with English.
  situation,

  /// Longer Thai (+ emoji) → speak English.
  mixed,

  /// Vacation / past-story scene — emoji + sentence hint with blank.
  pastSimpleScene,
}

/// One Speak Challenge round (sentence speaking).
class SpeakChallengeItem {
  const SpeakChallengeItem({
    required this.type,
    required this.answerEn,
    this.emoji,
    this.promptTh,
    this.npcName,
    this.npcLineEn,
    this.sentenceHint,
    this.expectedVerbs,
  });

  final SpeakChallengeType type;
  final String answerEn;
  final String? emoji;
  final String? promptTh;
  final String? npcName;
  final String? npcLineEn;

  /// Blank sentence hint, e.g. `I ____ to Japan.` for [pastSimpleScene].
  final String? sentenceHint;

  /// Comma-separated base verbs learners may use (graded as past tense).
  final String? expectedVerbs;

  String get displayEmoji => (emoji ?? '').trim();
}

/// Fixed deal slots for a Speak Challenge run.
enum SpeakChallengeSlot {
  easy1,
  emoji,
  easy2,
  situation,
  mixed,
}
