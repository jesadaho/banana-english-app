/// Live Talk mini games (Draw & Guess, Who Am I?, Word Chain) — client view of the
/// server state pushed on the LiveKit topic `lt-game` (see API
/// `live-talk-games.rules.ts`). The server owns turns, timers and scores.
enum LiveTalkGameType { draw, who, chain }

enum LiveTalkGamePhase { turn, reveal, over }

LiveTalkGameType? liveTalkGameTypeFrom(Object? raw) => switch (raw) {
      'draw' => LiveTalkGameType.draw,
      'who' => LiveTalkGameType.who,
      'chain' => LiveTalkGameType.chain,
      _ => null,
    };

LiveTalkGamePhase _phaseFrom(Object? raw) => switch (raw) {
      'reveal' => LiveTalkGamePhase.reveal,
      'over' => LiveTalkGamePhase.over,
      _ => LiveTalkGamePhase.turn,
    };

int _int(Object? raw) => raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
int? _intOrNull(Object? raw) => raw is num ? raw.toInt() : null;
String _str(Object? raw) => raw is String ? raw : '';

class LiveTalkGamePlayer {
  const LiveTalkGamePlayer({
    required this.userId,
    required this.name,
    required this.score,
    required this.active,
    this.avatarId,
  });

  final String userId;
  final String name;
  final String? avatarId;
  final int score;
  final bool active;

  factory LiveTalkGamePlayer.fromJson(Map<String, dynamic> json) =>
      LiveTalkGamePlayer(
        userId: _str(json['userId']),
        name: _str(json['name']),
        avatarId: json['avatarId'] as String?,
        score: _int(json['score']),
        active: json['active'] != false,
      );
}

class LiveTalkGameAnswer {
  const LiveTalkGameAnswer({required this.en, required this.th});

  final String en;
  final String th;

  static LiveTalkGameAnswer? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final en = _str(raw['en']);
    if (en.isEmpty) return null;
    return LiveTalkGameAnswer(en: en, th: _str(raw['th']));
  }
}

class LiveTalkGameFeedItem {
  const LiveTalkGameFeedItem({
    required this.userId,
    required this.text,
    required this.correct,
    this.note,
  });

  final String userId;
  final String text;
  final bool correct;

  /// Word Chain: `used` already said, `letter` no word with the letter,
  /// `unknown` not in the word list (waits for the host).
  final String? note;
}

/// Word Chain state (`game.chain` from the API).
class LiveTalkChainState {
  const LiveTalkChainState({
    required this.round,
    required this.maxRounds,
    required this.letter,
    required this.seconds,
    required this.startSeconds,
    required this.maxHearts,
    required this.hearts,
    required this.out,
    required this.words,
    this.prevWord,
    this.prevUserId,
    this.rerolledFrom,
    this.nextSeconds,
    this.typing = true,
  });

  /// The host allowed typed answers too.
  final bool typing;

  final int round;
  final int maxRounds;

  /// The letter the current word must start with (lower case).
  final String letter;
  final String? prevWord;
  final String? prevUserId;

  /// x / q / z / y that was swapped for [letter].
  final String? rerolledFrom;
  final int startSeconds;

  /// Seconds per turn this round.
  final int seconds;

  /// Reveal before a new round: the new, shorter time (banner).
  final int? nextSeconds;
  final int maxHearts;
  final Map<String, int> hearts;

  /// Players out of hearts, in order.
  final List<String> out;
  final List<String> words;

  bool isOut(String? userId) => userId != null && out.contains(userId);
  int heartsOf(String? userId) => isOut(userId) ? 0 : (hearts[userId] ?? maxHearts);

  static LiveTalkChainState? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final hearts = raw['hearts'];
    final next = raw['nextSeconds'];
    return LiveTalkChainState(
      round: _int(raw['round']),
      maxRounds: _int(raw['maxRounds']),
      letter: _str(raw['letter']),
      prevWord: raw['prevWord'] as String?,
      prevUserId: raw['prevUserId'] as String?,
      rerolledFrom: raw['rerolledFrom'] as String?,
      startSeconds: _int(raw['startSeconds']),
      seconds: _int(raw['seconds']),
      nextSeconds: next is num ? next.toInt() : null,
      maxHearts: _int(raw['maxHearts']).clamp(1, 9),
      hearts: {
        if (hearts is Map)
          for (final e in hearts.entries) '${e.key}': _int(e.value),
      },
      out: [for (final u in raw['out'] as List? ?? const []) '$u'],
      words: [for (final w in raw['words'] as List? ?? const []) '$w'],
      typing: raw['typing'] != false,
    );
  }
}

class LiveTalkGameTurn {
  const LiveTalkGameTurn({
    required this.userId,
    required this.startedAtMs,
    required this.endsAtMs,
    required this.guessed,
    this.changeWordUntilMs,
    this.result,
    this.hintPattern,
    this.hintCategory,
    this.answer,
    this.vocab = const [],
    this.points,
    this.solvedMs,
    this.word,
    this.pendingWord,
    this.pendingUntilMs,
    this.pausedLeftMs,
  });

  /// Word Chain: the word that counted.
  final String? word;

  /// Word Chain: unknown word waiting for the host's "นับให้" (clock stopped).
  final String? pendingWord;
  final int? pendingUntilMs;

  /// Word Chain: turn time left when the clock stopped.
  final int? pausedLeftMs;

  /// Who Am I?: points the asker got and how long it took.
  final int? points;
  final int? solvedMs;

  /// Who Am I?: what a right answer is worth right now (15 / 10 / 5 by
  /// thirds of the turn, same as the API's `whoPointsAt`).
  int whoPointsAt(int nowMs) {
    const tiers = [15, 10, 5];
    final total = (endsAtMs - startedAtMs).clamp(1, 1 << 31);
    final fraction = (nowMs - startedAtMs).clamp(0, 1 << 31) / total;
    return tiers[(fraction * tiers.length).floor().clamp(0, tiers.length - 1)];
  }

  /// Draw: category words (incl. the answer) to bias Game Mic STT. Not shown.
  final List<String> vocab;

  /// Drawer (draw) or asker (who).
  final String userId;
  final int startedAtMs;
  final int endsAtMs;
  final int? changeWordUntilMs;
  final List<String> guessed;

  /// correct | timeup | skipped (set when the turn ended).
  final String? result;

  /// Draw: one entry per character, `_` = hidden letter.
  final List<String>? hintPattern;
  final String? hintCategory;

  /// Shown to everyone once the turn is over.
  final LiveTalkGameAnswer? answer;

  factory LiveTalkGameTurn.fromJson(Map<String, dynamic> json) {
    final hint = json['hint'];
    return LiveTalkGameTurn(
      userId: _str(json['userId']),
      startedAtMs: _int(json['startedAt']),
      endsAtMs: _int(json['endsAt']),
      changeWordUntilMs: _intOrNull(json['changeWordUntil']),
      guessed: [
        for (final g in json['guessed'] as List? ?? const []) '$g',
      ],
      result: json['result'] as String?,
      hintPattern: hint is Map
          ? [for (final ch in hint['pattern'] as List? ?? const []) '$ch']
          : null,
      hintCategory: hint is Map ? hint['category'] as String? : null,
      vocab: hint is Map
          ? [for (final v in hint['vocab'] as List? ?? const []) '$v']
          : const [],
      answer: LiveTalkGameAnswer.fromJson(json['answer']),
      points: _intOrNull(json['points']),
      solvedMs: _intOrNull(json['solvedMs']),
      word: json['word'] as String?,
      pendingWord: json['pending'] is Map ? (json['pending'] as Map)['word'] as String? : null,
      pendingUntilMs: json['pending'] is Map ? _intOrNull((json['pending'] as Map)['until']) : null,
      pausedLeftMs: _intOrNull(json['pausedLeftMs']),
    );
  }
}

class LiveTalkGame {
  const LiveTalkGame({
    required this.id,
    required this.type,
    required this.phase,
    required this.seq,
    required this.turnSeconds,
    required this.turnNumber,
    required this.totalTurns,
    required this.hostUserId,
    required this.players,
    required this.feed,
    required this.words,
    required this.serverNowMs,
    this.phaseEndsAtMs,
    this.turn,
    this.nextUserId,
    this.chain,
  });

  /// Word Chain only.
  final LiveTalkChainState? chain;

  final String id;
  final LiveTalkGameType type;
  final LiveTalkGamePhase phase;
  final int seq;
  final int turnSeconds;
  final int turnNumber;
  final int totalTurns;
  final String hostUserId;
  final List<LiveTalkGamePlayer> players;
  final List<LiveTalkGameFeedItem> feed;

  /// Game over: the answers of the game, in order.
  final List<LiveTalkGameAnswer> words;
  final int serverNowMs;
  final int? phaseEndsAtMs;
  final LiveTalkGameTurn? turn;

  /// Reveal: who plays next.
  final String? nextUserId;

  bool get isDraw => type == LiveTalkGameType.draw;
  bool get isChain => type == LiveTalkGameType.chain;

  LiveTalkGamePlayer? playerOf(String? userId) {
    for (final p in players) {
      if (p.userId == userId) return p;
    }
    return null;
  }

  /// Taking part (on stage when the game started, still on stage).
  bool isPlaying(String? userId) => playerOf(userId)?.active ?? false;

  static LiveTalkGame? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final type = liveTalkGameTypeFrom(json['type']);
    if (type == null) return null;
    final turn = json['turn'];
    return LiveTalkGame(
      id: _str(json['id']),
      type: type,
      phase: _phaseFrom(json['phase']),
      seq: _int(json['seq']),
      turnSeconds: _int(json['turnSeconds']),
      turnNumber: _int(json['turnNumber']),
      totalTurns: _int(json['totalTurns']),
      hostUserId: _str(json['hostUserId']),
      players: [
        for (final p in json['players'] as List? ?? const [])
          if (p is Map) LiveTalkGamePlayer.fromJson(Map<String, dynamic>.from(p)),
      ],
      feed: [
        for (final f in json['feed'] as List? ?? const [])
          if (f is Map)
            LiveTalkGameFeedItem(
              userId: _str(f['userId']),
              text: _str(f['text']),
              correct: f['correct'] == true,
              note: f['note'] as String?,
            ),
      ],
      words: [
        for (final w in json['words'] as List? ?? const [])
          if (LiveTalkGameAnswer.fromJson(w) case final a?) a,
      ],
      serverNowMs: _int(json['serverNow']),
      phaseEndsAtMs: _intOrNull(json['phaseEndsAt']),
      nextUserId: json['nextUserId'] as String?,
      chain: LiveTalkChainState.fromJson(json['chain']),
      turn: turn is Map
          ? LiveTalkGameTurn.fromJson(Map<String, dynamic>.from(turn))
          : null,
    );
  }
}

/// The word (drawer) or the asker's card (everyone else) — from
/// `GET /live-talk/rooms/:id/game/secret`, never broadcast.
class LiveTalkGameSecret {
  const LiveTalkGameSecret({required this.en, required this.th, this.category});

  final String en;
  final String th;
  final String? category;

  static LiveTalkGameSecret? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final en = _str(raw['en']);
    if (en.isEmpty) return null;
    return LiveTalkGameSecret(
      en: en,
      th: _str(raw['th']),
      category: raw['category'] as String?,
    );
  }
}

/// One drawing stroke (normalised 0..1 points, so every screen size matches).
class LiveTalkStroke {
  LiveTalkStroke({required this.id, required this.color, required this.width, List<double>? points})
      : points = points ?? [];

  final String id;
  final int color;

  /// Fraction of the board width.
  final double width;

  /// x0, y0, x1, y1, …
  final List<double> points;

  /// Eraser strokes paint the board colour.
  bool get isEraser => color == 0;
}
