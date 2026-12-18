/// Clips tab models (API `/clips`).
library;

enum ClipMode {
  watch,
  dictation,
  shadowing;

  static ClipMode? parse(Object? raw) => switch (raw) {
        'watch' => ClipMode.watch,
        'dictation' => ClipMode.dictation,
        'shadowing' => ClipMode.shadowing,
        _ => null,
      };
}

class ClipModeProgress {
  const ClipModeProgress({
    required this.mode,
    required this.lastIdx,
    required this.done,
    required this.correct,
    required this.avgScore,
    required this.completed,
    required this.total,
  });

  final ClipMode mode;
  final int lastIdx;
  final int done;
  final int correct;
  final int avgScore;
  final bool completed;
  final int total;

  double get fraction => total == 0 ? 0 : (done / total).clamp(0, 1).toDouble();

  static ClipModeProgress? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final mode = ClipMode.parse(raw['mode']);
    if (mode == null) return null;
    int n(String k) => (raw[k] as num?)?.toInt() ?? 0;
    return ClipModeProgress(
      mode: mode,
      lastIdx: n('lastIdx'),
      done: n('done'),
      correct: n('correct'),
      avgScore: n('avgScore'),
      completed: raw['completed'] == true,
      total: n('total'),
    );
  }
}

class ClipCard {
  const ClipCard({
    required this.id,
    this.source = 'youtube',
    this.videoUrl = '',
    this.credit = '',
    this.channel,
    this.continueMode,
    required this.youtubeId,
    required this.title,
    required this.titleTh,
    required this.level,
    required this.category,
    required this.durationSec,
    required this.thumbnailUrl,
    required this.sentenceCount,
    this.progress = const [],
  });

  final String id;

  /// `youtube` | `video` (mp4) | `audio` (mp3 in [videoUrl], static cover).
  final String source;
  final String videoUrl;

  /// e.g. "Voice of America (VOA Learning English) · public domain".
  final String credit;

  /// Videos tab channel tile: bbc | voa | listening_time | banana (or null).
  final String? channel;

  /// Banana Original series (Pro / Pro Max only).
  bool get isBananaOriginal => channel == 'banana';

  /// Continue Watching rail: the mode this clip was left in.
  final ClipMode? continueMode;
  final String youtubeId;

  bool get isDirectVideo => source == 'video' && videoUrl.isNotEmpty;
  bool get isAudioOnly => source == 'audio' && videoUrl.isNotEmpty;
  final String title;
  final String titleTh;
  final String level;
  final String category;
  final int durationSec;
  final String thumbnailUrl;
  final int sentenceCount;
  final List<ClipModeProgress> progress;

  ClipModeProgress? progressFor(ClipMode mode) {
    for (final p in progress) {
      if (p.mode == mode) return p;
    }
    return null;
  }

  /// Progress for the Continue Watching bar: the mode it was left in, else
  /// the best practice progress.
  double get continueFraction {
    final m = continueMode;
    final p = m == null ? null : progressFor(m);
    return p?.fraction ?? practiceFraction;
  }

  /// Best practice progress (dictation / shadowing) for the card bar.
  double get practiceFraction {
    var best = 0.0;
    for (final p in progress) {
      if (p.mode != ClipMode.watch && p.fraction > best) best = p.fraction;
    }
    return best;
  }

  String get durationLabel {
    final m = durationSec ~/ 60;
    final s = (durationSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  factory ClipCard.fromJson(Map<String, dynamic> json) => ClipCard(
        id: json['id'] as String? ?? '',
        source: json['source'] as String? ?? 'youtube',
        videoUrl: json['videoUrl'] as String? ?? '',
        credit: json['credit'] as String? ?? '',
        channel: json['channel'] as String?,
        continueMode: ClipMode.parse(json['continueMode']),
        youtubeId: json['youtubeId'] as String? ?? '',
        title: json['title'] as String? ?? '',
        titleTh: json['titleTh'] as String? ?? '',
        level: json['level'] as String? ?? 'A2',
        category: json['category'] as String? ?? 'daily',
        durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
        thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
        sentenceCount: (json['sentenceCount'] as num?)?.toInt() ?? 0,
        progress: [
          for (final p in (json['progress'] as List?) ?? const [])
            if (ClipModeProgress.tryParse(p) case final v?) v,
        ],
      );
}

class ClipSection {
  const ClipSection({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.clips,
  });

  final String id;
  final String titleEn;
  final String titleTh;
  final List<ClipCard> clips;

  factory ClipSection.fromJson(Map<String, dynamic> json) => ClipSection(
        id: json['id'] as String? ?? '',
        titleEn: json['titleEn'] as String? ?? '',
        titleTh: json['titleTh'] as String? ?? '',
        clips: [
          for (final c in (json['clips'] as List?) ?? const [])
            if (c is Map) ClipCard.fromJson(Map<String, dynamic>.from(c)),
        ],
      );
}

class ClipChannel {
  const ClipChannel({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.count,
  });

  final String id;
  final String titleEn;
  final String titleTh;
  final int count;

  static ClipChannel? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'] as String? ?? '';
    if (id.isEmpty) return null;
    return ClipChannel(
      id: id,
      titleEn: raw['titleEn'] as String? ?? id,
      titleTh: raw['titleTh'] as String? ?? id,
      count: (raw['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ClipsHome {
  const ClipsHome({
    required this.sections,
    this.continueClip,
    this.continueMode,
    this.continueList = const [],
    this.recommended = const [],
    this.popular = const [],
    this.channels = const [],
  });

  final List<ClipSection> sections;
  final ClipCard? continueClip;
  final ClipMode? continueMode;

  /// Continue Watching rail (unfinished, latest first).
  final List<ClipCard> continueList;

  /// Recommended for You rail (unstarted clips around the learner's level).
  final List<ClipCard> recommended;

  /// Popular Now rail.
  final List<ClipCard> popular;

  /// Browse by Channel tiles.
  final List<ClipChannel> channels;

  List<ClipCard> get allClips => [for (final s in sections) ...s.clips];

  factory ClipsHome.fromJson(Map<String, dynamic> json) {
    final cont = json['continue'];
    return ClipsHome(
      sections: [
        for (final s in (json['sections'] as List?) ?? const [])
          if (s is Map) ClipSection.fromJson(Map<String, dynamic>.from(s)),
      ],
      continueClip:
          cont is Map ? ClipCard.fromJson(Map<String, dynamic>.from(cont)) : null,
      continueMode: ClipMode.parse(json['continueMode']),
      continueList: [
        for (final c in (json['continueList'] as List?) ?? const [])
          if (c is Map) ClipCard.fromJson(Map<String, dynamic>.from(c)),
      ],
      recommended: [
        for (final c in (json['recommended'] as List?) ?? const [])
          if (c is Map) ClipCard.fromJson(Map<String, dynamic>.from(c)),
      ],
      popular: [
        for (final c in (json['popular'] as List?) ?? const [])
          if (c is Map) ClipCard.fromJson(Map<String, dynamic>.from(c)),
      ],
      channels: [
        for (final c in (json['channels'] as List?) ?? const [])
          if (ClipChannel.tryParse(c) case final v?) v,
      ],
    );
  }
}

class ClipDictation {
  const ClipDictation({required this.hide, required this.distractors});

  /// Word indexes the learner rebuilds.
  final List<int> hide;

  /// Sound-alike wrong words added to the chip bank.
  final List<String> distractors;

  factory ClipDictation.fromJson(Object? raw) {
    final map = raw is Map ? raw : const {};
    return ClipDictation(
      hide: [
        for (final n in (map['hide'] as List?) ?? const [])
          if (n is num) n.toInt(),
      ],
      distractors: [
        for (final d in (map['distractors'] as List?) ?? const [])
          if (d is String && d.trim().isNotEmpty) d.trim(),
      ],
    );
  }
}

/// Phrase / pattern span Gemini picked for the watch transcript.
/// Transcript phrase/pattern highlights. Off until the API's Gemini spans
/// are fixed (word indices are often off by one and too many lines get one).
const kShowClipHighlights = false;

class ClipHighlight {
  const ClipHighlight({
    required this.start,
    required this.end,
    required this.kind,
    required this.labelTh,
  });

  /// Inclusive word index (space-split).
  final int start;

  /// Exclusive word index.
  final int end;

  /// `phrase` | `pattern`.
  final String kind;
  final String labelTh;

  bool covers(int wordIdx) => wordIdx >= start && wordIdx < end;

  bool get isPattern => kind == 'pattern';

  /// The highlighted words of [sentence], space-joined.
  String textIn(String sentence) {
    final w = sentence.trim().split(RegExp(r'\s+'));
    if (start >= w.length) return '';
    return w.sublist(start, end.clamp(start, w.length)).join(' ');
  }

  factory ClipHighlight.fromJson(Map<String, dynamic> json) => ClipHighlight(
        start: (json['start'] as num?)?.toInt() ?? 0,
        end: (json['end'] as num?)?.toInt() ?? 0,
        kind: json['kind'] as String? ?? 'phrase',
        labelTh: (json['labelTh'] as String? ?? '').trim(),
      );
}

/// One spoken word with its time in the video. From the karaoke caption.
class ClipTimedWord {
  const ClipTimedWord({
    required this.text,
    required this.startMs,
    required this.endMs,
  });

  final String text;
  final int startMs;
  final int endMs;

  static ClipTimedWord? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final text = (raw['text'] as String? ?? '').trim();
    final startMs = (raw['startMs'] as num?)?.toInt();
    final endMs = (raw['endMs'] as num?)?.toInt();
    if (text.isEmpty || startMs == null || endMs == null || endMs < startMs) {
      return null;
    }
    return ClipTimedWord(text: text, startMs: startMs, endMs: endMs);
  }
}

class ClipSentence {
  const ClipSentence({
    required this.idx,
    required this.startMs,
    required this.endMs,
    required this.text,
    required this.textTh,
    required this.dictation,
    this.highlights = const [],
    this.words = const [],
  });

  final int idx;
  final int startMs;
  final int endMs;
  final String text;
  final String textTh;
  final ClipDictation dictation;
  final List<ClipHighlight> highlights;

  /// Real per-word karaoke times. Empty when the clip only has a line range.
  final List<ClipTimedWord> words;

  /// Highlight covering word [i], if any. Returns null while
  /// [kShowClipHighlights] is off.
  ClipHighlight? highlightAt(int i) {
    if (!kShowClipHighlights) return null;
    for (final h in highlights) {
      if (h.covers(i)) return h;
    }
    return null;
  }

  Duration get start => Duration(milliseconds: startMs);
  Duration get end => Duration(milliseconds: endMs);

  factory ClipSentence.fromJson(Map<String, dynamic> json) => ClipSentence(
        idx: (json['idx'] as num?)?.toInt() ?? 0,
        startMs: (json['startMs'] as num?)?.toInt() ?? 0,
        endMs: (json['endMs'] as num?)?.toInt() ?? 0,
        text: json['text'] as String? ?? '',
        textTh: json['textTh'] as String? ?? '',
        dictation: ClipDictation.fromJson(json['dictation']),
        highlights: [
          for (final h in (json['highlights'] as List?) ?? const [])
            if (h is Map)
              ClipHighlight.fromJson(Map<String, dynamic>.from(h)),
        ],
        words: [
          for (final w in (json['words'] as List?) ?? const [])
            if (ClipTimedWord.tryParse(w) case final word?) word,
        ],
      );
}

class ClipChapter {
  const ClipChapter({
    required this.id,
    required this.label,
    required this.fromIdx,
    required this.toIdx,
  });

  final String id;
  final String label;
  final int fromIdx;
  final int toIdx;

  static ClipChapter? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'] as String? ?? '';
    if (id.isEmpty) return null;
    return ClipChapter(
      id: id,
      label: raw['label'] as String? ?? id,
      fromIdx: (raw['fromIdx'] as num?)?.toInt() ?? 0,
      toIdx: (raw['toIdx'] as num?)?.toInt() ?? 0,
    );
  }
}

/// One mini scene of a clip: a chapter plus where it starts / ends.
class ClipScene {
  const ClipScene({
    required this.index,
    required this.count,
    required this.chapter,
    required this.startMs,
    required this.endMs,
  });

  /// 0-based; shown as `index + 1` / [count].
  final int index;
  final int count;
  final ClipChapter chapter;
  final int startMs;
  final int endMs;

  bool get isLast => index == count - 1;
}

/// The scene playing at [positionMs] (the first one before it starts).
ClipScene? clipSceneAt(List<ClipScene> scenes, int positionMs) {
  if (scenes.isEmpty) return null;
  var hit = scenes.first;
  for (final s in scenes) {
    if (positionMs >= s.startMs) hit = s;
  }
  return hit;
}

/// Timed scene still for photograph-style audio clips (e.g. TOEIC EP01).
class ClipStill {
  const ClipStill({
    required this.id,
    required this.imageUrl,
    required this.fromIdx,
    required this.toIdx,
    required this.startMs,
    required this.endMs,
  });

  final String id;
  final String imageUrl;
  final int fromIdx;
  final int toIdx;
  final int startMs;
  final int endMs;

  static ClipStill? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final url = raw['imageUrl'] as String? ?? '';
    if (url.isEmpty) return null;
    return ClipStill(
      id: raw['id'] as String? ?? url,
      imageUrl: url,
      fromIdx: (raw['fromIdx'] as num?)?.toInt() ?? 0,
      toIdx: (raw['toIdx'] as num?)?.toInt() ?? 0,
      startMs: (raw['startMs'] as num?)?.toInt() ?? 0,
      endMs: (raw['endMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class ClipDetail {
  const ClipDetail({
    required this.clip,
    required this.sentences,
    this.chapters = const [],
    this.stills = const [],
  });

  final ClipCard clip;
  final List<ClipSentence> sentences;
  final List<ClipChapter> chapters;
  final List<ClipStill> stills;

  /// Index of the sentence playing at [positionMs] (or the last one before it).
  int indexAt(int positionMs) {
    var found = 0;
    for (var i = 0; i < sentences.length; i++) {
      if (sentences[i].startMs <= positionMs) found = i;
    }
    return found;
  }

  /// Mini scenes (chapters with their time spans). Empty unless the clip
  /// has 2+ chapters.
  List<ClipScene> get scenes {
    if (chapters.length < 2 || sentences.isEmpty) return const [];
    final last = sentences.length - 1;
    return [
      for (var i = 0; i < chapters.length; i++)
        ClipScene(
          index: i,
          count: chapters.length,
          chapter: chapters[i],
          startMs: sentences[chapters[i].fromIdx.clamp(0, last)].startMs,
          endMs: sentences[chapters[i].toIdx.clamp(0, last)].endMs,
        ),
    ];
  }

  /// Scene still for [positionMs], or null when the clip has none.
  ClipStill? stillAt(int positionMs) {
    if (stills.isEmpty) return null;
    ClipStill? hit;
    for (final s in stills) {
      if (positionMs >= s.startMs) hit = s;
    }
    return hit ?? stills.first;
  }

  factory ClipDetail.fromJson(Map<String, dynamic> json) => ClipDetail(
        clip: ClipCard.fromJson(Map<String, dynamic>.from(json['clip'] as Map)),
        chapters: [
          for (final c in (json['chapters'] as List?) ?? const [])
            if (ClipChapter.tryParse(c) case final v?) v,
        ],
        stills: [
          for (final s in (json['stills'] as List?) ?? const [])
            if (ClipStill.tryParse(s) case final v?) v,
        ],
        sentences: [
          for (final s in (json['sentences'] as List?) ?? const [])
            if (s is Map) ClipSentence.fromJson(Map<String, dynamic>.from(s)),
        ],
      );
}

/// Meaning of one tapped word in its clip line.
class ClipWordGloss {
  const ClipWordGloss({
    required this.word,
    required this.lemma,
    required this.pos,
    required this.th,
    this.note = '',
    this.example = '',
    this.exampleTh = '',
    this.ipa = '',
  });

  final String word;
  final String lemma;
  final String pos;
  final String th;
  final String note;
  final String example;
  final String exampleTh;
  final String ipa;

  factory ClipWordGloss.fromJson(Map<String, dynamic> j) {
    String s(String k) => (j[k] as String?)?.trim() ?? '';
    return ClipWordGloss(
      word: s('word'),
      lemma: s('lemma'),
      pos: s('pos'),
      th: s('th'),
      note: s('note'),
      example: s('example'),
      exampleTh: s('exampleTh'),
      ipa: s('ipa'),
    );
  }
}
