/// Live Talk mini games (Draw & Guess, Who Am I?) — client view of the
/// server state pushed on the LiveKit topic `lt-game` (see API
/// `live-talk-games.rules.ts`). The server owns turns, timers and scores.
enum LiveTalkGameType { draw, who }

enum LiveTalkGamePhase { turn, reveal, over }

LiveTalkGameType? liveTalkGameTypeFrom(Object? raw) => switch (raw) {
      'draw' => LiveTalkGameType.draw,
      'who' => LiveTalkGameType.who,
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
  });

  final String userId;
  final String text;
  final bool correct;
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
  });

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
  });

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
            ),
      ],
      words: [
        for (final w in json['words'] as List? ?? const [])
          if (LiveTalkGameAnswer.fromJson(w) case final a?) a,
      ],
      serverNowMs: _int(json['serverNow']),
      phaseEndsAtMs: _intOrNull(json['phaseEndsAt']),
      nextUserId: json['nextUserId'] as String?,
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
