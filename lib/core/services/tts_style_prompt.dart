/// Shared speaking-style prompts for Gemini / Cloud TTS.
///
/// Keep the FE default to one or two short sentences. Gemini TTS re-reads the
/// whole utterance when the style prompt carries extra rules or examples: a
/// prompt with digit-reading rules turned a 5-second Thai line into ~60
/// seconds of repeated speech. Digits never reach the engine as digits
/// anyway — `TtsDigitExpander` spells them out before synthesis.
///
/// Lesson-specific reading rules (e.g. numbers) come from the API as
/// `ttsInstruction` and are passed through as the Cloud TTS prompt.
/// If the API omits it, [orDefault] uses [teacherB].
abstract final class TtsStylePrompt {
  /// Default Teacher B style.
  static const teacherB =
      'Speak warmly and naturally as Teacher B, a friendly English teacher '
      'for Thai learners.';

  /// English-mode lesson tutor (T. John).
  static const teacherJohn =
      'Speak clearly and warmly as Teacher John, a friendly native English '
      'teacher. Sound natural and encouraging.';

  /// English-mode lesson tutor (T. Minnie). Younger than Aoede's café-coach tone.
  static const teacherMinnie =
      'Speak as Teacher Minnie, a young English teacher in her early twenties. '
      'Use a light, bright, slightly higher voice. Warm and encouraging.';

  /// Adventure A2 tutor (T. Nina).
  static const teacherNina =
      'Speak clearly and energetically as Teacher Nina, a friendly adventure '
      'English teacher. Sound bright, warm, and encouraging.';

  /// May is written as a teen, but her spoken voice should sound about 10–11.
  static const may =
      'Speak as May, a cheerful girl about 10 or 11 years old. '
      'Use a lighter, higher voice than a teenager. Clear and friendly.';

  /// Max should sound like a child, not a teen or adult classmate.
  static const max =
      'Speak as Max, a cheerful boy about 10 to 13 years old. '
      'Use a lighter, higher voice than a teenager. Clear and friendly.';

  /// Roleplay NPC — not Teacher B.
  static String roleplayNpc(String name) {
    final who = name.trim().isEmpty ? 'a friendly store clerk' : name.trim();
    return 'Speak naturally as $who in this English roleplay. '
        'Sound warm, casual, and clear like a real person at work — '
        'not like a teacher.';
  }

  /// Falls back to [teacherB] for an empty prompt.
  static String orDefault(String? prompt) {
    final trimmed = prompt?.trim() ?? '';
    return trimmed.isEmpty ? teacherB : trimmed;
  }
}
