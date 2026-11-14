import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/mini_game_mic.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import 'live_talk_game.dart';
import 'live_talk_game_controller.dart';

/// Colours from the Live Talk dark room + one accent per game.
abstract final class GameColors {
  static const bg = Color(0xFF0D1017);
  static const panel = Color(0xFF171B25);
  static const seat = Color(0xFF202530);
  static const seatBorder = Color(0xFF303642);
  static const muted = Color(0xFF8E98A9);
  static const subtitle = Color(0xFFAAB2C0);
  static const ink = Color(0xFFD9DEEA);
  static const green = Color(0xFF73D59F);
  static const greenDark = Color(0xFF253D30);
  static const red = Color(0xFFFFB4A8);
  static const score = Color(0xFFFFD93D);

  static const drawAccent = Color(0xFFFFD93D);
  static const drawStrip = Color(0xFF2A2615);
  static const drawBorder = Color(0xFF5C5122);
  static const whoAccent = Color(0xFF90BCFF);
  static const whoStrip = Color(0xFF1B2A40);
  static const whoBorder = Color(0xFF2D4A73);

  static const board = Color(0xFFFFFDF6);

  static const avatarColors = [
    Color(0xFF73D59F),
    Color(0xFF90BCFF),
    Color(0xFFFFB4A8),
    Color(0xFFFFD93D),
    Color(0xFFC9B6FF),
    Color(0xFFFFC58A),
    Color(0xFF9FE3E0),
    Color(0xFFF5A3D0),
  ];

  static Color avatarFor(String userId) =>
      avatarColors[userId.hashCode.abs() % avatarColors.length];
}


// ---------------------------------------------------------------------------
// Game strip: game · turn, whose turn, ring timer.

class LiveTalkGameStrip extends StatelessWidget {
  const LiveTalkGameStrip({
    super.key,
    required this.ctl,
    required this.english,
  });

  final LiveTalkGameController ctl;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final game = ctl.game!;
    final draw = game.isDraw;
    final accent = draw ? GameColors.drawAccent : GameColors.whoAccent;
    final turnPerson = game.playerOf(game.turn?.userId);
    final me = ctl.isMyTurn;
    final name = turnPerson?.name ?? '';
    final String status;
    switch (game.phase) {
      case LiveTalkGamePhase.turn:
        status = draw
            ? (me ? (english ? 'Your turn to draw' : 'ตาคุณวาด') : '$name ${english ? 'is drawing' : 'กำลังวาด'}')
            : (me ? (english ? 'Your turn to ask' : 'ตาคุณถาม') : '$name ${english ? 'is asking' : 'กำลังถาม'}');
      case LiveTalkGamePhase.reveal:
        status = english ? 'Answer' : 'เฉลย';
      case LiveTalkGamePhase.over:
        status = english ? 'Game over' : 'จบเกม';
    }
    final watching = !ctl.amPlaying && game.phase == LiveTalkGamePhase.turn;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: draw ? GameColors.drawStrip : GameColors.whoStrip,
        border: Border.all(color: draw ? GameColors.drawBorder : GameColors.whoBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${draw ? 'DRAW & GUESS' : 'WHO AM I?'} · ${english ? 'Turn' : 'ตา'} ${game.turnNumber}/${game.totalTurns}',
                  style: AppTheme.latin(fontSize: 10, fontWeight: FontWeight.w800, color: accent, letterSpacing: 0.4),
                ),
                const SizedBox(height: 2),
                Text(
                  watching ? '$status · ${english ? 'watching' : 'คุณกำลังดู'}' : status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (english ? AppTheme.latin : AppTheme.thai)(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          _RingTimer(
            fraction: ctl.timeFraction,
            seconds: game.phase == LiveTalkGamePhase.turn ? ctl.secondsLeft : 0,
            accent: accent,
            background: draw ? GameColors.drawStrip : GameColors.whoStrip,
          ),
        ],
      ),
    );
  }
}

class _RingTimer extends StatelessWidget {
  const _RingTimer({
    required this.fraction,
    required this.seconds,
    required this.accent,
    required this.background,
  });

  final double fraction;
  final int seconds;
  final Color accent;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$seconds seconds left',
      child: SizedBox(
        width: 46,
        height: 46,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: fraction,
                strokeWidth: 4.5,
                color: accent,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
              ),
            ),
            Text(
              '$seconds',
              style: AppTheme.latin(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Player strip (Draw & Guess): all players in one row, compact from 6.

class LiveTalkGamePlayers extends StatelessWidget {
  const LiveTalkGamePlayers({super.key, required this.ctl, required this.selfId, required this.english});

  final LiveTalkGameController ctl;
  final String? selfId;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final game = ctl.game!;
    final players = game.players.where((p) => p.active).toList();
    final compact = players.length > 5;
    final size = compact ? 36.0 : 44.0;
    final turn = game.turn;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: LayoutBuilder(builder: (context, box) {
        // Centred, up to 72 px per player (2 players don't sit at the edges).
        final cell = math.min(72.0, box.maxWidth / math.max(1, players.length));
        return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final p in players)
            SizedBox(
              width: cell,
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GamePlayerAvatar(
                        avatarId: p.avatarId,
                        size: size,
                        ring: turn?.userId == p.userId && game.phase == LiveTalkGamePhase.turn
                            ? GameColors.drawAccent
                            : null,
                      ),
                      if (turn?.guessed.contains(p.userId) ?? false)
                        const Positioned(right: -4, bottom: -4, child: _Check()),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    p.userId == selfId ? (english ? 'You' : 'คุณ') : p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.thai(fontSize: compact ? 10 : 11, fontWeight: FontWeight.w700, color: GameColors.ink),
                  ),
                  Text(
                    turn?.userId == p.userId && game.phase == LiveTalkGamePhase.turn
                        ? (english ? 'draws' : 'วาด')
                        : '${p.score}',
                    style: AppTheme.thai(fontSize: 10, fontWeight: FontWeight.w800, color: GameColors.score),
                  ),
                ],
              ),
            ),
        ],
      );
      }),
    );
  }
}

/// The player's own avatar (catalog image), with an optional coloured ring.
class GamePlayerAvatar extends StatelessWidget {
  const GamePlayerAvatar({super.key, required this.avatarId, required this.size, this.ring});

  final String? avatarId;
  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFE4E5EB),
        border: ring == null ? null : Border.all(color: ring!, width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: CatalogAvatar(
        avatarId: (avatarId ?? '').isEmpty ? 'bogy' : avatarId!,
        size: size,
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: const Color(0xFF319851),
        shape: BoxShape.circle,
        border: Border.all(color: GameColors.bg, width: 2),
      ),
      child: const Icon(Icons.check_rounded, size: 11, color: Colors.white),
    );
  }
}

// ---------------------------------------------------------------------------
// Draw & Guess body.

class LiveTalkDrawGame extends StatefulWidget {
  const LiveTalkDrawGame({
    super.key,
    required this.ctl,
    required this.selfId,
    required this.english,
    required this.nameOf,
    required this.onGameMicCapture,
  });

  final LiveTalkGameController ctl;
  final String? selfId;
  final bool english;
  final String Function(String userId) nameOf;

  /// Room mic off while the Game Mic records (true), back on after (false).
  final Future<void> Function(bool capturing) onGameMicCapture;

  @override
  State<LiveTalkDrawGame> createState() => _LiveTalkDrawGameState();
}

class _LiveTalkDrawGameState extends State<LiveTalkDrawGame> {
  static const _palette = [0xFF2E2E2E, 0xFFE0524C, 0xFF3D7BE0, 0xFF47A850, 0xFFF2C200];
  int _color = _palette.first;
  bool _eraser = false;

  @override
  Widget build(BuildContext context) {
    final ctl = widget.ctl;
    final game = ctl.game!;
    final turn = game.turn;
    final drawer = ctl.isMyTurn && game.phase == LiveTalkGamePhase.turn;
    final guesser = ctl.amPlaying && !ctl.isMyTurn && game.phase == LiveTalkGamePhase.turn;
    final english = widget.english;
    return Column(
      children: [
        LiveTalkGamePlayers(ctl: ctl, selfId: widget.selfId, english: english),
        if (drawer)
          _WordCard(ctl: ctl, english: english)
        else if (turn?.hintPattern != null)
          _HintRow(pattern: turn!.hintPattern!, category: turn.hintCategory),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Stack(
              children: [
                Positioned.fill(
                  child: _Board(
                    ctl: ctl,
                    interactive: drawer,
                    color: _eraser ? 0 : _color,
                  ),
                ),
                if (game.phase == LiveTalkGamePhase.turn)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    right: 10,
                    child: _Feed(ctl: ctl, nameOf: widget.nameOf, english: english),
                  ),
                if (game.phase == LiveTalkGamePhase.reveal && turn?.answer != null)
                  Positioned.fill(child: _RevealCard(ctl: ctl, english: english)),
              ],
            ),
          ),
        ),
        if (drawer)
          _Tools(
            palette: _palette,
            color: _color,
            eraser: _eraser,
            onColor: (c) => setState(() {
              _color = c;
              _eraser = false;
            }),
            onEraser: () => setState(() => _eraser = !_eraser),
            onUndo: ctl.undo,
            onClear: ctl.clearBoard,
          )
        else if (guesser)
          _GameMicButton(
            ctl: ctl,
            english: english,
            alreadyRight: turn?.guessed.contains(widget.selfId) ?? false,
            onCapture: widget.onGameMicCapture,
          )
        else
          const SizedBox(height: 8),
      ],
    );
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({required this.ctl, required this.english});

  final LiveTalkGameController ctl;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final secret = ctl.secret;
    final left = ctl.changeWordSecondsLeft;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: GameColors.seat,
        border: Border.all(color: GameColors.seatBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  english ? 'Your word · give hints, never say it' : 'คำของคุณ · พูดใบ้ได้ ห้ามพูดคำนี้',
                  style: AppTheme.thai(fontSize: 11, color: GameColors.subtitle),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      secret?.en ?? '…',
                      style: AppTheme.latin(fontSize: 22, fontWeight: FontWeight.w900, color: GameColors.drawAccent),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        secret?.th ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.thai(fontSize: 13, color: GameColors.ink),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (left > 0)
            OutlinedButton(
              onPressed: () async {
                HapticFeedback.selectionClick();
                await ctl.changeWord();
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                side: const BorderSide(color: GameColors.drawBorder),
                foregroundColor: const Color(0xFFFFE680),
              ),
              child: Text(
                english ? 'Change · ${left}s' : 'เปลี่ยนคำ · $left',
                style: AppTheme.thai(fontSize: 12.5, fontWeight: FontWeight.w800, color: const Color(0xFFFFE680)),
              ),
            ),
        ],
      ),
    );
  }
}

class _HintRow extends StatelessWidget {
  const _HintRow({required this.pattern, this.category});

  final List<String> pattern;
  final String? category;

  @override
  Widget build(BuildContext context) {
    final letters = pattern.where((c) => c != ' ').length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final ch in pattern)
            ch == ' '
                ? const SizedBox(width: 10)
                : Container(
                    width: 22,
                    height: 28,
                    alignment: Alignment.bottomCenter,
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: GameColors.subtitle, width: 3)),
                    ),
                    child: Text(
                      ch == '_' ? '' : ch,
                      style: AppTheme.latin(fontSize: 18, fontWeight: FontWeight.w900, color: GameColors.drawAccent),
                    ),
                  ),
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 2),
            child: Text(
              '$letters · ${category ?? ''}',
              style: AppTheme.thai(fontSize: 12, color: GameColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.ctl, required this.interactive, required this.color});

  final LiveTalkGameController ctl;
  final bool interactive;
  final int color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LayoutBuilder(builder: (context, box) {
        Offset norm(Offset p) => Offset(
              (p.dx / box.maxWidth).clamp(0.0, 1.0),
              (p.dy / box.maxHeight).clamp(0.0, 1.0),
            );
        final board = CustomPaint(
          painter: _StrokePainter(ctl.strokes, ctl.strokes.fold(0, (n, s) => n + s.points.length)),
          child: const SizedBox.expand(),
        );
        return ColoredBox(
          color: GameColors.board,
          child: !interactive
              ? board
              : GestureDetector(
                  onPanStart: (d) {
                    final p = norm(d.localPosition);
                    ctl.beginStroke(p.dx, p.dy, color: color, width: color == 0 ? 0.06 : 0.014);
                  },
                  onPanUpdate: (d) {
                    final p = norm(d.localPosition);
                    ctl.extendStroke(p.dx, p.dy);
                  },
                  onPanEnd: (_) => ctl.endStroke(),
                  child: board,
                ),
        );
      }),
    );
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.strokes, this.version);

  final List<LiveTalkStroke> strokes;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      final paint = Paint()
        ..color = s.isEraser ? GameColors.board : Color(s.color)
        ..strokeWidth = math.max(2, s.width * size.width)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final pts = s.points;
      if (pts.length < 2) continue;
      final path = Path()..moveTo(pts[0] * size.width, pts[1] * size.height);
      if (pts.length == 2) {
        canvas.drawCircle(Offset(pts[0] * size.width, pts[1] * size.height), paint.strokeWidth / 2,
            paint..style = PaintingStyle.fill);
        continue;
      }
      for (var i = 2; i + 1 < pts.length; i += 2) {
        path.lineTo(pts[i] * size.width, pts[i + 1] * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter old) => true;
}

class _Feed extends StatelessWidget {
  const _Feed({required this.ctl, required this.nameOf, required this.english});

  final LiveTalkGameController ctl;
  final String Function(String userId) nameOf;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final feed = ctl.game?.feed ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final f in feed)
          Container(
            margin: const EdgeInsets.only(top: 5),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: f.correct ? const Color(0xFFE9F7EA) : const Color(0x142E2E2E),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              f.correct
                  ? '${nameOf(f.userId)} ${english ? 'got it!' : 'ทายถูกแล้ว'}'
                  : '${nameOf(f.userId)}: ${f.text}?',
              style: AppTheme.thai(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: f.correct ? const Color(0xFF2E7D32) : const Color(0xFF5A5A5A),
              ),
            ),
          ),
      ],
    );
  }
}

class _RevealCard extends StatelessWidget {
  const _RevealCard({required this.ctl, required this.english});

  final LiveTalkGameController ctl;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final game = ctl.game!;
    final turn = game.turn!;
    final answer = turn.answer!;
    final next = ctl.phaseSecondsLeft;
    return ColoredBox(
      color: const Color(0xCC0D1017),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: GameColors.panel,
            border: Border.all(color: const Color(0xFF2C3440)),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(english ? 'The word was' : 'คำคือ',
                  style: AppTheme.thai(fontSize: 12, color: GameColors.subtitle)),
              Text(answer.en,
                  style: AppTheme.latin(fontSize: 30, fontWeight: FontWeight.w900, color: GameColors.drawAccent)),
              Text(answer.th, style: AppTheme.thai(fontSize: 13, color: GameColors.ink)),
              const SizedBox(height: 10),
              Text(
                '${turn.guessed.length} ${english ? 'got it' : 'คนทายถูก'} · '
                '${game.nextUserId == null ? (english ? 'results in' : 'สรุปใน') : '${english ? 'next' : 'ต่อไป'}: ${game.playerOf(game.nextUserId)?.name ?? ''} ·'} $next',
                style: AppTheme.thai(fontSize: 12.5, fontWeight: FontWeight.w700, color: GameColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tools extends StatelessWidget {
  const _Tools({
    required this.palette,
    required this.color,
    required this.eraser,
    required this.onColor,
    required this.onEraser,
    required this.onUndo,
    required this.onClear,
  });

  final List<int> palette;
  final int color;
  final bool eraser;
  final ValueChanged<int> onColor;
  final VoidCallback onEraser;
  final VoidCallback onUndo;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    Widget tool(IconData icon, String label, VoidCallback onTap, {bool on = false, Color? ink}) => Padding(
          padding: const EdgeInsets.only(left: 6),
          child: Semantics(
            button: true,
            label: label,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 44,
                height: 40,
                decoration: BoxDecoration(
                  color: on ? GameColors.drawStrip : GameColors.seat,
                  border: Border.all(color: on ? GameColors.drawBorder : GameColors.seatBorder),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: ink ?? GameColors.ink),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Row(
        children: [
          for (final c in palette)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GestureDetector(
                onTap: () => onColor(c),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: !eraser && color == c ? GameColors.drawAccent : GameColors.bg,
                      width: 3,
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          tool(Icons.auto_fix_normal_rounded, 'Eraser', onEraser, on: eraser),
          tool(Icons.undo_rounded, 'Undo', onUndo),
          tool(Icons.delete_outline_rounded, 'Clear', onClear, ink: const Color(0xFFFF9990)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Game Mic: hold to answer (max 5 s), transcript → API. Not heard in the room.

class _GameMicButton extends ConsumerStatefulWidget {
  const _GameMicButton({
    required this.ctl,
    required this.english,
    required this.alreadyRight,
    required this.onCapture,
  });

  final LiveTalkGameController ctl;
  final bool english;
  final bool alreadyRight;
  final Future<void> Function(bool capturing) onCapture;

  @override
  ConsumerState<_GameMicButton> createState() => _GameMicButtonState();
}

enum _MicState { idle, preparing, listening, checking, wrong, cooldown }

class _GameMicButtonState extends ConsumerState<_GameMicButton> {
  static const _maxHold = Duration(seconds: 5);
  static const _cooldown = Duration(seconds: 2);
  static const _minHold = Duration(milliseconds: 300);

  MicSessionFlow? _flow;
  _MicState _state = _MicState.idle;
  String _heard = '';
  DateTime? _downAt;
  Timer? _autoStop;
  Timer? _cooldownTimer;

  MicSessionFlow get _mic => _flow ??= miniGameMicFlow(ref);

  // No recorder warm-up here: on iOS it grabs the audio session and the
  // LiveKit room mic goes silent.

  @override
  void dispose() {
    _autoStop?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _down() async {
    if (_state != _MicState.idle && _state != _MicState.wrong) return;
    HapticFeedback.selectionClick();
    _downAt = DateTime.now();
    // Orange "wait" until the recorder really listens, so the first word
    // isn't lost.
    setState(() => _state = _MicState.preparing);
    await widget.onCapture(true);
    try {
      // Live Talk owns the iOS audio session (LiveKit): record inside it.
      final ok = await _mic.begin(
        onPhaseChanged: (_) {},
        checkPermission: true,
        shareAudioSession: true,
      );
      if (!ok) {
        await widget.onCapture(false);
        if (mounted) setState(() => _state = _MicState.idle);
        return;
      }
    } catch (_) {
      await widget.onCapture(false);
      if (mounted) setState(() => _state = _MicState.idle);
      return;
    }
    if (!mounted) return;
    setState(() => _state = _MicState.listening);
    _autoStop = Timer(_maxHold, _up);
    if (_mic.consumeReleasePending()) unawaited(_up());
  }

  Future<void> _up() async {
    _autoStop?.cancel();
    if (_state == _MicState.preparing) {
      _mic.noteReleaseWhilePreparing();
      return;
    }
    if (_state != _MicState.listening) return;
    final held = DateTime.now().difference(_downAt ?? DateTime.now());
    setState(() => _state = _MicState.checking);
    String text = '';
    try {
      // Bias Whisper to this category's words (the answer is one of ~20).
      text = await ref.read(groqSttServiceProvider).stopAndTranscribe(
            language: 'en',
            expectedWords: widget.ctl.game?.turn?.vocab ?? const [],
          );
    } catch (_) {}
    await widget.onCapture(false);
    if (!mounted) return;
    if (held < _minHold || text.trim().isEmpty) {
      setState(() {
        _state = _MicState.idle;
        _heard = '';
      });
      return;
    }
    final result = await widget.ctl.guess(text);
    if (!mounted) return;
    if (result == null) {
      setState(() => _state = _MicState.idle);
      return;
    }
    final (correct, heard) = result;
    if (correct) {
      HapticFeedback.mediumImpact();
      setState(() => _state = _MicState.idle);
      return;
    }
    setState(() {
      _heard = heard;
      _state = _MicState.cooldown;
    });
    _cooldownTimer = Timer(_cooldown, () {
      if (mounted) setState(() => _state = _MicState.wrong);
    });
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    final right = widget.alreadyRight;
    final (label, status, bg) = right
        ? (en ? 'Correct! +10' : 'ถูกต้อง! +10', en ? 'Room mic is off until the answer' : 'ไมค์ห้องปิดจนเฉลย', GameColors.green)
        : switch (_state) {
            _MicState.preparing => (en ? 'Wait…' : 'รอสักครู่…', en ? 'Start talking when it turns light yellow' : 'เริ่มพูดเมื่อปุ่มเป็นสีเหลืองอ่อน', const Color(0xFFFFB066)),
            _MicState.listening => (en ? 'Listening…' : 'กำลังฟัง…', en ? 'Let go to send' : 'ปล่อยเพื่อส่ง', const Color(0xFFFFE680)),
            _MicState.checking => (en ? 'Checking…' : 'กำลังตรวจ…', '', const Color(0xFFFFE680)),
            _MicState.cooldown => (en ? 'Wait…' : 'รอสักครู่', en ? 'Heard "$_heard" — not yet' : 'ได้ยินว่า "$_heard" ยังไม่ใช่', GameColors.muted),
            _MicState.wrong => (en ? 'Hold to answer' : 'กดค้างเพื่อตอบ', en ? 'Heard "$_heard" — not yet' : 'ได้ยินว่า "$_heard" ยังไม่ใช่', GameColors.drawAccent),
            _MicState.idle => (en ? 'Hold to answer' : 'กดค้างเพื่อตอบ', en ? 'Only the game hears this · max 5 s' : 'ตอบเกม ไม่ออกเสียงในห้อง · สูงสุด 5 วิ', GameColors.drawAccent),
          };
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      child: Column(
        children: [
          Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.thai(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _state == _MicState.wrong || _state == _MicState.cooldown ? GameColors.red : GameColors.subtitle,
            ),
          ),
          const SizedBox(height: 6),
          Listener(
            onPointerDown: right ? null : (_) => unawaited(_down()),
            onPointerUp: right ? null : (_) => unawaited(_up()),
            onPointerCancel: right ? null : (_) => unawaited(_up()),
            child: Semantics(
              button: true,
              label: label,
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(right ? Icons.check_rounded : Icons.mic_rounded, color: const Color(0xFF1A1A1A)),
                    const SizedBox(width: 8),
                    Text(label, style: AppTheme.thai(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF1A1A1A))),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Who Am I?: the asker's spotlight under the seats.

class LiveTalkWhoSpotlight extends StatelessWidget {
  const LiveTalkWhoSpotlight({
    super.key,
    required this.ctl,
    required this.selfId,
    required this.english,
    required this.askerAvatar,
  });

  final LiveTalkGameController ctl;
  final String? selfId;
  final bool english;
  final Widget askerAvatar;

  @override
  Widget build(BuildContext context) {
    final game = ctl.game!;
    final turn = game.turn;
    if (turn == null) return const SizedBox.shrink();
    final asker = game.playerOf(turn.userId);
    final me = turn.userId == selfId;
    final done = game.phase != LiveTalkGamePhase.turn;
    final correct = turn.result == 'correct';
    final card = done ? turn.answer : null;
    final secret = ctl.secret;
    // The host confirms; when the host is the one asking, the players do.
    final hostAsking = turn.userId == game.hostUserId;
    final canConfirm = !me &&
        !done &&
        (hostAsking ? game.isPlaying(selfId) : selfId == game.hostUserId);
    final next = done ? _nextAsker(game) : null;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF203858),
        border: Border.all(color: const Color(0xFF5369B3)),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Column(
              children: [
                askerAvatar,
                const SizedBox(height: 5),
                Text(
                  me ? (english ? 'You' : 'คุณ') : (asker?.name ?? ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.thai(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                Text('${asker?.score ?? 0} pts',
                    style: AppTheme.latin(fontSize: 11, fontWeight: FontWeight.w800, color: GameColors.score)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  english ? 'ASKING' : 'กำลังถาม',
                  style: AppTheme.thai(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFFBBD9FF)),
                ),
                const SizedBox(height: 8),
                if (done)
                  Text(
                    correct ? 'Correct! +10' : "Time's up!",
                    textAlign: TextAlign.center,
                    style: AppTheme.latin(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: correct ? GameColors.green : GameColors.red,
                    ),
                  ),
                if (me && !done)
                  _CardBox(
                    dashed: true,
                    child: Column(
                      children: [
                        Text('?', style: AppTheme.latin(fontSize: 28, fontWeight: FontWeight.w900, color: const Color(0xFFBBD9FF))),
                        Text(english ? 'Ask who you are' : 'ถามเพื่อนว่าคุณคือใคร',
                            style: AppTheme.thai(fontSize: 12, color: GameColors.ink)),
                      ],
                    ),
                  )
                else if (card != null || secret != null)
                  _CardBox(
                    child: Column(
                      children: [
                        Text(
                          me ? (english ? 'You are' : 'คุณคือ') : '${asker?.name ?? ''} ${english ? 'is' : 'คือ'}',
                          style: AppTheme.thai(fontSize: 11, fontWeight: FontWeight.w700, color: const Color(0xFF6B6B6B)),
                        ),
                        Text(card?.en ?? secret!.en,
                            style: AppTheme.latin(fontSize: 24, fontWeight: FontWeight.w900, color: const Color(0xFF1A1A1A))),
                        Text(card?.th ?? secret!.th,
                            style: AppTheme.thai(fontSize: 12, color: const Color(0xFF6B6B6B))),
                      ],
                    ),
                  ),
                if (canConfirm) ...[
                  const SizedBox(height: 8),
                  _GuessedItButton(
                    key: ValueKey('${game.id}:${game.turnNumber}'),
                    ctl: ctl,
                    askerName: asker?.name ?? '',
                    word: secret?.en ?? '',
                    english: english,
                  ),
                ],
                if (next != null) ...[
                  const SizedBox(height: 8),
                  _NextUp(name: next, seconds: ctl.phaseSecondsLeft, english: english),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Reveal: the next asker's name ('' = game over next).
  String? _nextAsker(LiveTalkGame game) {
    if (game.phase != LiveTalkGamePhase.reveal) return null;
    final next = game.nextUserId;
    if (next == null) return '';
    return next == selfId ? (english ? 'You' : 'คุณ') : (game.playerOf(next)?.name ?? '');
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child, this.dashed = false});

  final Widget child;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dashed ? const Color(0xFF2C3440) : GameColors.board,
        border: dashed ? Border.all(color: const Color(0xFF5369B3), width: 2) : null,
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}

class _NextUp extends StatelessWidget {
  const _NextUp({required this.name, required this.seconds, required this.english});

  final String name;
  final int seconds;
  final bool english;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: GameColors.whoStrip,
        border: Border.all(color: GameColors.whoBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name.isEmpty ? (english ? 'Results next' : 'สรุปคะแนน') : '${english ? 'Next' : 'คนต่อไป'} · $name',
              style: AppTheme.thai(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          ),
          Text('$seconds', style: AppTheme.latin(fontSize: 20, fontWeight: FontWeight.w900, color: GameColors.whoAccent)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Game over popup: podium + everyone's score + the words. Closes itself.

class LiveTalkGameOverPopup extends StatelessWidget {
  const LiveTalkGameOverPopup({super.key, required this.ctl, required this.selfId, required this.english});

  final LiveTalkGameController ctl;
  final String? selfId;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final game = ctl.game!;
    final ranked = [...game.players]..sort((a, b) => b.score.compareTo(a.score));
    const medals = [Color(0xFFFFD93D), Color(0xFFC9CED8), Color(0xFFE8B07A)];
    final podium = ranked.take(3).toList();
    final order = podium.length == 3 ? [podium[1], podium[0], podium[2]] : podium;
    final left = ctl.phaseSecondsLeft;
    return ColoredBox(
      color: const Color(0xB805070B),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          decoration: BoxDecoration(
            color: GameColors.panel,
            border: Border.all(color: const Color(0xFF2C3440)),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${game.isDraw ? 'DRAW & GUESS' : 'WHO AM I?'} · ${english ? 'GAME OVER' : 'จบเกม'}',
                style: AppTheme.thai(fontSize: 10, fontWeight: FontWeight.w800, color: game.isDraw ? GameColors.drawAccent : GameColors.whoAccent),
              ),
              const SizedBox(height: 4),
              Text('Great game!', style: AppTheme.latin(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
              const SizedBox(height: 14),
              SizedBox(
                height: 150,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final p in order)
                      Builder(builder: (_) {
                        final place = ranked.indexOf(p);
                        final h = [80.0, 56.0, 42.0][place];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: SizedBox(
                            width: 88,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                GamePlayerAvatar(
                                  avatarId: p.avatarId,
                                  size: place == 0 ? 52 : 42,
                                  ring: medals[place],
                                ),
                                const SizedBox(height: 4),
                                Text(p.userId == selfId ? (english ? 'You' : 'คุณ') : p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.thai(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                                const SizedBox(height: 4),
                                Container(
                                  height: h,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: medals[place],
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                  ),
                                  child: Text('${place + 1}\n${p.score} pts',
                                      textAlign: TextAlign.center,
                                      style: AppTheme.latin(fontSize: 12, fontWeight: FontWeight.w900, color: GameColors.bg)),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final p in game.players)
                    Expanded(
                      child: Column(
                        children: [
                          GamePlayerAvatar(avatarId: p.avatarId, size: 30),
                          Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: AppTheme.thai(fontSize: 9.5, color: GameColors.ink)),
                          Text('${p.score}', style: AppTheme.latin(fontSize: 10, fontWeight: FontWeight.w800, color: GameColors.score)),
                        ],
                      ),
                    ),
                ],
              ),
              if (game.words.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final w in game.words)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: GameColors.seat,
                          border: Border.all(color: GameColors.seatBorder),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(w.en, style: AppTheme.latin(fontSize: 12, fontWeight: FontWeight.w700, color: GameColors.ink)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: ctl.dismissGameOver,
                  style: FilledButton.styleFrom(
                    backgroundColor: GameColors.drawAccent,
                    foregroundColor: const Color(0xFF1A1A1A),
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: Text(
                    english ? 'Back to talking ($left)' : 'กลับไปคุยต่อ ($left)',
                    style: AppTheme.thai(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF1A1A1A)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Host: pick a game.

Future<void> showLiveTalkGamePicker({
  required BuildContext context,
  required LiveTalkGameController ctl,
  required bool english,
  required int speakerCount,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: GameColors.panel,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _GamePicker(ctl: ctl, english: english, speakerCount: speakerCount),
  );
}

class _GamePicker extends StatefulWidget {
  const _GamePicker({required this.ctl, required this.english, required this.speakerCount});

  final LiveTalkGameController ctl;
  final bool english;
  final int speakerCount;

  @override
  State<_GamePicker> createState() => _GamePickerState();
}

class _GamePickerState extends State<_GamePicker> {
  LiveTalkGameType _type = LiveTalkGameType.draw;
  int _drawSecs = 45;
  int _whoSecs = 90;
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    final draw = _type == LiveTalkGameType.draw;
    final secs = draw ? _drawSecs : _whoSecs;
    final options = draw ? const [30, 45, 60] : const [60, 90, 120];
    final enough = widget.speakerCount >= 2;
    Widget gameCard(LiveTalkGameType type, String title, String desc, Color accent, IconData icon) {
      final on = _type == type;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          onTap: () => setState(() => _type = type),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: on ? const Color(0xFF252B1C) : GameColors.seat,
              border: Border.all(color: on ? accent : GameColors.seatBorder, width: 2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, color: GameColors.bg, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTheme.latin(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 3),
                      Text(desc, style: AppTheme.thai(fontSize: 12.5, color: const Color(0xFFC7CEDA))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(en ? 'Play a game' : 'เล่นเกมกันไหม',
                style: AppTheme.thai(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 4),
            Text(
              en ? 'Everyone on stage plays · listeners watch' : 'ทุกคนบนเวทีร่วมเล่น · ผู้ฟังดูได้',
              style: AppTheme.thai(fontSize: 13, color: GameColors.subtitle),
            ),
            const SizedBox(height: 14),
            gameCard(LiveTalkGameType.draw, 'Draw & Guess',
                en ? 'One draws, others say the word · 2 turns each' : 'คนหนึ่งวาด ที่เหลือพูดทาย · คนละ 2 ตา',
                GameColors.drawAccent, Icons.brush_rounded),
            gameCard(LiveTalkGameType.who, 'Who Am I?',
                en ? 'Ask Yes/No questions to find your card · 1 turn each' : 'ถาม Yes/No หาว่าตัวเองเป็นใคร · คนละ 1 ตา',
                GameColors.whoAccent, Icons.person_search_rounded),
            Row(
              children: [
                Expanded(
                  child: Text(en ? 'Time per turn' : 'เวลาต่อตา',
                      style: AppTheme.thai(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
                for (final s in options)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text('$s ${en ? 's' : 'วิ'}'),
                      selected: secs == s,
                      onSelected: (_) => setState(() {
                        if (draw) {
                          _drawSecs = s;
                        } else {
                          _whoSecs = s;
                        }
                      }),
                    ),
                  ),
              ],
            ),
            if (_error != null || !enough) ...[
              const SizedBox(height: 10),
              Text(
                !enough
                    ? (en ? 'Needs at least 2 people on stage' : 'ต้องมีคนบนเวทีอย่างน้อย 2 คน')
                    : _error!,
                style: AppTheme.thai(fontSize: 12.5, color: GameColors.red),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _busy || !enough
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      final error = await widget.ctl.start(_type, secs);
                      if (!mounted) return;
                      if (error == null) {
                        Navigator.of(context).pop();
                      } else {
                        setState(() {
                          _busy = false;
                          _error = en ? 'Could not start ($error)' : 'เริ่มเกมไม่ได้ ($error)';
                        });
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: GameColors.drawAccent,
                foregroundColor: const Color(0xFF1A1A1A),
                minimumSize: const Size.fromHeight(54),
              ),
              child: Text(
                '${en ? 'Start' : 'เริ่ม'} ${draw ? 'Draw & Guess' : 'Who Am I?'}',
                style: AppTheme.thai(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF1A1A1A)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Bee said the word" for the people who can see the card. Not for Yes/No
/// answers: the label names the word, it is locked for the first seconds of
/// the turn, and it needs a second tap to confirm.
class _GuessedItButton extends StatefulWidget {
  const _GuessedItButton({
    super.key,
    required this.ctl,
    required this.askerName,
    required this.word,
    required this.english,
  });

  final LiveTalkGameController ctl;
  final String askerName;
  final String word;
  final bool english;

  @override
  State<_GuessedItButton> createState() => _GuessedItButtonState();
}

class _GuessedItButtonState extends State<_GuessedItButton> {
  static const _lock = Duration(seconds: 5);
  static const _armedFor = Duration(seconds: 3);

  bool _armed = false;
  bool _sending = false;
  Timer? _disarm;

  @override
  void dispose() {
    _disarm?.cancel();
    super.dispose();
  }

  bool get _locked {
    final turn = widget.ctl.game?.turn;
    if (turn == null) return true;
    return widget.ctl.nowMs - turn.startedAtMs < _lock.inMilliseconds;
  }

  Future<void> _tap() async {
    if (_locked || _sending) return;
    if (!_armed) {
      HapticFeedback.selectionClick();
      setState(() => _armed = true);
      _disarm?.cancel();
      _disarm = Timer(_armedFor, () {
        if (mounted) setState(() => _armed = false);
      });
      return;
    }
    _disarm?.cancel();
    HapticFeedback.mediumImpact();
    setState(() => _sending = true);
    await widget.ctl.confirmCorrect();
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    final name = widget.askerName;
    final word = widget.word.isEmpty ? '…' : widget.word;
    final label = _armed
        ? (en ? 'Tap again to confirm' : 'แตะอีกครั้งเพื่อยืนยัน')
        : (en ? '$name said “$word” ✓' : '$name พูดว่า “$word” แล้ว');
    final locked = _locked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: locked || _sending ? null : _tap,
          style: FilledButton.styleFrom(
            backgroundColor: _armed ? const Color(0xFFFFD93D) : GameColors.green,
            foregroundColor: GameColors.bg,
            disabledBackgroundColor: const Color(0xFF2C3440),
            disabledForegroundColor: GameColors.muted,
            minimumSize: const Size.fromHeight(44),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.thai(fontSize: 14, fontWeight: FontWeight.w900, color: locked ? GameColors.muted : GameColors.bg),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          en
              ? 'Only when $name guesses the word — not for Yes/No answers'
              : 'กดเมื่อ $name ทายคำนี้ถูกเท่านั้น ไม่ใช่ตอนตอบ Yes/No',
          textAlign: TextAlign.center,
          style: AppTheme.thai(fontSize: 10.5, color: GameColors.subtitle),
        ),
      ],
    );
  }
}
