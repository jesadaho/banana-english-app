import 'dart:math';

/// Time Hop: hear the Banana Tense Chant, then say each verb in the right
/// time zone (Every day → Yesterday / Now / Tomorrow).
enum TimeHopSlot { yesterday, now, tomorrow }

enum TimeHopSubject { i, you, he, she, we, they }

extension TimeHopSubjectX on TimeHopSubject {
  String get label => switch (this) {
        TimeHopSubject.i => 'I',
        TimeHopSubject.you => 'You',
        TimeHopSubject.he => 'He',
        TimeHopSubject.she => 'She',
        TimeHopSubject.we => 'We',
        TimeHopSubject.they => 'They',
      };

  String get be => switch (this) {
        TimeHopSubject.i => 'am',
        TimeHopSubject.he || TimeHopSubject.she => 'is',
        _ => 'are',
      };

  String get thai => switch (this) {
        TimeHopSubject.i => 'ฉัน',
        TimeHopSubject.you => 'คุณ',
        TimeHopSubject.he => 'เขา',
        TimeHopSubject.she => 'เธอ',
        TimeHopSubject.we => 'พวกเรา',
        TimeHopSubject.they => 'พวกเขา',
      };

  bool get thirdPerson =>
      this == TimeHopSubject.he || this == TimeHopSubject.she;
}

extension TimeHopSlotX on TimeHopSlot {
  String get label => switch (this) {
        TimeHopSlot.yesterday => 'YESTERDAY',
        TimeHopSlot.now => 'NOW',
        TimeHopSlot.tomorrow => 'TOMORROW',
      };

  String get labelTh => switch (this) {
        TimeHopSlot.yesterday => 'เมื่อวาน',
        TimeHopSlot.now => 'ตอนนี้',
        TimeHopSlot.tomorrow => 'พรุ่งนี้',
      };

  /// A short form cue shown after the answer.
  String ruleTh(TimeHopVerb v) => switch (this) {
        TimeHopSlot.yesterday => '${v.base} → ${v.past}',
        TimeHopSlot.now => '${v.base} → ${v.ing}',
        TimeHopSlot.tomorrow => 'will ${v.base}',
      };
}

class TimeHopVerb {
  const TimeHopVerb(this.base, this.past, this.ing, this.th,
      {this.regular = false});

  final String base;
  final String past;
  final String ing;
  final String th;
  final bool regular;

  String dailyFor(TimeHopSubject subject) {
    if (!subject.thirdPerson) return base;
    if (base.endsWith('o') ||
        base.endsWith('ch') ||
        base.endsWith('sh') ||
        base.endsWith('ss') ||
        base.endsWith('x')) {
      return '${base}es';
    }
    return '${base}s';
  }

  List<String> wordsFor(TimeHopSlot slot,
          [TimeHopSubject subject = TimeHopSubject.i]) =>
      switch (slot) {
        TimeHopSlot.yesterday => [subject.label, past],
        TimeHopSlot.now => [subject.label, subject.be, ing],
        TimeHopSlot.tomorrow => [subject.label, 'will', base],
      };

  String answerFor(TimeHopSlot slot,
          [TimeHopSubject subject = TimeHopSubject.i]) =>
      wordsFor(slot, subject).join(' ');

  /// Placeholder shown before the slot is answered.
  String hiddenFor(TimeHopSlot slot,
          [TimeHopSubject subject = TimeHopSubject.i]) =>
      switch (slot) {
        // Subject only: the learner works out am/is/are or will by themselves.
        TimeHopSlot.yesterday ||
        TimeHopSlot.now ||
        TimeHopSlot.tomorrow =>
          '${subject.label} …',
      };

  String thaiFor(TimeHopSlot slot,
          [TimeHopSubject subject = TimeHopSubject.i]) =>
      switch (slot) {
        TimeHopSlot.yesterday => 'เมื่อวาน${subject.thai}$th',
        TimeHopSlot.now => 'ตอนนี้${subject.thai}กำลัง$th',
        TimeHopSlot.tomorrow => 'พรุ่งนี้${subject.thai}จะ$th',
      };

  /// Wrong forms learners often say, used as tap choices and chip distractors.
  List<String> wrongFormsFor(TimeHopSlot slot) {
    final out = <String>{
      switch (slot) {
        TimeHopSlot.yesterday => base,
        TimeHopSlot.now => base,
        TimeHopSlot.tomorrow => past,
      },
      switch (slot) {
        TimeHopSlot.yesterday => regular ? '${base}s' : '${base}ed',
        TimeHopSlot.now => past,
        TimeHopSlot.tomorrow => ing,
      },
    };
    out.remove(_targetWord(slot));
    return out.toList();
  }

  String _targetWord(TimeHopSlot slot) => switch (slot) {
        TimeHopSlot.yesterday => past,
        TimeHopSlot.now => ing,
        TimeHopSlot.tomorrow => base,
      };

  /// The single word that decides the slot (shown in the blank).
  String targetWordFor(TimeHopSlot slot) => _targetWord(slot);

  /// Song line for this verb (Every day + Yesterday → Now → Tomorrow).
  String get songLine =>
      'Every day I $base! Yesterday I $past, tomorrow I will $base, now I\'m $ing!';
}

class TimeHopQuestion {
  const TimeHopQuestion({
    required this.verb,
    required this.subject,
    required this.slots,
    required this.fromSong,
  });

  final TimeHopVerb verb;
  final TimeHopSubject subject;

  /// The guided first turn walks all slots; later turns ask one slot.
  final List<TimeHopSlot> slots;

  /// False for the last questions: a verb that is not in the song.
  final bool fromSong;
}

/// One timed lyric cue for the Banana Tense Chant recording.
class TimeHopLyricCue {
  const TimeHopLyricCue({
    required this.startMs,
    required this.en,
    required this.th,
  });

  /// When this line starts in the recording (from video karaoke burn-in).
  final int startMs;
  final String en;
  final String th;
}

abstract final class TimeHopContent {
  static const gameId = 'game_time_hop';
  // One guided eat turn (all slots), then nine mixed prompts.
  static const questionCount = 10;

  /// Banana Tense Chant recording (Bunny). Null falls back to TTS lyrics.
  static const String? songUrl =
      'https://banana-english-cutscenes.b-cdn.net/time-hop/tense-song.mp3?v=1';

  /// Verbs in the recording, song order (eat → go → sing).
  static const songVerbs = <TimeHopVerb>[
    TimeHopVerb('eat', 'ate', 'eating', 'กิน'),
    TimeHopVerb('go', 'went', 'going', 'ไป'),
    TimeHopVerb('sing', 'sang', 'singing', 'ร้องเพลง'),
  ];

  /// Timed karaoke lines matching TenseSong.mp4 (EN + Thai).
  static const songLyrics = <TimeHopLyricCue>[
    TimeHopLyricCue(startMs: 400, en: 'Every day I eat!', th: 'ทุกวันฉันกิน'),
    TimeHopLyricCue(startMs: 2400, en: 'Yesterday I ate!', th: 'เมื่อวานฉันกิน'),
    TimeHopLyricCue(
        startMs: 4400, en: 'Tomorrow I will eat!', th: 'พรุ่งนี้ฉันจะกิน'),
    TimeHopLyricCue(
        startMs: 6400, en: "Now I'm eating!", th: 'ตอนนี้ฉันกำลังกิน'),
    TimeHopLyricCue(startMs: 8400, en: 'Every day I go!', th: 'ทุกวันฉันไป'),
    TimeHopLyricCue(startMs: 10400, en: 'Yesterday I went!', th: 'เมื่อวานฉันไป'),
    TimeHopLyricCue(
        startMs: 12400, en: 'Tomorrow I will go!', th: 'พรุ่งนี้ฉันจะไป'),
    TimeHopLyricCue(
        startMs: 14400, en: "Now I'm going!", th: 'ตอนนี้ฉันกำลังไป'),
    TimeHopLyricCue(
        startMs: 16000, en: 'Every day I sing!', th: 'ทุกวันฉันร้องเพลง'),
    TimeHopLyricCue(
        startMs: 18000, en: 'Yesterday I sang!', th: 'เมื่อวานฉันร้องเพลง'),
    TimeHopLyricCue(
        startMs: 20000,
        en: 'Tomorrow I will sing!',
        th: 'พรุ่งนี้ฉันจะร้องเพลง'),
    TimeHopLyricCue(
        startMs: 22000, en: "Now I'm singing!", th: 'ตอนนี้ฉันกำลังร้องเพลง'),
  ];

  /// Extra A1 verbs introduced after the learner has heard the song verbs.
  static const newVerbs = <TimeHopVerb>[
    TimeHopVerb('play', 'played', 'playing', 'เล่น', regular: true),
    TimeHopVerb('drink', 'drank', 'drinking', 'ดื่ม'),
    TimeHopVerb('swim', 'swam', 'swimming', 'ว่ายน้ำ'),
    TimeHopVerb('run', 'ran', 'running', 'วิ่ง'),
    TimeHopVerb('see', 'saw', 'seeing', 'เห็น'),
    TimeHopVerb('write', 'wrote', 'writing', 'เขียน'),
    TimeHopVerb('read', 'read', 'reading', 'อ่าน'),
    TimeHopVerb('sleep', 'slept', 'sleeping', 'นอน'),
    TimeHopVerb('buy', 'bought', 'buying', 'ซื้อ'),
    TimeHopVerb('cook', 'cooked', 'cooking', 'ทำอาหาร', regular: true),
    TimeHopVerb('watch', 'watched', 'watching', 'ดู', regular: true),
    TimeHopVerb('walk', 'walked', 'walking', 'เดิน', regular: true),
    TimeHopVerb('dance', 'danced', 'dancing', 'เต้น', regular: true),
  ];

  /// One guided eat turn, then nine spoken turns that become gradually harder.
  /// Every group of three covers Yesterday, Now, and Tomorrow once.
  static List<TimeHopQuestion> deal([Random? random]) {
    final rng = random ?? Random();
    final out = <TimeHopQuestion>[
      TimeHopQuestion(
        verb: songVerbs.first,
        subject: TimeHopSubject.i,
        slots: TimeHopSlot.values,
        fromSong: true,
      ),
    ];
    final song = [...songVerbs.skip(1)]..shuffle(rng);
    final familiar = [...newVerbs.where((verb) => verb.regular)]..shuffle(rng);
    // "read" has the same spelling in present and past; STT cannot tell
    // which tense the learner spoke, so leave it out of voice-only turns.
    final stretch = [
      ...newVerbs.where((verb) => !verb.regular && verb.base != 'read')
    ]..shuffle(rng);
    // Need questionCount - 1 verbs after the guided first turn.
    final verbs = [
      ...song,
      ...familiar.take(4),
      ...stretch.take(questionCount - 1 - song.length - 4),
    ];
    final slotGroups = [
      for (var i = 0; i < 3; i++) [...TimeHopSlot.values]..shuffle(rng),
    ];
    final subjects = <TimeHopSubject>[
      TimeHopSubject.i,
      TimeHopSubject.you,
      TimeHopSubject.i,
      TimeHopSubject.he,
      TimeHopSubject.she,
      TimeHopSubject.we,
      TimeHopSubject.he,
      TimeHopSubject.they,
      TimeHopSubject.you,
    ];
    for (var i = 0; i < questionCount - 1; i++) {
      out.add(TimeHopQuestion(
        verb: verbs[i],
        subject: subjects[i],
        slots: [slotGroups[i ~/ 3][i % 3]],
        fromSong: i < song.length,
      ));
    }
    return out;
  }

  /// Spoken answer check. Accepts "I went" / "went" / "Yesterday I went",
  /// "I am going" / "I'm going", "I will go" / "I'll go".
  static bool matches(String transcript, TimeHopVerb verb, TimeHopSlot slot,
      [TimeHopSubject subject = TimeHopSubject.i]) {
    final normalized = normalize(transcript);
    final words = normalized.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return false;
    final expected = normalize(verb.answerFor(slot, subject));
    if (normalized == expected || normalized.endsWith(' $expected')) {
      return true;
    }
    // The blank follows the subject, so the answer without it is fine too:
    // "went", "am going", "will go". A bare "going" / "go" is not enough for
    // Now / Tomorrow: the helper word is what this game asks for.
    final predicate = normalize(verb.wordsFor(slot, subject).skip(1).join(' '));
    return normalized == predicate;
  }

  static String normalize(String text) {
    var s = text.toLowerCase().replaceAll('’', "'");
    s = s
        .replaceAll("i'm", 'i am')
        .replaceAllMapped(RegExp(r"\b(i|you|he|she|we|they)'ll\b"),
            (m) => '${m[1]} will')
        .replaceAll("you're", 'you are')
        .replaceAll("he's", 'he is')
        .replaceAll("she's", 'she is')
        .replaceAll("we're", 'we are')
        .replaceAll("they're", 'they are')
        .replaceAll("won't", 'will not');
    return s
        .replaceAll(RegExp(r"[^a-z' ]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Words that bias speech-to-text for this game.
  static List<String> expectedWords(TimeHopVerb verb,
          [TimeHopSubject subject = TimeHopSubject.i]) =>
      [
        'yesterday',
        'now',
        'tomorrow',
        'will',
        subject.label,
        subject.be,
        verb.base,
        verb.dailyFor(subject),
        verb.past,
        verb.ing,
      ];
}
