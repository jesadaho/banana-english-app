import '../../../domain/entities/entities.dart';
import '../../speak_challenge/domain/speak_challenge_match.dart';

export '../../../domain/entities/entities.dart'
    show DailySpeakSentence, DailySpeakToday;

class DailySpeakResultArgs {
  const DailySpeakResultArgs({
    required this.sentence,
    required this.transcript,
    required this.tier,
    this.aiFeedback,
  });

  final DailySpeakSentence sentence;
  final String transcript;
  final SpeakChallengeAnswerTier tier;
  final String? aiFeedback;

  bool get soundsNatural =>
      tier == SpeakChallengeAnswerTier.perfect ||
      tier == SpeakChallengeAnswerTier.alsoCorrect;
}
