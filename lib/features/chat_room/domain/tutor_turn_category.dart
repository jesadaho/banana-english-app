/// Heuristic categories for lesson tutor turns (debug / stall detection).
///
/// Maps to the product rule:
/// 1. Ask to repeat
/// 2. Ask a question
/// 3. Move to the next teaching step (with a learner action)
/// Plus [listen] for turns the learner only listens to, and [explainOnly]
/// when the turn stalls after explanation.
enum TutorTurnCategory {
  repeat,
  question,
  nextStep,
  listen,
  explainOnly,
  complete,
}

extension TutorTurnCategoryLabel on TutorTurnCategory {
  String get debugCode => switch (this) {
        TutorTurnCategory.repeat => '1.repeat',
        TutorTurnCategory.question => '2.question',
        TutorTurnCategory.nextStep => '3.next_step',
        TutorTurnCategory.listen => '4.listen',
        TutorTurnCategory.explainOnly => 'STALL.explain_only',
        TutorTurnCategory.complete => 'complete',
      };

  String get debugLabel => switch (this) {
        TutorTurnCategory.repeat => '1 Repeat — ให้พูดตาม',
        TutorTurnCategory.question => '2 Question — ถามผู้เรียน',
        TutorTurnCategory.nextStep => '3 Next step — ไปขั้นถัดไป',
        TutorTurnCategory.listen => '4 Listen — ฟังแล้วแตะไปต่อ',
        TutorTurnCategory.explainOnly => 'STALL — จบแค่ explain',
        TutorTurnCategory.complete => 'Complete — จบบท',
      };

  /// Snake_case step id for lesson analytics (`lesson_step_completed` / `lesson_retry`).
  String get analyticsStep => switch (this) {
        TutorTurnCategory.repeat => 'repeat',
        TutorTurnCategory.question => 'question',
        TutorTurnCategory.nextStep => 'next_step',
        TutorTurnCategory.listen => 'listen',
        TutorTurnCategory.explainOnly => 'explain_only',
        TutorTurnCategory.complete => 'complete',
      };
}

abstract final class TutorTurnClassifier {
  static final _repeatCue = RegExp(
    r'(พูดตาม|ลองพูด|พูดอีก|ตามผม|ตามครู|repeat|say\s+(it\s+)?(after|with)|ลองออกเสียง)',
    caseSensitive: false,
  );

  static final _questionCue = RegExp(
    r'(\?|ไหม|มั้ย|หรือ|ใช่ไหม|อะไรดี|อะไรนะ|เรียกว่าอะไร|อะไรครับ|อะไรคะ|which|or\s+(hello|hi)|คุณจะใช้|เติมคำ|พูดออกมา|ช่วยเติม)',
    caseSensitive: false,
  );

  static final _nextStepCue = RegExp(
    r'(งั้น|ต่อไป|คราวนี้|ขั้นถัด|ไปต่อ|ต่อไปกัน|next|now\s+(let|try|we)|มาลอง|มาฝึก)',
    caseSensitive: false,
  );

  /// Soft retry after a miss — not the normal first "พูดตาม" prompt.
  static final _retryCue = RegExp(
    r'(อีกครั้ง|ลองใหม่|พูดใหม่|พูดอีกรอบ|one\s+more\s+time|try\s+again|once\s+more)',
    caseSensitive: false,
  );

  static TutorTurnCategory classify(
    String textEn, {
    String? textTh,
    bool isLessonComplete = false,
    bool expectsUserSpeech = true,
    bool hasEmojiChoice = false,
    bool hasGuidedSpeaking = false,
  }) {
    if (isLessonComplete) return TutorTurnCategory.complete;

    // The Continue button is the learner action, so no speaking cue is missing.
    if (!expectsUserSpeech) return TutorTurnCategory.listen;

    // Emoji Choice / Guided Speaking scaffolds always mean "speak" — not a stall,
    // even when the coach line is Thai-only / missing Latin question marks.
    if (hasEmojiChoice || hasGuidedSpeaking) {
      return TutorTurnCategory.question;
    }

    final text = '$textEn\n${textTh ?? ''}'.trim();
    if (text.isEmpty) return TutorTurnCategory.explainOnly;

    final hasRepeat = _repeatCue.hasMatch(text);
    final hasQuestion = _questionCue.hasMatch(text);
    final hasNext = _nextStepCue.hasMatch(text);

    // Prefer concrete learner actions over vague "next step" wording.
    if (hasRepeat) return TutorTurnCategory.repeat;
    if (hasQuestion) return TutorTurnCategory.question;
    if (hasNext) return TutorTurnCategory.nextStep;

    return TutorTurnCategory.explainOnly;
  }

  static bool looksLikeRetry(String textEn) => _retryCue.hasMatch(textEn);
}
