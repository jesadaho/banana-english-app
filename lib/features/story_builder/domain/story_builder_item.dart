/// One Story Builder round — emoji set → spoken past-tense sentence.
class StoryBuilderItem {
  const StoryBuilderItem({
    required this.emoji,
    required this.answerEn,
    required this.difficulty,
    this.storyTitle,
    this.sampleHint,
    this.isFreeStory = false,
  });

  /// Emoji scene or picture sequence, e.g. `🎒 → 🏫 → 😱`.
  final String emoji;

  /// Reference sentence the learner should convey.
  final String answerEn;

  /// 1 = easiest … 15 = hardest (deal sorts ascending).
  final int difficulty;

  /// Optional story label, e.g. `Forgot My Bag`.
  final String? storyTitle;

  /// Optional sample blank hint (shown on round 1 only when set).
  final String? sampleHint;

  /// When true, any past-tense story fitting the pictures is accepted.
  final bool isFreeStory;

  bool get hasArrowSequence => emoji.contains('→');
}

/// Shown on the first round of a Story Builder run.
const storyBuilderFirstRoundSampleHint = 'I ___ a birthday party.';
