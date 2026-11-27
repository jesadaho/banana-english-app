import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'live_talk_game.dart';

/// REST side of Live Talk games (`/live-talk/rooms/:id/game/...`).
class LiveTalkGameApi {
  LiveTalkGameApi(this._dio, this.roomId);

  final Dio _dio;
  final String roomId;

  String get _base => '/live-talk/rooms/$roomId/game';

  Future<LiveTalkGame?> fetch() async {
    final res = await _dio.get<Map<String, dynamic>>(_base);
    return LiveTalkGame.fromJson(res.data?['game']);
  }

  Future<LiveTalkGameSecret?> secret() async {
    final res = await _dio.get<Map<String, dynamic>>('$_base/secret');
    return LiveTalkGameSecret.fromJson(res.data?['secret']);
  }

  Future<LiveTalkGame?> start({
    required LiveTalkGameType type,
    required int turnSeconds,
    List<String> levels = const ['A1'],
    bool typing = true,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '$_base/start',
      data: {
        'type': type.name,
        'turnSeconds': turnSeconds,
        'levels': levels,
        if (type == LiveTalkGameType.chain) 'typing': typing,
      },
    );
    return LiveTalkGame.fromJson(res.data?['game']);
  }

  Future<void> stop() => _dio.post<void>('$_base/stop');

  Future<LiveTalkGameSecret?> changeWord() async {
    final res = await _dio.post<Map<String, dynamic>>('$_base/change-word');
    return LiveTalkGameSecret.fromJson(res.data?['secret']);
  }

  /// `(correct, heard)`.
  Future<(bool, String)> guess(
    String transcript, {
    String? forUserId,
    bool typed = false,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '$_base/guess',
      data: {
        'transcript': transcript,
        if (forUserId != null) 'forUserId': forUserId,
        if (typed) 'typed': true,
      },
    );
    return (res.data?['correct'] == true, '${res.data?['heard'] ?? ''}');
  }

  Future<void> correct() => _dio.post<void>('$_base/correct');
}

/// Sends drawing packets on the room data channel (topic `lt-draw`).
typedef LiveTalkDrawSender = Future<void> Function(Map<String, Object?> packet);

/// Client game state for one room: server pushes (`lt-game`), the secret,
/// a local clock synced to the server, and the shared drawing.
class LiveTalkGameController extends ChangeNotifier {
  LiveTalkGameController({
    required this.api,
    required this.selfId,
    required this.sendDraw,
  });

  final LiveTalkGameApi api;
  final String? Function() selfId;
  final LiveTalkDrawSender sendDraw;

  LiveTalkGame? _game;
  LiveTalkGameSecret? _secret;
  int _offsetMs = 0;
  Timer? _clock;
  bool _disposed = false;

  /// Game over popup closed by this viewer (the server keeps it ~8 s).
  String? _dismissedOverId;

  final List<LiveTalkStroke> strokes = [];
  LiveTalkStroke? _drawing;
  final List<double> _pending = [];
  Timer? _flush;
  int _strokeSeq = 0;

  LiveTalkGame? get game => _game;
  LiveTalkGameSecret? get secret => _secret;

  /// Server clock (ms) for countdowns.
  int get nowMs => DateTime.now().millisecondsSinceEpoch + _offsetMs;

  bool get active => _game != null;

  bool get showGameOver =>
      _game?.phase == LiveTalkGamePhase.over && _dismissedOverId != _game?.id;

  void dismissGameOver() {
    _dismissedOverId = _game?.id;
    _notify();
  }

  bool get isMyTurn => _game?.turn?.userId == selfId();
  bool get amPlaying => _game?.isPlaying(selfId()) ?? false;

  /// Word Chain: the clock is stopped for the host's "นับให้".
  bool get chainPaused =>
      _game?.isChain == true &&
      _game?.phase == LiveTalkGamePhase.turn &&
      _game?.turn?.pendingWord != null;

  /// Milliseconds left in the current turn (Word Chain: frozen while paused).
  int get _leftMs {
    final turn = _game!.turn!;
    if (chainPaused) return turn.pausedLeftMs ?? 0;
    return turn.endsAtMs - nowMs;
  }

  /// Seconds left in the current turn (0 when not in a turn).
  int get secondsLeft {
    final turn = _game?.turn;
    if (turn == null || _game?.phase != LiveTalkGamePhase.turn) return 0;
    return (_leftMs / 1000).ceil().clamp(0, 600);
  }

  /// 1 → 0 over the turn.
  double get timeFraction {
    final turn = _game?.turn;
    if (turn == null || _game?.phase != LiveTalkGamePhase.turn) return 0;
    final total = _game!.isChain
        ? (_game!.chain?.seconds ?? _game!.turnSeconds) * 1000
        : (turn.endsAtMs - turn.startedAtMs).clamp(1, 1 << 31);
    return (_leftMs / total.clamp(1, 1 << 31)).clamp(0.0, 1.0);
  }

  /// Word Chain: seconds left for the host's "นับให้".
  int get chainOverrideSecondsLeft {
    final until = _game?.turn?.pendingUntilMs;
    if (until == null) return 0;
    return ((until - nowMs) / 1000).ceil().clamp(0, 10);
  }

  /// Word Chain: what the player is saying right now (live captions).
  String? get chainLive => _chainLive;
  String? _chainLive;

  /// Seconds until the next turn (reveal) or the popup closes (over).
  int get phaseSecondsLeft {
    final end = _game?.phaseEndsAtMs;
    if (end == null) return 0;
    return ((end - nowMs) / 1000).ceil().clamp(0, 60);
  }

  int get changeWordSecondsLeft {
    final until = _game?.turn?.changeWordUntilMs;
    if (until == null) return 0;
    return ((until - nowMs) / 1000).ceil().clamp(0, 10);
  }

  Future<void> refresh() async {
    try {
      _apply(await api.fetch());
    } catch (e) {
      debugPrint('LiveTalkGame refresh failed: $e');
    }
  }

  /// Raw `lt-game` packet from the server: `{"v":1,"game":{...}|null}`.
  void onPacket(List<int> data) {
    try {
      final json = jsonDecode(utf8.decode(data));
      if (json is! Map) return;
      _apply(LiveTalkGame.fromJson(json['game']));
    } catch (e) {
      debugPrint('LiveTalkGame packet failed: $e');
    }
  }

  void _apply(LiveTalkGame? next) {
    final prev = _game;
    if (next != null && prev != null && next.id == prev.id && next.seq < prev.seq) {
      return; // stale
    }
    _game = next;
    if (next == null) {
      _secret = null;
      strokes.clear();
      _stopClock();
      _notify();
      return;
    }
    _offsetMs = next.serverNowMs - DateTime.now().millisecondsSinceEpoch;
    final newTurn = prev == null ||
        prev.id != next.id ||
        prev.turnNumber != next.turnNumber;
    if (newTurn) {
      strokes.clear();
      _secret = null;
      _chainLive = null;
      _lastWhoLine = null;
      if (next.phase == LiveTalkGamePhase.turn && !next.isChain) unawaited(_loadSecret());
    }
    if (next.phase != LiveTalkGamePhase.turn && !newTurn && next.isDraw) {
      // Turn over: the answer is public now.
      _secret = null;
    }
    _startClock();
    _notify();
  }

  Future<void> _loadSecret() async {
    try {
      final secret = await api.secret();
      _secret = secret;
      _notify();
    } catch (e) {
      debugPrint('LiveTalkGame secret failed: $e');
    }
  }

  void _startClock() {
    _clock ??= Timer.periodic(const Duration(milliseconds: 500), (_) => _notify());
  }

  void _stopClock() {
    _clock?.cancel();
    _clock = null;
  }

  // ---------------------------------------------------------------------------
  // Commands

  Future<String?> start(
    LiveTalkGameType type,
    int turnSeconds, {
    List<String> levels = const ['A1'],
    bool typing = true,
  }) =>
      _run(() async => _apply(await api.start(
          type: type, turnSeconds: turnSeconds, levels: levels, typing: typing)));

  /// Word Chain typed answer (when the host allowed typing). Returns null when
  /// sent, else the API error code (`too_long`, `typing_off`, …).
  Future<String?> chainType(String text) => _run(() async {
        final (correct, _) = await api.guess(text, typed: true);
        if (correct) await refresh();
      });

  Future<String?> stop() => _run(api.stop);

  Future<String?> changeWord() => _run(() async {
        _secret = await api.changeWord();
        strokes.clear();
        unawaited(sendDraw({'op': 'clear'}));
        _notify();
      });

  /// Who Am I? "Correct!", Word Chain "นับให้".
  Future<String?> confirmCorrect() => _run(api.correct);

  String? _lastWhoLine;

  /// Who Am I?: during my turn the captions agent transcribes me; my final
  /// lines go to the API, which ends the turn if I said the card's word.
  void onCaption({
    required String speakerId,
    required String text,
    required bool isFinal,
  }) {
    final game = _game;
    final me = selfId();
    if (game != null && me != null && game.isChain) {
      _onChainCaption(game, me, speakerId, text, isFinal);
      return;
    }
    if (!isFinal || game == null || me == null) return;
    if (game.type != LiveTalkGameType.who ||
        game.phase != LiveTalkGamePhase.turn ||
        game.turn?.userId != speakerId) {
      return;
    }
    // The asker's app sends its own lines; the host's app sends them too as a
    // backup (the server ignores the second one once the turn has ended).
    final asker = speakerId == me;
    if (!asker && game.hostUserId != me) return;
    final line = text.trim();
    if (line.isEmpty || line == _lastWhoLine) return;
    _lastWhoLine = line;
    unawaited(_whoGuess(line, asker ? null : speakerId));
  }

  /// Word Chain: the captions agent follows every player; only the player
  /// whose turn it is counts. Their app sends the final line, the host's app
  /// sends it too as a backup (same as Who Am I?).
  void _onChainCaption(LiveTalkGame game, String me, String speakerId, String text, bool isFinal) {
    if (game.phase != LiveTalkGamePhase.turn || game.turn?.userId != speakerId) return;
    final line = text.trim();
    if (line.isEmpty) return;
    _chainLive = line;
    _notify();
    if (!isFinal || game.turn?.pendingWord != null) return;
    final player = speakerId == me;
    if (!player && game.hostUserId != me) return;
    if (line == _lastWhoLine) return;
    _lastWhoLine = line;
    unawaited(_whoGuess(line, player ? null : speakerId));
  }

  Future<void> _whoGuess(String line, String? forUserId) async {
    try {
      final (correct, _) = await api.guess(line, forUserId: forUserId);
      if (correct) await refresh();
    } on DioException catch (e) {
      debugPrint('LiveTalkGame who guess failed: ${e.response?.data ?? e}');
    }
  }

  /// Draw & Guess typed answer. Returns `(correct, heard)`, or null on error.
  Future<(bool, String)?> guess(String transcript) async {
    try {
      return await api.guess(transcript, typed: true);
    } on DioException catch (e) {
      debugPrint('LiveTalkGame guess failed: ${e.response?.data ?? e}');
      return null;
    }
  }

  /// null = ok, else the API error code (e.g. `not_enough_players`).
  Future<String?> _run(Future<void> Function() call) async {
    try {
      await call();
      return null;
    } on DioException catch (e) {
      final data = e.response?.data;
      return data is Map ? '${data['message'] ?? 'error'}' : 'error';
    } catch (e) {
      return 'error';
    }
  }

  // ---------------------------------------------------------------------------
  // Drawing (drawer → room over `lt-draw`; points normalised to 0..1000)

  void beginStroke(double x, double y, {required int color, required double width}) {
    if (!isMyTurn || _game?.isDraw != true) return;
    final stroke = LiveTalkStroke(
      id: '${selfId()}-${_strokeSeq++}',
      color: color,
      width: width,
      points: [x, y],
    );
    _drawing = stroke;
    strokes.add(stroke);
    _pending
      ..clear()
      ..addAll([x, y]);
    unawaited(sendDraw({
      'op': 'start',
      'id': stroke.id,
      'c': color,
      'w': (width * 1000).round(),
      'p': _encode([x, y]),
    }));
    _pending.clear();
    _notify();
  }

  void extendStroke(double x, double y) {
    final stroke = _drawing;
    if (stroke == null) return;
    stroke.points.addAll([x, y]);
    _pending.addAll([x, y]);
    _flush ??= Timer(const Duration(milliseconds: 60), _flushPoints);
    _notify();
  }

  void endStroke() {
    _flushPoints();
    _drawing = null;
  }

  void _flushPoints() {
    _flush?.cancel();
    _flush = null;
    final stroke = _drawing;
    if (stroke == null || _pending.isEmpty) return;
    unawaited(sendDraw({'op': 'add', 'id': stroke.id, 'p': _encode(_pending)}));
    _pending.clear();
  }

  void undo() {
    if (!isMyTurn || strokes.isEmpty) return;
    final last = strokes.removeLast();
    unawaited(sendDraw({'op': 'undo', 'id': last.id}));
    _notify();
  }

  void clearBoard() {
    if (!isMyTurn) return;
    strokes.clear();
    unawaited(sendDraw({'op': 'clear'}));
    _notify();
  }

  /// Packet from the room. Only the current drawer may draw.
  void onDrawPacket(String identity, List<int> data) {
    final game = _game;
    if (game == null || !game.isDraw || game.turn?.userId != identity) return;
    if (identity == selfId()) return;
    try {
      final json = jsonDecode(utf8.decode(data));
      if (json is! Map) return;
      switch (json['op']) {
        case 'start':
          strokes.add(LiveTalkStroke(
            id: '${json['id']}',
            color: (json['c'] as num?)?.toInt() ?? 0xFF2E2E2E,
            width: ((json['w'] as num?)?.toDouble() ?? 12) / 1000,
            points: _decode(json['p']),
          ));
        case 'add':
          for (final s in strokes.reversed) {
            if (s.id == '${json['id']}') {
              s.points.addAll(_decode(json['p']));
              break;
            }
          }
        case 'undo':
          strokes.removeWhere((s) => s.id == '${json['id']}');
        case 'clear':
          strokes.clear();
      }
      _notify();
    } catch (_) {}
  }

  static List<int> _encode(List<double> points) =>
      [for (final v in points) (v.clamp(0.0, 1.0) * 1000).round()];

  static List<double> _decode(Object? raw) => [
        for (final v in raw as List? ?? const [])
          if (v is num) (v / 1000).clamp(0.0, 1.0).toDouble(),
      ];

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopClock();
    _flush?.cancel();
    super.dispose();
  }
}
