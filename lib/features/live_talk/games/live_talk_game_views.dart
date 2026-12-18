import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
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
  static const chainAccent = Color(0xFF9FE3E0);
  static const heart = Color(0xFFFF8A80);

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
    final chain = game.chain;
    final letter = (chain?.letter ?? '').toUpperCase();
    final String status;
    switch (game.phase) {
      case LiveTalkGamePhase.turn when game.isChain:
        status = ctl.chainPaused
            ? (english ? 'Checking the word…' : 'กำลังตรวจคำ…')
            : me
                ? (english ? 'Your turn! Starts with $letter' : 'ตาคุณ! ขึ้นต้นด้วย $letter')
                : '$name ${english ? 'is answering' : 'กำลังตอบ'} · $letter';
      case LiveTalkGamePhase.reveal when game.isChain:
        status = chain?.nextSeconds != null
            ? (english ? 'New round!' : 'รอบใหม่!')
            : (english ? 'Next up' : 'ตาต่อไป');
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
                  game.isChain
                      ? 'WORD CHAIN · ${english ? 'Round' : 'รอบ'} ${chain?.round ?? 1} · ${chain?.seconds ?? game.turnSeconds}${english ? 's' : ' วิ'}'
                      : '${draw ? 'DRAW & GUESS' : 'WHO AM I?'} · ${english ? 'Turn' : 'ตา'} ${game.turnNumber}/${game.totalTurns}',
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
  const LiveTalkGamePlayers({
    super.key,
    required this.ctl,
    required this.selfId,
    required this.english,
    this.speakingIds = const {},
  });

  final LiveTalkGameController ctl;
  final String? selfId;
  final bool english;

  /// LiveKit active speakers. Their avatar pulses so the row shows who is talking.
  final Set<String> speakingIds;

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
              child: _GamePlayerCell(
                name: p.userId == selfId ? (english ? 'You' : 'คุณ') : p.name,
                score: turn?.userId == p.userId && game.phase == LiveTalkGamePhase.turn
                    ? (english ? 'draws' : 'วาด')
                    : '${p.score}',
                compact: compact,
                speaking: speakingIds.contains(p.userId),
                avatar: Stack(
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
                avatarSize: size,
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

class _GamePlayerCell extends StatelessWidget {
  const _GamePlayerCell({
    required this.avatar,
    required this.avatarSize,
    required this.name,
    required this.score,
    required this.compact,
    required this.speaking,
  });

  final Widget avatar;
  final double avatarSize;
  final String name;
  final String score;
  final bool compact;
  final bool speaking;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LiveTalkSpeakRing(speaking: speaking, size: avatarSize, child: avatar),
        const SizedBox(height: 3),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.thai(
            fontSize: compact ? 10 : 11,
            fontWeight: speaking ? FontWeight.w800 : FontWeight.w700,
            color: speaking ? GameColors.score : GameColors.ink,
          ),
        ),
        SizedBox(
          height: 8,
          child: speaking
              ? const LiveTalkVoiceBars(height: 8, color: GameColors.score)
              : const SizedBox.shrink(),
        ),
        Text(
          score,
          style: AppTheme.thai(fontSize: 10, fontWeight: FontWeight.w800, color: GameColors.score),
        ),
      ],
    );
  }
}

/// Yellow ring that breathes while [speaking]. The child keeps its own size.
class LiveTalkSpeakRing extends StatefulWidget {
  const LiveTalkSpeakRing({
    super.key,
    required this.speaking,
    required this.size,
    required this.child,
  });

  final bool speaking;
  final double size;
  final Widget child;

  @override
  State<LiveTalkSpeakRing> createState() => _LiveTalkSpeakRingState();
}

class _LiveTalkSpeakRingState extends State<LiveTalkSpeakRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.speaking) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant LiveTalkSpeakRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.speaking && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!widget.speaking && _pulse.isAnimating) {
      _pulse.animateTo(0, duration: const Duration(milliseconds: 220));
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          widget.child,
          if (widget.speaking)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  final t = reduce ? 0.65 : _pulse.value;
                  return Transform.scale(
                    scale: 1.12 + 0.10 * t,
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: GameColors.score.withValues(alpha: 0.45 + 0.5 * t),
                          width: 2.5,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Three short bars that rise and fall while someone is talking.
class LiveTalkVoiceBars extends StatefulWidget {
  const LiveTalkVoiceBars({super.key, this.height = 8, this.color = GameColors.score});

  final double height;
  final Color color;

  @override
  State<LiveTalkVoiceBars> createState() => _LiveTalkVoiceBarsState();
}

class _LiveTalkVoiceBarsState extends State<LiveTalkVoiceBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat();

  static const _phase = [0.0, 0.35, 0.7];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Container(
                width: 2.5,
                height: widget.height *
                    (reduce
                        ? 0.45 + 0.2 * i
                        : 0.35 +
                            0.65 *
                                (0.5 +
                                    0.5 *
                                        math.sin(2 * math.pi * (_c.value + _phase[i])))),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class LiveTalkDrawGame extends StatefulWidget {
  const LiveTalkDrawGame({
    super.key,
    required this.ctl,
    required this.selfId,
    required this.english,
    required this.nameOf,
    this.speakingIds = const {},
  });

  final LiveTalkGameController ctl;
  final String? selfId;
  final bool english;
  final String Function(String userId) nameOf;
  final Set<String> speakingIds;

  /// Room mic off while the Game Mic records (true), back on after (false).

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
        LiveTalkGamePlayers(
          ctl: ctl,
          selfId: widget.selfId,
          english: english,
          speakingIds: widget.speakingIds,
        ),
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
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              english ? "Talk if you like — just don't say the word" : 'พูดใบ้ได้ แต่ห้ามพูดคำตอบนะ',
              style: AppTheme.thai(fontSize: 12, fontWeight: FontWeight.w700, color: GameColors.subtitle),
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
          _GuessField(
            key: ValueKey('guess-${game.id}-${game.turnNumber}'),
            ctl: ctl,
            english: english,
            alreadyRight: turn?.guessed.contains(widget.selfId) ?? false,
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

/// Draw & Guess: guessers type the word (no Game Mic, so the room mic and
/// the answer never fight over the audio session).
class _GuessField extends StatefulWidget {
  const _GuessField({
    super.key,
    required this.ctl,
    required this.english,
    required this.alreadyRight,
  });

  final LiveTalkGameController ctl;
  final bool english;
  final bool alreadyRight;

  @override
  State<_GuessField> createState() => _GuessFieldState();
}

class _GuessFieldState extends State<_GuessField> {
  /// Same as the API's GUESS_COOLDOWN_MS.
  static const _cooldown = Duration(seconds: 2);

  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _sending = false;
  bool _coolingDown = false;
  String _wrong = '';
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final guess = _text.text.trim();
    if (guess.isEmpty || _sending || _coolingDown || widget.alreadyRight) return;
    setState(() => _sending = true);
    final result = await widget.ctl.guess(guess);
    if (!mounted) return;
    setState(() => _sending = false);
    if (result == null) return;
    final (correct, heard) = result;
    if (correct) {
      HapticFeedback.mediumImpact();
      _text.clear();
      _focus.unfocus();
      return;
    }
    HapticFeedback.lightImpact();
    _text.clear();
    setState(() {
      _wrong = heard.isEmpty ? guess : heard;
      _coolingDown = true;
    });
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(_cooldown, () {
      if (mounted) setState(() => _coolingDown = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    if (widget.alreadyRight) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: GameColors.green, borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_rounded, color: Color(0xFF1A1A1A)),
              const SizedBox(width: 8),
              Text(
                en ? "Correct! +10 · don't say it yet" : 'ถูกต้อง! +10 · อย่าเพิ่งบอกเพื่อนนะ',
                style: AppTheme.thai(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF1A1A1A)),
              ),
            ],
          ),
        ),
      );
    }
    final canSend = !_sending && !_coolingDown;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_wrong.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                en ? '"$_wrong" — not yet' : '"$_wrong" ยังไม่ใช่',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.thai(fontSize: 12.5, fontWeight: FontWeight.w700, color: GameColors.red),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  maxLength: 30,
                  textInputAction: TextInputAction.send,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.none,
                  onSubmitted: (_) => unawaited(_send()),
                  style: AppTheme.latin(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                  cursorColor: GameColors.drawAccent,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: en ? 'Type your guess in English' : 'พิมพ์คำตอบภาษาอังกฤษ',
                    hintStyle: AppTheme.thai(fontSize: 14, color: GameColors.subtitle),
                    filled: true,
                    fillColor: GameColors.seat,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: GameColors.seatBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: GameColors.seatBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: GameColors.drawAccent, width: 2),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 52,
                height: 50,
                child: FilledButton(
                  onPressed: canSend ? () => unawaited(_send()) : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.bananaYellow,
                    foregroundColor: const Color(0xFF1A1A1A),
                    disabledBackgroundColor: GameColors.seat,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1A1A1A)),
                        )
                      : Semantics(
                          label: en ? 'Send guess' : 'ส่งคำตอบ',
                          child: const Icon(Icons.send_rounded),
                        ),
                ),
              ),
            ],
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        english ? 'ASKING' : 'กำลังถาม',
                        style: AppTheme.thai(fontSize: 11, fontWeight: FontWeight.w800, color: const Color(0xFFBBD9FF)),
                      ),
                    ),
                    // Faster = more points: 15 → 10 → 5 by thirds of the turn.
                    if (!done)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: GameColors.score.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${english ? 'Now' : 'ตอนนี้'} +${turn.whoPointsAt(ctl.nowMs)}',
                          style: AppTheme.thai(fontSize: 11, fontWeight: FontWeight.w900, color: GameColors.score),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (done)
                  Text(
                    correct
                        ? 'Correct! +${turn.points ?? 10}'
                            '${turn.solvedMs != null ? ' · ${(turn.solvedMs! / 1000).round()}${english ? 's' : ' วิ'}' : ''}'
                        : "Time's up!",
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
                '${game.isDraw ? 'DRAW & GUESS' : game.isChain ? 'WORD CHAIN' : 'WHO AM I?'} · ${english ? 'GAME OVER' : 'จบเกม'}',
                style: AppTheme.thai(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: game.isDraw
                      ? GameColors.drawAccent
                      : game.isChain
                          ? GameColors.chainAccent
                          : GameColors.whoAccent,
                ),
              ),
              const SizedBox(height: 4),
              Text('Great game!', style: AppTheme.latin(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
              const SizedBox(height: 14),
              // No fixed height: big text sizes made the 1st place column
              // (avatar + name + 80 px block) overflow a 150 px box.
              SizedBox(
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
                              mainAxisSize: MainAxisSize.min,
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

  /// Word Chain: 15 (normal) or 12 (hard) to start; both drop to 5.
  int _chainSecs = 15;

  /// Word Chain: players may also type (when STT does not hear them).
  bool _chainTyping = true;

  /// Word sets (check marks). At least one stays ticked.
  final Set<String> _levels = {'A1'};
  bool _busy = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final en = widget.english;
    final draw = _type == LiveTalkGameType.draw;
    final chain = _type == LiveTalkGameType.chain;
    final secs = draw ? _drawSecs : chain ? _chainSecs : _whoSecs;
    final options = draw ? const [30, 45, 60] : chain ? const [15, 12] : const [60, 90, 120];
    String secsLabel(int s) => chain
        ? (s == 15
            ? (en ? 'Normal 15→5s' : 'ปกติ 15→5 วิ')
            : (en ? 'Hard 12→5s' : 'ท้าทาย 12→5 วิ'))
        : '$s ${en ? 's' : 'วิ'}';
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
      // Three games: scrolls on short phones.
      child: SingleChildScrollView(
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
                en ? 'One draws, others type the word · 2 turns each' : 'คนหนึ่งวาด ที่เหลือพิมพ์ทาย · คนละ 2 ตา',
                GameColors.drawAccent, Icons.brush_rounded),
            gameCard(LiveTalkGameType.who, 'Who Am I?',
                en ? 'Ask Yes/No questions to find your card · faster = more points' : 'ถาม Yes/No หาว่าตัวเองเป็นใคร · ยิ่งเร็วยิ่งได้คะแนนเยอะ',
                GameColors.whoAccent, Icons.person_search_rounded),
            gameCard(LiveTalkGameType.chain, 'Word Chain',
                en
                    ? 'Say a word that starts with the last letter · 2 hearts · faster every round'
                    : 'พูดคำที่ขึ้นต้นด้วยตัวสุดท้ายของคำก่อน · 2 หัวใจ · ยิ่งเล่นยิ่งเร็ว',
                GameColors.chainAccent, Icons.link_rounded),
            if (!chain) Row(
              children: [
                Expanded(
                  child: Text(en ? 'Words' : 'คำศัพท์',
                      style: AppTheme.thai(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
                for (final level in const ['A1', 'A2'])
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: FilterChip(
                      label: Text(level),
                      selected: _levels.contains(level),
                      showCheckmark: true,
                      onSelected: (on) => setState(() {
                        if (on) {
                          _levels.add(level);
                        } else if (_levels.length > 1) {
                          _levels.remove(level);
                        }
                      }),
                    ),
                  ),
              ],
            ),
            if (!chain) const SizedBox(height: 8),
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
                      label: Text(secsLabel(s)),
                      selected: secs == s,
                      onSelected: (_) => setState(() {
                        if (draw) {
                          _drawSecs = s;
                        } else if (chain) {
                          _chainSecs = s;
                        } else {
                          _whoSecs = s;
                        }
                      }),
                    ),
                  ),
              ],
            ),
            if (chain)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      en ? 'Typed answers too' : 'ให้พิมพ์ตอบได้ด้วย',
                      style: AppTheme.thai(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  Switch(
                    value: _chainTyping,
                    onChanged: (on) => setState(() => _chainTyping = on),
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
                      final error = await widget.ctl.start(
                        _type,
                        secs,
                        levels: [
                          for (final l in const ['A1', 'A2'])
                            if (_levels.contains(l)) l,
                        ],
                        typing: _chainTyping,
                      );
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
                '${en ? 'Start' : 'เริ่ม'} ${draw ? 'Draw & Guess' : chain ? 'Word Chain' : 'Who Am I?'}',
                style: AppTheme.thai(fontSize: 16, fontWeight: FontWeight.w900, color: const Color(0xFF1A1A1A)),
              ),
            ),
          ],
        ),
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
