/// One What's happen? round — 3-panel cartoon → spoken past-tense sentence.
class WhatsHappenItem {
  const WhatsHappenItem({
    required this.imageAsset,
    required this.answerEn,
    required this.difficulty,
    this.sampleHint,
    this.alternateAnswers = const [],
  });

  /// Asset path for the 3-panel cartoon strip.
  final String imageAsset;

  /// Reference sentence the learner should say.
  final String answerEn;

  /// 1 = easiest … 5 = hardest (deal sorts ascending).
  final int difficulty;

  /// Optional blank hint (shown on round 1 only when set).
  final String? sampleHint;

  /// Other acceptable answers for local grading.
  final List<String> alternateAnswers;
}
