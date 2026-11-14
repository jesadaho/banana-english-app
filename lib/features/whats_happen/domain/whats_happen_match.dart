import '../../speak_challenge/domain/speak_challenge_match.dart';

export '../../speak_challenge/domain/speak_challenge_match.dart';

typedef WhatsHappenAnswerTier = SpeakChallengeAnswerTier;

extension WhatsHappenAnswerTierX on WhatsHappenAnswerTier {
  static WhatsHappenAnswerTier fromApi(String? apiTier) =>
      speakChallengeTierFromApi(apiTier);
}

/// Grade whether the learner's line describes what happened in the pictures.
WhatsHappenAnswerTier evaluateWhatsHappenAnswer(
  String transcript,
  String targetEn, {
  List<String> alternateAnswers = const [],
}) {
  for (final candidate in [targetEn, ...alternateAnswers]) {
    final tier = evaluateSpeakChallengeAnswer(
      transcript,
      candidate,
      promptEn: WhatsHappenPoolsPrompt.promptEn,
      promptTh:
          'Past tense sentence describing what happened between the first and last picture.',
      requirePastTense: true,
    );
    if (tier.passes) return tier;
  }

  return WhatsHappenAnswerTier.retry;
}

/// Avoid circular import from pools in match grading.
abstract final class WhatsHappenPoolsPrompt {
  static const promptEn = "What's happen?";
}
