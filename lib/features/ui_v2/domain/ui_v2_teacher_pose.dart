import '../../chat_room/domain/chat_character_state.dart';
import '../../chat_room/domain/tutor_turn_category.dart';

/// One scored learner answer, turned into the Teacher B reaction.
class UiV2AnswerReaction {
  const UiV2AnswerReaction({
    required this.mood,
    required this.correctStreak,
    required this.thenThumb,
  });

  final String mood;
  final int correctStreak;

  /// Second correct answer in a row: happy first, then a thumbs up.
  final bool thenThumb;
}

bool uiV2TeacherQuestion({
  required String textEn,
  String? textTh,
  required bool expectsUserSpeech,
}) {
  if (!expectsUserSpeech) return false;
  if (textEn.trim().isEmpty && (textTh == null || textTh.trim().isEmpty)) {
    return false;
  }
  return TutorTurnClassifier.classify(
        textEn,
        textTh: textTh,
        expectsUserSpeech: expectsUserSpeech,
      ) ==
      TutorTurnCategory.question;
}

/// [lastCheer] is how the last right answer was met, so two in a row differ.
UiV2AnswerReaction uiV2ReactionForTier(
  String tier,
  int previousStreak, {
  String? lastCheer,
}) {
  if (tier == 'correct') {
    final streak = previousStreak + 1;
    if (streak >= 3) {
      return UiV2AnswerReaction(
        mood: 'combo',
        correctStreak: streak,
        thenThumb: false,
      );
    }
    return UiV2AnswerReaction(
      mood: lastCheer == 'yay' ? 'thumb' : 'yay',
      correctStreak: streak,
      thenThumb: lastCheer == null && streak == 2,
    );
  }
  if (tier == 'close') {
    return const UiV2AnswerReaction(
      mood: 'thumb',
      correctStreak: 0,
      thenThumb: false,
    );
  }
  return const UiV2AnswerReaction(
    mood: 'kind',
    correctStreak: 0,
    thenThumb: false,
  );
}

/// Body pose for the chapter 1–2 classroom. Mouth sync stays separate.
String uiV2TeacherMood({
  required ChatCharacterState characterState,
  required bool openingWave,
  required bool teacherQuestion,
  required bool expectsUserSpeech,
  required String? reactionMood,
}) {
  switch (characterState) {
    case ChatCharacterState.listening:
    case ChatCharacterState.preparingMic:
      return 'listen';
    case ChatCharacterState.thinking:
      return 'think';
    case ChatCharacterState.speaking:
    case ChatCharacterState.preparingSpeech:
    case ChatCharacterState.idle:
      break;
  }

  if (reactionMood != null) return reactionMood;
  if (openingWave) return 'wave';

  final speaking = characterState == ChatCharacterState.speaking ||
      characterState == ChatCharacterState.preparingSpeech;
  if (teacherQuestion && (speaking || expectsUserSpeech)) return 'ask';
  return 'idle';
}
