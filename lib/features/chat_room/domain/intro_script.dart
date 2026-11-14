import '../../../domain/entities/entities.dart';

/// Final onboard line after the name turn.
enum IntroTurn3Case { named, fallback, silent }

class TimedCaption {
  const TimedCaption({
    required this.text,
    required this.startMs,
    required this.durationMs,
  });

  final String text;
  final int startMs;
  final int durationMs;
}

/// Fixed onboarding script for topic `intro` (Introduction Session).
///
/// Flow: Warm-up Hello → ask name → complete (named / fallback / silent).
abstract final class IntroScript {
  static const topicId = 'intro';

  static const turn1OpeningCaptions = <TimedCaption>[
    TimedCaption(
      text: 'ยินดีต้อนรับสู่ Banana English ครับ',
      startMs: 0,
      durationMs: 2800,
    ),
    TimedCaption(
      text: 'ผม "ครูพี่บี" กล้วยหอมที่จะช่วยให้คุณพูดภาษาอังกฤษได้อย่างมั่นใจ',
      startMs: 2800,
      durationMs: 5200,
    ),
    TimedCaption(
      text: 'ไม่ต้องกลัวพูดผิดนะครับ คุยกับผมสบายๆ เหมือนเพื่อนกัน',
      startMs: 8000,
      durationMs: 4200,
    ),
    TimedCaption(
      text: 'มาลองเริ่มคำแรกกันเลย... พูดตามผมนะ',
      startMs: 12200,
      durationMs: 3200,
    ),
    TimedCaption(
      text: 'Hello!',
      startMs: 15400,
      durationMs: 1900,
    ),
  ];

  static const turn1Opening = ChatTurn(
    speaker: ChatSpeaker.ai,
    textEn: 'ยินดีต้อนรับสู่ Banana English ครับ! 🍌 ผม "ครูพี่บี" '
        'กล้วยหอมที่จะช่วยให้คุณพูดภาษาอังกฤษได้อย่างมั่นใจ '
        'ไม่ต้องกลัวพูดผิดนะครับ คุยกับผมสบายๆ เหมือนเพื่อนกัน '
        'มาลองเริ่มคำแรกกันเลย... พูดตามผมนะ... Hello! 👋',
    textTh:
        'ยินดีต้อนรับ! ผมครูพี่บี กล้วยหอมที่จะช่วยให้คุณพูดอังกฤษได้อย่างมั่นใจ '
        'คุยสบายๆ เหมือนเพื่อนกัน ลองพูดตามผมนะครับ Hello!',
  );

  static const turn2TextEn = 'เยี่ยมมากครับ! สำเนียงฟังดูดีเลย... '
      'บอกชื่อคุณสั้นๆ ให้ผมรู้จักหน่อยครับ... What is your name?';

  static const turn2TextTh = 'เยี่ยมมากครับ! บอกชื่อสั้นๆ ให้ผมรู้จักหน่อยครับ';

  static const turn2 = ChatTurn(
    speaker: ChatSpeaker.ai,
    textEn: turn2TextEn,
    textTh: turn2TextTh,
  );

  static const turn3FallbackTextEn =
      'ยินดีที่ได้รู้จักนะครับ! เรื่องชื่อไว้บอกผมทีหลังก็ได้ สบายๆ ครับ... '
      'ก้าวแรกสำเร็จแล้ว พร้อมเปลี่ยนภาษาอังกฤษให้เป็นเรื่องกล้วยๆ แล้ว '
      'ไปลุยกันเลย!';

  static const turn3FallbackTextTh =
      'ยินดีที่ได้รู้จักครับ! บอกชื่อทีหลังก็ได้ ก้าวแรกสำเร็จแล้ว ไปลุยกันเลย!';

  static const turn3SilentTextEn =
      'ไม่เป็นไรเลยครับ แค่คุณเปิดใจลองกดเข้ามาฟังผมในวันนี้ '
      'That is already a great first step! '
      'การฝึกภาษาอังกฤษมันเริ่มจากจุดนี้แหละครับ Nice and easy! '
      'ไปลุยกันเลยครับผม';

  static const turn3SilentTextTh =
      'ไม่เป็นไรครับ แค่ลองมาคุยก็ถือว่ายอดเยี่ยมแล้ว! ไปลุยกันเลย!';

  static bool isIntroTopic(String topicId) => topicId == IntroScript.topicId;

  static List<TimedCaption>? timedCaptionsForTurnText(String textEn) {
    final trimmed = textEn.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed == turn1Opening.textEn) return turn1OpeningCaptions;
    return null;
  }

  static String turn3NamedTextEn(String userName) =>
      'ยินดีที่ได้รู้จักครับคุณ $userName! '
      'ก้าวแรกสำเร็จแล้ว พร้อมเปลี่ยนภาษาอังกฤษให้เป็นเรื่องกล้วยๆ แล้ว '
      'ไปลุยกันเลย!';

  static String turn3NamedTextTh(String userName) =>
      'ยินดีที่ได้รู้จักครับคุณ$userName! ก้าวแรกสำเร็จแล้ว ไปลุยกันเลย!';

  static bool matchesHello(String userText) {
    final text = userText.trim();
    if (text.isEmpty) return false;
    final lower = text.toLowerCase();
    if (RegExp(r'\b(hello|hi|hey)\b').hasMatch(lower)) return true;
    if (lower.contains('สวัสดี') || lower.contains('หวัดดี')) return true;
    return false;
  }

  /// Soft Whisper bias for the name turn — no example names (they leak).
  /// Thai or English: learners often answer with ชื่อ / สวัสดี.
  static const nameTurnSttPrompt =
      'Thai learner answering "What is your name?" in Thai or English.';

  static String? extractUserName(String userText) {
    var text = _normalizeNameTranscript(userText);
    if (text.length < 2) return null;

    final lower = text.toLowerCase();
    if (RegExp(r'^(hi|hello|hey|สวัสดี|หวัดดี)[\s!.?,]*$').hasMatch(lower)) {
      return null;
    }

    final introPattern = RegExp(
      r"(?:my name is|i'?m|i am|call me|name'?s|this is)\s+(.+)$",
      caseSensitive: false,
    );
    final introMatch = introPattern.firstMatch(text);
    if (introMatch != null) {
      final name = _sanitizeName(introMatch.group(1)!);
      if (_isValidName(name)) return name;
    }

    // Thai: "ชื่อ Jim" / "ผมชื่อ Jim"
    final thaiNamePattern = RegExp(r'(?:ผม|ฉัน|ดิฉัน)?\s*ชื่อ\s+(.+)$');
    final thaiMatch = thaiNamePattern.firstMatch(text);
    if (thaiMatch != null) {
      final name = _sanitizeName(thaiMatch.group(1)!);
      if (_isValidName(name)) return name;
    }

    final plainPattern = RegExp(
      r"^([a-zA-Z][\w'-]*(?:\s+[a-zA-Z][\w'-]*){0,3})$",
    );
    final plainMatch = plainPattern.firstMatch(text);
    if (plainMatch != null) {
      final name = _sanitizeName(plainMatch.group(1)!);
      if (_isValidName(name)) return name;
    }

    return null;
  }

  /// Strip quotes / trailing punctuation Whisper often adds around short names.
  static String _normalizeNameTranscript(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return text;
    // Smart quotes + straight quotes on either end.
    text = text.replaceAll(RegExp('[“”"]'), '');
    text = text.replaceAll(RegExp(r"[.!?,…]+$"), '').trim();
    return text;
  }

  static bool _isValidName(String name) => name.trim().length >= 2;

  static String _sanitizeName(String raw) {
    final cleaned = _normalizeNameTranscript(raw);
    final words = cleaned
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty && RegExp(r'^[a-zA-Z]').hasMatch(word))
        .take(4);
    return words.join(' ');
  }

  static ChatTurn getTurn2Script([String? userText]) => turn2;

  /// [afterMicAttempt] — user pressed the mic; empty STT should not use the
  /// "silent timeout" line (reserved for [_advanceIntroTurn3Silent]).
  static IntroTurn3Case classifyTurn3Case(
    String userText, {
    bool afterMicAttempt = false,
  }) {
    final text = userText.trim();
    if (text.isEmpty || text.length < 2) {
      return afterMicAttempt ? IntroTurn3Case.fallback : IntroTurn3Case.silent;
    }
    if (extractUserName(text) != null) return IntroTurn3Case.named;
    return IntroTurn3Case.fallback;
  }

  static ChatTurn getTurn3Script(
    String userText, {
    bool afterMicAttempt = false,
  }) {
    final turnCase = classifyTurn3Case(
      userText,
      afterMicAttempt: afterMicAttempt,
    );
    final userName = extractUserName(userText);
    return getTurn3ScriptForCase(turnCase, userName: userName);
  }

  static ChatTurn getTurn3ScriptForCase(
    IntroTurn3Case turnCase, {
    String? userName,
  }) {
    return switch (turnCase) {
      IntroTurn3Case.named => ChatTurn(
          speaker: ChatSpeaker.ai,
          textEn: turn3NamedTextEn(userName ?? 'Newbie'),
          textTh: turn3NamedTextTh(userName ?? 'Newbie'),
        ),
      IntroTurn3Case.fallback => const ChatTurn(
          speaker: ChatSpeaker.ai,
          textEn: turn3FallbackTextEn,
          textTh: turn3FallbackTextTh,
        ),
      IntroTurn3Case.silent => const ChatTurn(
          speaker: ChatSpeaker.ai,
          textEn: turn3SilentTextEn,
          textTh: turn3SilentTextTh,
        ),
    };
  }
}
