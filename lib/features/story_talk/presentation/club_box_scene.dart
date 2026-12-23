import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../ui_v2/presentation/flutter_celebration/cast_rig.dart';
import '../../ui_v2/presentation/flutter_celebration/celebrate_teacher.dart';
import '../../ui_v2/presentation/flutter_celebration/film_gfx.dart';
import '../domain/club_box_story.dart';
import 'story_art.dart';
import 'story_talk_story.dart';

/// Film seconds of each beat, then the lengths of the scenes in the chat.
abstract final class ClubBoxBeat {
  static const push = 1.0;
  static const stop = 2.0;
  static const shake = 2.15;
  static const burst = 3.6;
  static const fall = 4.55;
  static const inBox = 4.85;
  static const cake = 5.7;
  static const ask = 6.2;
  static const chat = 7.7;

  /// Bogy tries the learner's hobby: how long, and when it goes wrong.
  static const tryOut = 3.0;
  static const crash = 1.75;

  /// From Capy's pull until Teacher B stands on his feet.
  static const land = .95;
}

/// Everything the painter needs besides the clock.
abstract class ClubBoxState extends StoryTalkStory with StoryPanelCamera {
  /// Bogy: 0 holds the cake, 1 asks about the learner, 2 points at Capy.
  int scene = 0;

  /// The learner does not like baking.
  bool dislikes = false;

  /// What Bogy tries out; null for a hobby he has no gear for.
  ClubHobby? hobby = ClubHobby.hiking;

  /// Clock times. [notYet] is finite, so easing from it is 0 and not NaN.
  static const notYet = 1e9;
  double boomAt = notYet;
  double tryAt = notYet;
  double biteAt = notYet;

  /// When Capy pulled Teacher B out of the box.
  double? endAt;
}

const _w = storyWidth, _gy = storyGround, _floor = _gy - 130;
const _boxX = 535.0, _boxW = 430.0, _boxH = 330.0, _rim = _gy - _boxH;
const _bogyX = 850.0, _bogyK = .92;
const _capyX = 175.0, _capyY = _gy - 84, _capyK = .74;
const _beeX = 525.0, _beeK = .9;

/// How far down the box Teacher B is stuck.
const _feetY = _rim - 172;
const _hook = [500.0, _rim + 26], _pailAt = [345.0, _gy - 84];

const _down = [.24, -.12, 0.0];
const _up = [2.5, .3, 0.0];
const _show = [.75, 1.0, 0.0];
const _out = [1.5, .3, 0.0];

double _sin(double x) => math.sin(x);

// ─── Still art, recorded once ────────────────────────────────────────────

void _poly(Canvas c, List<Offset> points, int color) =>
    c.drawPath(Path()..addPolygon(points, true), artFill(color));

final ui.Picture _clubhouse = artRecord((c) {
  c.drawRect(
    const Rect.fromLTWH(storyLeft, -500, storySpan, _floor + 500),
    Paint()
      ..shader = ui.Gradient.linear(
          const Offset(0, -500),
          const Offset(0, _floor),
          const [Color(0xFFDDB27C), Color(0xFFF2D6A8)]),
  );
  for (var y = -440.0; y < _floor; y += 130) {
    c.drawRect(Rect.fromLTWH(storyLeft, y, storySpan, 6), artFill(0x29965F2D));
  }
  c.drawRect(const Rect.fromLTWH(storyLeft, _floor, storySpan, 1700),
      artFill(0xFFB97F4B));
  for (var i = 0; i < 7; i++) {
    c.drawRect(
        Rect.fromLTWH(
            storyLeft, _floor + 30 + i * i * 22 + i * 40, storySpan, 5),
        artFill(0xFFA97040));
  }
  c.drawRect(const Rect.fromLTWH(storyLeft, _floor - 30, storySpan, 30),
      artFill(0xFF8F5C33));
  // Window on the mountains.
  artBox(c, 610, 560, 400, 400, 24, 0xFF8F5C33);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(
      const Rect.fromLTWH(632, 582, 356, 356), const Radius.circular(12)));
  c.drawRect(const Rect.fromLTWH(632, 582, 356, 356), artFill(0xFFA9DDF2));
  artOval(c, 920, 650, 34, 34, 0xFFFFE27A);
  _poly(c, const [Offset(600, 900), Offset(740, 690), Offset(860, 900)],
      0xFF6FA7B8);
  _poly(
      c,
      const [
        Offset(712, 732),
        Offset(740, 690),
        Offset(764, 732),
        Offset(738, 748),
      ],
      0xFFFFFFFF);
  _poly(c, const [Offset(760, 920), Offset(900, 740), Offset(1040, 920)],
      0xFF5B93A6);
  artOval(c, 810, 990, 300, 120, 0xFF7DBB5E);
  c.restore();
  c.drawRect(const Rect.fromLTWH(802, 580, 16, 360), artFill(0xFF8F5C33));
  // Treasure map.
  artBox(c, 90, 620, 340, 250, 10, 0xFFFFF3D2);
  final trail = Path()
    ..moveTo(140, 820)
    ..quadraticBezierTo(190, 680, 260, 750)
    ..quadraticBezierTo(320, 810, 372, 690);
  for (final metric in trail.computeMetrics()) {
    for (var at = 0.0; at < metric.length; at += 36) {
      c.drawPath(metric.extractPath(at, at + 20),
          artLine(8, 0xFFD8864A)..strokeCap = StrokeCap.butt);
    }
  }
  artPoly(c, const [Offset(354, 666), Offset(390, 702)], 12, 0xFFE9503F);
  artPoly(c, const [Offset(390, 666), Offset(354, 702)], 12, 0xFFE9503F);
  _poly(c, const [Offset(160, 730), Offset(184, 680), Offset(208, 730)],
      0xFF7DBB5E);
  artBox(c, 230, 330, 620, 130, 20, 0xFF2F7A5B);
  // Flags, wall to wall.
  for (var x0 = -210 - 1500.0 * 2; x0 < 5000; x0 += 1500) {
    c.drawPath(
      Path()
        ..moveTo(x0, 160)
        ..quadraticBezierTo(x0 + 750, 330, x0 + 1500, 160),
      artLine(6, 0xFF8F5C33),
    );
    for (var i = 0; i < 13; i++) {
      final u = (i + .5) / 13, x = x0 + 1500 * u, y = 160 + 340 * u * (1 - u);
      _poly(
          c,
          [Offset(x - 38, y - 4), Offset(x + 38, y - 4), Offset(x, y + 70)],
          const [0xFFE9503F, 0xFFFFC21A, 0xFF4FA8E8, 0xFF4FB08A][i % 4]);
    }
  }
  artOval(c, 540, _gy + 30, 600, 92, 0xFF3E8C6B);
  artOval(c, 540, _gy + 26, 530, 74, 0xFF56A884);
});

// ─── Club gear, each drawn around its own middle ─────────────────────────

enum _Gear { skate, surf, wheel, pad, ball, boot, bowl, pin, pack }

final _gearArt = <_Gear, ui.Picture>{
  _Gear.skate: artRecord((c) {
    for (final x in const [-92.0, 92.0]) {
      artOval(c, x, 28, 24, 24, 0xFF2E211B);
      artOval(c, x, 28, 10, 10, 0xFFFFC21A);
    }
    for (final (dy, k, width, color) in const [
      (0.0, 1.0, 30.0, 0xFFC23E30),
      (-5.0, .96, 16.0, 0xFFF0604D),
    ]) {
      c.drawPath(
        Path()
          ..moveTo(-158 * k, -16 + dy)
          ..quadraticBezierTo(-130 * k, 2 + dy, -100, 2 + dy)
          ..lineTo(100, 2 + dy)
          ..quadraticBezierTo(130 * k, 2 + dy, 158 * k, -16 + dy),
        artLine(width, color),
      );
    }
  }),
  _Gear.surf: artRecord((c) {
    c.drawPath(
      Path()
        ..moveTo(0, -300)
        ..cubicTo(100, -180, 90, 180, 34, 290)
        ..lineTo(-34, 290)
        ..cubicTo(-90, 180, -100, -180, 0, -300),
      artFill(0xFF2F7DB8),
    );
    c.drawPath(
      Path()
        ..moveTo(0, -282)
        ..cubicTo(84, -170, 76, 170, 26, 276)
        ..lineTo(-26, 276)
        ..cubicTo(-76, 170, -84, -170, 0, -282),
      artFill(0xFF5BB8F0),
    );
    artBox(c, -9, -268, 18, 536, 9, 0xFFFFF6DC);
    artBox(c, -70, -120, 140, 24, 10, 0xFFFFC21A);
    artBox(c, -70, -70, 140, 24, 10, 0xFFFFC21A);
  }),
  _Gear.wheel: artRecord((c) {
    c.drawCircle(Offset.zero, 118, artLine(26, 0xFF2E211B));
    c.drawCircle(Offset.zero, 100, artLine(7, 0xFFC9CED6));
    for (var i = 0; i < 6; i++) {
      final spoke = Offset.fromDirection(i * math.pi / 6, 100);
      c.drawLine(spoke, -spoke, artLine(7, 0xFFC9CED6));
    }
    artOval(c, 0, 0, 20, 20, 0xFFF0604D);
  }),
  _Gear.pad: artRecord((c) {
    c.drawPath(
      Path()
        ..moveTo(-70, -48)
        ..lineTo(70, -48)
        ..cubicTo(130, -48, 140, 76, 100, 76)
        ..cubicTo(70, 76, 66, 34, 40, 34)
        ..lineTo(-40, 34)
        ..cubicTo(-66, 34, -70, 76, -100, 76)
        ..cubicTo(-140, 76, -130, -48, -70, -48),
      artFill(0xFF5A4DB8),
    );
    artBox(c, -80, -18, 44, 14, 5, 0xFFFFFFFF);
    artBox(c, -65, -33, 14, 44, 5, 0xFFFFFFFF);
    artOval(c, 50, -2, 12, 12, 0xFFFFC21A);
    artOval(c, 78, -20, 12, 12, 0xFFF0604D);
  }),
  _Gear.ball: artRecord((c) {
    artOval(c, 0, 0, 62, 62, 0xFFE57F2B);
    final seam = artLine(6, 0xFF8A4513);
    c.drawCircle(Offset.zero, 59, seam);
    c.drawPath(
      Path()
        ..moveTo(-60, 0)
        ..lineTo(60, 0)
        ..moveTo(0, -60)
        ..lineTo(0, 60)
        ..moveTo(-42, -42)
        ..quadraticBezierTo(-6, 0, -42, 42)
        ..moveTo(42, -42)
        ..quadraticBezierTo(6, 0, 42, 42),
      seam,
    );
  }),
  _Gear.boot: artRecord((c) {
    c.drawPath(
      Path()
        ..moveTo(-58, -84)
        ..lineTo(26, -84)
        ..lineTo(30, -6)
        ..quadraticBezierTo(98, -2, 98, 52)
        ..lineTo(-58, 52)
        ..close(),
      artFill(0xFFA8652E),
    );
    artBox(c, -68, 44, 174, 26, 10, 0xFF4A2C1E);
    artBox(c, -66, -96, 100, 28, 12, 0xFFE8C79A);
    for (final y in const [-48.0, -22.0]) {
      artPoly(c, [Offset(0, y), Offset(34, y - 6)], 8, 0xFFFFC21A);
    }
  }),
  _Gear.bowl: artRecord((c) {
    const rim = Rect.fromLTRB(-104, -114, 104, 94);
    c.drawPath(Path()..addArc(rim, math.pi, math.pi), artFill(0xFFE9EDF2));
    c.drawPath(
      Path()
        ..addArc(rim, -1.1, 1.1)
        ..quadraticBezierTo(70, -40, 47, -102),
      artFill(0xFFC5CDD8),
    );
    artBox(c, -122, -22, 244, 24, 12, 0xFFAEB8C6);
  }),
  _Gear.pin: artRecord((c) {
    artBox(c, -160, -13, 320, 26, 13, 0xFF8F5C33);
    artBox(c, -108, -34, 216, 68, 24, 0xFFE3B277);
  }),
  _Gear.pack: artRecord((c) {
    artBox(c, -170, -300, 340, 90, 45, 0xFFF0A33A);
    artOval(c, -128, -255, 30, 30, 0xFFD98A22);
    artBox(c, -160, -225, 320, 400, 70, 0xFF3F9B6E);
    artBox(c, -118, -10, 236, 140, 36, 0xFF2F7A5B);
    artBox(c, -160, -140, 320, 26, 8, 0xFF2F7A5B);
    artBox(c, -18, -150, 36, 50, 10, 0xFFFFC21A);
  }),
};

/// Where everything ends up: x, y, turn, size, in the box?, throw height, delay.
const _heapOf = <(_Gear, double, double, double, double, bool, double, double)>[
  (_Gear.surf, 690, _gy - 470, .3, .8, true, 700, .1),
  (_Gear.wheel, 400, _gy - 372, 0, .8, true, 900, .2),
  (_Gear.pack, 610, _gy - 300, -.12, .5, true, 500, 0),
  (_Gear.pin, 440, _gy - 330, -.7, .8, true, 800, .3),
  (_Gear.skate, 675, _gy - 20, 0, .72, false, 850, .15),
  (_Gear.ball, 385, _gy - 34, .4, .8, false, 1100, .25),
  (_Gear.pad, 988, _gy - 34, -.2, .72, false, 950, .05),
];

// ─── Painter ─────────────────────────────────────────────────────────────

class ClubBoxPainter extends CustomPainter {
  ClubBoxPainter({
    required this.film,
    required this.clock,
    required this.state,
  });

  /// Film seconds: where we are in the story.
  final double film;

  /// Free-running seconds: breathing, blinking, reactions.
  final double clock;
  final ClubBoxState state;

  /// Just past the right edge of the picture, also on a tablet.
  double _offRight = 1500;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final unit = storyUnit(size);
    _offRight = math.max(1500, size.width / unit / 2 + 540 + 250);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(unit);
    canvas.translate((size.width / unit - _w) / 2, 0);
    _paintAll(canvas, size.height / unit);
    canvas.restore();
  }

  void _paintAll(Canvas c, double height) {
    final t = film;
    final end = state.endAt;
    final e = end == null ? -1.0 : clock - end;
    final ease = state.panelEase(clock);
    double hit(double at, [double d = .3]) =>
        at > 0 && at < d && !state.still ? (1 - at / d) * 20 : 0;
    final shake = hit(e - ClubBoxBeat.land) +
        (state.chatting
            ? hit(clock - state.tryAt - ClubBoxBeat.crash) +
                hit(clock - state.boomAt)
            : hit(t - ClubBoxBeat.burst, .4) + hit(t - ClubBoxBeat.inBox));

    c.save();
    c.translate(_w / 2 + _sin(clock * 90) * shake,
        filmLerp(height * .73, height * .63, ease) + _sin(clock * 70) * shake);
    c.scale(filmLerp(.96, 1, ease));
    c.translate(-540, -_gy);
    c.drawPicture(_clubhouse);
    artLabel(c, 'ADVENTURE CLUB', const Offset(540, 395), 60,
        const Color(0xFFFFF6DC));
    if (e >= 0) {
      _reelIn(c, e);
    } else if (state.chatting) {
      _chat(c);
    } else {
      _film(c, t);
    }
    c.restore();
  }

  // ─── Things ─────────────────────────────────────────────────────────────

  /// Draws around ([x], [y]), turned about a point [pivot] above it.
  void _at(Canvas c, double x, double y, double turn, void Function() draw,
      {double pivot = 0, double scale = 1}) {
    c.save();
    c.translate(x, y - pivot);
    c.rotate(turn);
    c.translate(0, pivot);
    c.scale(scale);
    draw();
    c.restore();
  }

  void _gear(Canvas c, _Gear gear, double x, double y, double turn,
          double scale) =>
      _at(c, x, y, turn, () => c.drawPicture(_gearArt[gear]!), scale: scale);

  /// The gear [u] seconds after it flew out of the box.
  void _heap(Canvas c, double u, {required bool inBox, _Gear? hide}) {
    for (final (gear, x, y, turn, size, inside, height, delay) in _heapOf) {
      final k = u - delay;
      if (inside != inBox || gear == hide || k <= 0) continue;
      final e = filmClamp(k);
      final bounce =
          k > 1 ? 26 * _sin((k - 1) * 9).abs() * math.exp(-(k - 1) * 5) : 0;
      _gear(
        c,
        gear,
        filmLerp(_boxX, x, e),
        filmLerp(_gy - 220, y, e) - height * 4 * e * (1 - e) - bounce,
        turn + (1 - e) * 9 * (x > _boxX ? 1 : -1),
        size * filmLerp(.6, 1, filmClamp(e * 4)),
      );
    }
  }

  void _crateBack(Canvas c, double x) =>
      artBox(c, x - _boxW / 2 + 6, _rim - 10, _boxW - 12, 120, 10, 0xFF5E3A1D);

  void _crate(Canvas c, double x, [double bulge = 0]) {
    final left = x - _boxW / 2, right = left + _boxW, b = bulge * 34;
    c.drawPath(
      Path()
        ..moveTo(left, _rim)
        ..lineTo(right, _rim)
        ..quadraticBezierTo(right + b, _rim + _boxH / 2, right, _gy)
        ..lineTo(left, _gy)
        ..quadraticBezierTo(left - b, _rim + _boxH / 2, left, _rim),
      artFill(0xFFC68A4C),
    );
    for (final i in const [1, 2]) {
      c.drawRect(Rect.fromLTWH(left, _rim + i * _boxH / 3, _boxW, 7),
          artFill(0x595E3A1D));
    }
    artBox(c, left, _rim, 44, _boxH, 6, 0xFFA66D36);
    artBox(c, right - 44, _rim, 44, _boxH, 6, 0xFFA66D36);
    artBox(c, left - 12, _rim - 4, _boxW + 24, 40, 10, 0xFFA66D36);
    _at(c, x, _rim + _boxH * .58, -.04, () {
      artBox(c, -112, -46, 224, 92, 16, 0xFFFFF6DC);
      artLabel(c, 'CLUB', Offset.zero, 62, const Color(0xFF2F7A5B));
    });
  }

  void _lid(Canvas c, double x, double y, double turn) =>
      _at(c, x, y, turn, () {
        artBox(c, -245, -26, 490, 52, 14, 0xFFA66D36);
        artBox(c, -245, -26, 490, 18, 9, 0xFFC68A4C);
      });

  void _pail(Canvas c) {
    _poly(
        c,
        const [
          Offset(292, _gy - 96),
          Offset(398, _gy - 96),
          Offset(384, _gy + 6),
          Offset(306, _gy + 6),
        ],
        0xFF4FA8E8);
    artOval(c, 345, _gy - 96, 53, 13, 0xFFCDEBFB);
  }

  void _cake(
      Canvas c, CastPose pose, double x, double y, double size, double puff) {
    final hand = castHandAt('bogie', pose, x, y, _bogyK, 'L', 50);
    c.save();
    c.translate(hand[0] + 14, hand[1] - 2);
    c.scale(.92 * size * (1 + puff * .35), .92 * size * (1 + puff * .5));
    artBox(c, -105, -10, 210, 20, 10, 0xFFDCE3EA);
    artBox(c, -84, -104, 168, 98, 18, 0xFFE8A765);
    artBox(c, -84, -62, 168, 18, 0, 0xFFFFF6E8);
    artBox(c, -92, -126, 184, 44, 20, 0xFFFF9DB5);
    for (final x in const [-62.0, -14.0, 38.0]) {
      artBox(c, x, -100, 28, 44, 14, 0xFFFF9DB5);
    }
    artOval(c, 0, -142, 22, 22, 0xFFE9503F);
    c.drawPath(
      Path()
        ..moveTo(0, -160)
        ..quadraticBezierTo(8, -186, 26, -190),
      artLine(6, 0xFF4FB08A),
    );
    c.restore();
  }

  void _splash(Canvas c, double x, double y, double u) {
    if (u < 0 || u > .8) return;
    for (var i = 0; i < 26; i++) {
      final at = Offset.fromDirection(i * 2.4, (340 + (i * 97) % 420) * u);
      final r = (16 + (i * 7) % 24) * (1 - u);
      artOval(c, x + at.dx, y + at.dy + 900 * u * u, r, r,
          const [0xFFFFF6E8, 0xFFFF9DB5, 0xFFE8A765][i % 3]);
    }
  }

  static const _creamTime = 2.6;

  /// The cake all over Bogy's face, sliding off.
  void _cream(Canvas c, double x, double y, double u) {
    if (u < 0 || u > _creamTime) return;
    final slide = filmClamp((u - 1.3) / 1.3);
    final fade = 1 - artSeg(u, _creamTime - .4, _creamTime);
    c.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: fade));
    c.translate(x, y + 60 * slide);
    for (final (a, b, r) in const [
      (-86.0, -10.0, 50.0),
      (-30.0, -58.0, 56.0),
      (44.0, -52.0, 56.0),
      (92.0, 0.0, 48.0),
      (56.0, 66.0, 54.0),
      (-10.0, 78.0, 58.0),
      (-66.0, 56.0, 50.0),
      (0.0, 8.0, 74.0),
    ]) {
      artOval(c, a, b, r, r * (1 + .3 * slide), 0xFFFFF6E8);
    }
    for (final (a, b) in const [(-70.0, -40.0), (70.0, 36.0), (20.0, -80.0)]) {
      artOval(c, a, b, 20, 18, 0xFFFF9DB5);
    }
    for (final d in const [-1.0, 1.0]) {
      artOval(c, d * 38, -4, 25, 30, 0xFFFFFFFF);
      if (clock % 1.3 >= .12) artOval(c, d * 38, -2, 12, 16, 0xFF2E211B);
    }
    artOval(c, 0, 58, 18, 6 + 26 * state.mouth, 0xFF6A2B2B);
    artOval(c, 26, -112, 24, 24, 0xFFE9503F);
    c.restore();
  }

  void _plaster(Canvas c, double x, double y) => _at(c, x, y, -.5, () {
        artBox(c, -36, -13, 72, 26, 13, 0xFFFFE3C2);
        artBox(c, -13, -13, 26, 26, 3, 0xFFE8B98A);
      });

  // ─── Characters ─────────────────────────────────────────────────────────

  CastPose _rest() => CastPose(blush: .3, noShadow: true, brows: .7);
  CelebrateTeacherPose _bee() => CelebrateTeacherPose(
        handL: 'open',
        handR: 'open',
        armL: _down,
        armR: _down,
        mood: 'x',
        noShadow: true,
        blink: clock % 3.4 < .12 ? 1 : 0,
      );

  void _drawBogy(Canvas c, CastPose pose, double x, double y,
          [double turn = 0]) =>
      _at(c, x, y, turn,
          () => paintPuppet(FilmGfx(c), 'bogie', clock, pose, 0, 0, _bogyK));
  void _drawBee(Canvas c, CelebrateTeacherPose pose, double x, double y,
          [double turn = 0, double pivot = 0]) =>
      _at(c, x, y, turn,
          () => paintCelebrateTeacher(FilmGfx(c), clock, pose, 0, 0, _beeK),
          pivot: pivot);

  List<double> _footL(double f, double h) => [0, -h * math.max(0, _sin(f)), 0];
  List<double> _footR(double f, double h) => [0, -h * math.max(0, -_sin(f)), 0];
  void _walk(CastPose pose, double f, [double h = 60]) => pose
    ..footL = _footL(f, h)
    ..footR = _footR(f, h);

  void _shade(Canvas c, double x) => c.drawOval(
      Rect.fromCenter(center: Offset(x, _gy + 6), width: 330, height: 42),
      Paint()..color = const Color.fromRGBO(40, 40, 20, .2));

  /// Nothing surprises Capy. [pull] bends the rod, [hook] is the end of the
  /// line, and [boot] 1 is the boot that landed on Capy's head.
  void _capy(
    Canvas c, {
    required List<double> hook,
    required double boot,
    double pull = 0,
    double tight = 0,
    double glint = 0,
    double grin = 0,
  }) {
    artBox(c, _capyX - 118, _gy - 92, 236, 96, 14, 0xFFA66D36);
    artBox(c, _capyX - 118, _gy - 92, 236, 22, 10, 0xFFC68A4C);
    final pose = CastPose(
      armL: const [.35, .6, 0],
      armR: const [1.05, .75, 0],
      jig: .02 * _sin(clock * 1.8),
      headTilt: .02 * _sin(clock * 1.1),
      mouth: grin,
      glint: glint,
      noShadow: true,
    );
    paintPuppet(FilmGfx(c), 'copy', clock, pose, _capyX, _capyY, _capyK);
    final [hx, hy] = castHandAt('copy', pose, _capyX, _capyY, _capyK, 'R', 20);
    final tx = hx + 150 + 60 * pull,
        ty = hy - 330 + 190 * pull + pull * _sin(clock * 38) * 5;
    c.drawPath(
      Path()
        ..moveTo(hx - 34, hy + 74)
        ..quadraticBezierTo(hx + 40, hy - 170 - 60 * pull, tx, ty),
      artLine(13, 0xFF6B4226),
    );
    artOval(c, hx - 10, hy + 26, 20, 20, 0xFF4A5568);
    artOval(c, hx + 2, hy + 2, 21, 19, 0xFF6B4633);
    final slack = 60 * (1 - math.max(pull, tight));
    c.drawPath(
      Path()
        ..moveTo(tx, ty)
        ..quadraticBezierTo((tx + hook[0]) / 2 + slack * .4,
            (ty + hook[1]) / 2 + slack, hook[0], hook[1]),
      artLine(4.5, 0xFFFFFFFF),
    );
    if (boot <= 0) return;
    final u = filmClamp(boot);
    _gear(
      c,
      _Gear.boot,
      filmLerp(_boxX, _capyX + 4, u),
      filmLerp(_gy - 300, _capyY - 560 * _capyK + 14, u) - 2400 * u * (1 - u),
      (1 - u) * -9 - .08,
      .82,
    );
  }

  /// Everything above the rim; the box hides the rest.
  void _aboveRim(Canvas c, void Function() draw) {
    c.save();
    c.clipRect(const Rect.fromLTRB(
        storyLeft, -4000, storyLeft + storySpan, _rim + 10));
    draw();
    c.restore();
  }

  /// Teacher B head first in the box: only his legs show.
  void _feet(Canvas c, double y, double kick) => _aboveRim(c, () {
        final b = _bee()
          ..footL = _footL(clock * kick, 46)
          ..footR = _footR(clock * kick, 46)
          ..armL = const [2.7, .1, 0]
          ..armR = const [2.7, .1, 0]
          ..eyes = 'wide';
        _drawBee(c, b, _beeX, y, math.pi + .1 * _sin(clock * kick * .5));
      });

  // ─── Opening film ───────────────────────────────────────────────────────

  void _film(Canvas c, double t) {
    final o = _rest();
    final u = t - ClubBoxBeat.burst, open = u >= 0;
    final moving = t < ClubBoxBeat.stop;
    final slide = 1 -
        filmClamp(
            (t - ClubBoxBeat.push) / (ClubBoxBeat.stop - ClubBoxBeat.push));
    final box = filmLerp(_boxX, _offRight + 200, slide * slide);
    final shaking = t > ClubBoxBeat.shake && !open
        ? filmClamp((t - ClubBoxBeat.shake) / .9)
        : 0.0;
    final bx = box + shaking * _sin(t * 62) * 9;

    if (!open) _pail(c);
    if (open) {
      _crateBack(c, bx);
      _heap(c, u, inBox: true);
    }
    if (t > ClubBoxBeat.fall) {
      final f = (t - ClubBoxBeat.fall) / (ClubBoxBeat.inBox - ClubBoxBeat.fall);
      final settle =
          f > 1 ? 22 * _sin((f - 1) * 12) * math.exp(-(f - 1) * 3) : 0;
      _feet(c, filmLerp(_gy - 2300, _feetY, filmClamp(f * f)) + settle, 13);
    }
    c.save();
    c.translate(0, shaking * _sin(t * 31).abs() * -14);
    _crate(c, bx, shaking * (.6 + .4 * _sin(t * 24)));
    if (!open) {
      _lid(c, bx, _rim - 16 - shaking * _sin(t * 38).abs() * 22,
          shaking * _sin(t * 44) * .05);
    }
    c.restore();
    if (open && u < 1.2) {
      _lid(c, _boxX + 500 * u, _rim - 2600 * u + 900 * u * u, u * 9);
    }

    // Bogy pushes the box in, enjoys the shaking, and only sees flying gear.
    final px = math.max(_bogyX, box + 315);
    final withCake = t > ClubBoxBeat.cake;
    if (moving) {
      _walk(o, t * 26);
      o
        ..armL = const [1.5, .1, 0]
        ..armR = const [-.9, -.5, 0]
        ..look = const [-.8, 0]
        ..smile = 'grin';
    } else if (!open) {
      final arms = artMix(_down, [1.6 + .15 * _sin(t * 18), 1.3, 0],
          artSeg(t, ClubBoxBeat.shake, ClubBoxBeat.shake + .3));
      o
        ..armL = arms
        ..armR = arms
        ..look = const [-.8, .4]
        ..smile = 'grin'
        ..eyes = 'happy';
    } else if (u < 1.6) {
      final arms =
          artMix(_down, _up, filmSs(u / .15) * (1 - artSeg(u, 1.2, 1.6)));
      o
        ..armL = arms
        ..armR = arms
        ..eyes = 'wide'
        ..smile = 'o'
        ..mouth = .7
        ..brows = 1.8
        ..look = const [0, -1];
    }
    if (withCake) {
      o
        ..armL = artMix(
            _down, _show, artSeg(t, ClubBoxBeat.cake, ClubBoxBeat.cake + .3))
        ..mouth = state.mouth
        ..smile = 'grin';
    }
    _shade(c, px);
    _drawBogy(
        c,
        o,
        px,
        _gy,
        moving
            ? -.16 * (1 - artSeg(t, ClubBoxBeat.stop - .2, ClubBoxBeat.stop))
            : 0);
    if (withCake) {
      _cake(c, o, px, _gy, artOutBack((t - ClubBoxBeat.cake) / .35), 0);
    }
    _capy(c,
        hook: open ? artMix(_pailAt, _hook, artSeg(u, .1, .7)) : _pailAt,
        boot: (u - .1) / 1.1);
    if (open) _heap(c, u, inBox: false);
    if (u >= .6) return;

    // Teacher B waves, worries, and is blown out of the picture.
    final up = open ? u / .5 : 0.0;
    final b = _bee()
      ..look = moving ? const [.8, 0] : const [.2, .3]
      ..mouth = .2;
    if (t > .2 && t < ClubBoxBeat.push) {
      b.armR = [2.3 + .25 * _sin(t * 12), .3, 0];
    }
    if (shaking > 0) {
      b
        ..eyes = 'wide'
        ..mouth = .4
        ..crouch = 6 * _sin(t * 20).abs()
        ..armL = const [1.4, 1.5, 0]
        ..armR = const [1.4, 1.5, 0];
    }
    if (open) {
      b
        ..armL = _out
        ..armR = _out
        ..eyes = 'wide'
        ..mouth = .9;
    } else {
      _shade(c, _beeX);
    }
    _drawBee(c, b, _beeX + 60 * up, _gy - 2400 * up, up * 5, 320);
  }

  // ─── The talk ───────────────────────────────────────────────────────────

  void _chat(Canvas c) {
    final o = _rest();
    final n = state.scene;
    final since = clock - state.reactAt;
    final boom = clock - state.boomAt;
    final a = clock - state.tryAt;
    final bite = clock - state.biteAt;
    final acting = a >= 0 && a < ClubBoxBeat.tryOut;
    final hold = n == 0 && boom < 0;
    var hop = 0.0;
    o
      ..mouth = state.mouth
      ..brows = .8 + .4 * _sin(clock * .8)
      ..crouch = 3 + 3 * _sin(clock * 2.1);
    final pull =
        bite > 0 ? filmClamp(bite / .3) * (.75 + .25 * _sin(clock * 9)) : 0.0;
    final jx = pull * _sin(clock * 55) * 5;
    final taken = acting && a < 2.15
        ? switch (state.hobby) {
            ClubHobby.skating => _Gear.skate,
            ClubHobby.surfing => _Gear.surf,
            ClubHobby.hiking => _Gear.pack,
            null => _Gear.ball,
          }
        : null;

    _crateBack(c, _boxX + jx);
    _heap(c, 99, inBox: true, hide: taken);
    _feet(c, _feetY - 30 * pull, bite > 0 ? 24 : 7);
    _crate(c, _boxX + jx);

    if (hold) {
      o
        ..armL = _show
        ..look = const [-.1, .1]
        ..smile = 'grin';
    }
    if (n == 1) {
      final arms = [.7, .9 + .06 * _sin(clock * 5), 0.0];
      o
        ..armL = arms
        ..armR = arms;
    }
    if (n == 2) {
      o
        ..look = const [-.9, .3]
        ..armL = [1.35 + .04 * _sin(clock * 5), .05, 0]
        ..headTilt = -.05;
    }
    if (state.listening) {
      o
        ..look = const [0, .1]
        ..headTilt = .1
        ..brows = 1.4;
    }
    if (since >= 0 && since < .9 && !acting && bite < 0) {
      final e = filmSs(since / .2) * filmSs((.9 - since) / .3);
      if (n == 0 && state.dislikes) {
        o
          ..eyes = 'wide'
          ..smile = 'o';
      } else {
        o.eyes = 'happy';
        hop = -70 * _sin(since * math.pi / .45).abs() * (1 - since);
      }
      if (!hold) o.armL = artMix(o.armL, _up, e);
      o.armR = artMix(_down, _up, e);
    }
    if (boom >= 0 && boom < 1.2) {
      final arms = artMix(_out, _down, artSeg(boom, .6, 1.2));
      o
        ..armL = arms
        ..armR = arms;
    }
    if (bite > 0) {
      final arms = [1.7 + .1 * _sin(clock * 20), 1.4, 0.0];
      o
        ..eyes = 'wide'
        ..smile = 'grin'
        ..brows = 1.8
        ..look = const [-.9, .2]
        ..armL = arms
        ..armR = arms;
    }
    if (acting) {
      _tryOut(c, o, a);
    } else {
      _shade(c, _bogyX);
      _drawBogy(c, o, _bogyX, _gy + hop);
      if (hold) {
        // The cake swells just before it goes off.
        final w = boom + .7;
        _cake(c, o, _bogyX, _gy + hop, 1,
            w > 0 ? w / .7 * (.7 + .3 * _sin(clock * 40)) : 0);
      }
    }
    _cream(c, _bogyX, _gy + hop - 590 * _bogyK, boom);
    _splash(c, _bogyX - 130, _gy - 420, boom);
    if (a > 2.15) {
      _plaster(c, _backFrom(a) + 60, _gy + hop - 555 * _bogyK);
      artDizzy(c, _bogyX, _gy - 760 * _bogyK, a - 2.6, 1.6);
    }
    _capy(c, pull: pull, hook: [_hook[0] + jx, _hook[1]], boot: 1);
    _heap(c, 99, inBox: false, hide: taken);
  }

  /// Bogy comes back from where the crash was: off the picture, or, when he
  /// only dug in the box, right there.
  double _backFrom(double a) => state.hobby == null
      ? _bogyX
      : filmLerp(_offRight, _bogyX, artSeg(a, 2.15, 2.65));

  /// Bogy tries the learner's hobby: off to the right, a crash, and back with
  /// stars. Without gear for it he digs in the box until things fall on him.
  void _tryOut(Canvas c, CastPose o, double a) {
    if (a > 2.15) {
      if (state.hobby != null) {
        _walk(o, a * 24, 40 * (1 - artSeg(a, 2.15, 2.65)));
      }
      o
        ..smile = 'grin'
        ..brows = 1.4;
      _shade(c, _bogyX);
      _drawBogy(c, o, _backFrom(a), _gy);
      return;
    }
    if (state.hobby == null) return _dig(c, o, a);
    if (a > 1.72) return;
    final u = filmClamp((a - 1.15) / .55);
    final x =
        filmLerp(_bogyX, 790, artSeg(a, 0, .3)) + (_offRight - 790) * u * u;
    final rise = artOutBack(a / .3), w = .13 * _sin(a * 11);
    o
      ..eyes = 'wide'
      ..smile = 'o'
      ..mouth = .6
      ..brows = 1.8
      ..armL = [1.7 + .5 * _sin(a * 17), .3, 0]
      ..armR = [1.7 - .5 * _sin(a * 17), .3, 0];
    switch (state.hobby!) {
      case ClubHobby.skating:
        _gear(c, _Gear.skate, x, _gy - 30 * rise, 0, 1.05);
        _drawBogy(c, o, x, _gy - 58 * rise, w - .25 * u);
      case ClubHobby.surfing:
        c.drawPath(
          Path()
            ..moveTo(x - 420, _gy + 20)
            ..quadraticBezierTo(x - 120, _gy - 30, x - 60, _gy - 150 * rise)
            ..quadraticBezierTo(
                x + 130, _gy - 260 * rise, x + 260, _gy - 90 * rise)
            ..quadraticBezierTo(x + 220, _gy - 30, x + 300, _gy + 20),
          artFill(0xE64FA8E8),
        );
        _gear(
            c, _Gear.surf, x + 10, _gy - 178 * rise, math.pi / 2 + w * .6, .72);
        _drawBogy(c, o, x, _gy - 206 * rise, w);
        for (var i = 0; i < 6; i++) {
          artOval(
              c,
              x + 60 + i * 40,
              _gy - 190 * rise + 26 * (i - 2).abs() + 8 * _sin(a * 14 + i),
              24,
              20,
              0xFFFFFFFF);
        }
      case ClubHobby.hiking:
        _walk(o, a * 15, 44);
        o
          ..armL = const [.7, 1.6, 0]
          ..armR = const [.7, 1.6, 0];
        final lean = .1 * _sin(a * 9) + .85 * u * u;
        _at(c, x, _gy, lean,
            () => _gear(c, _Gear.pack, 0, -420, 0, 1.25 * rise));
        _drawBogy(c, o, x, _gy, lean);
    }
  }

  void _dig(Canvas c, CastPose o, double a) {
    const crash = ClubBoxBeat.crash;
    final hit = a - crash;
    final lean = artSeg(a, 0, .3) * (1 - artSeg(a, crash - .35, crash - .1));
    if (hit < 0) {
      o
        ..armL = [1.25 + .45 * _sin(a * 22), .3, 0]
        ..armR = [-.5 - .3 * _sin(a * 22), -.4, 0]
        ..look = lean > .5 ? const [-.9, .6] : const [0, -1]
        ..eyes = lean > .5 ? 'open' : 'wide'
        ..smile = 'o'
        ..brows = 1.6;
    } else {
      o
        ..crouch = 90 * math.exp(-hit * 7)
        ..eyes = 'shut'
        ..smile = 'flat'
        ..armL = _out
        ..armR = _out;
    }
    _shade(c, _bogyX);
    _drawBogy(c, o, _bogyX - 40 * lean, _gy, -.2 * lean);
    // What he throws over his shoulder comes back down on his head.
    for (final (gear, from, dx) in const [
      (_Gear.ball, .35, 0.0),
      (_Gear.boot, .6, -70.0),
      (_Gear.bowl, .85, 60.0),
    ]) {
      final u = (a - from) / (crash - from);
      if (u <= 0) continue;
      final head = _bogyX + dx * .4, top = _gy - 700 * _bogyK;
      if (u < 1) {
        _gear(c, gear, filmLerp(650, head, u),
            filmLerp(_rim, top, u) - 2600 * u * (1 - u), u * 8, .8);
      } else {
        final v = hit / .4;
        if (v >= 1) continue;
        final side = dx < 0 ? -1.0 : 1.0;
        _gear(c, gear, head + side * 420 * v, top - 500 * v + 1500 * v * v,
            8 + side * v * 6, .8 * (1 - v * .3));
      }
    }
  }

  // ─── The big fish ───────────────────────────────────────────────────────

  /// [e] seconds since Capy pulled.
  void _reelIn(Canvas c, double e) {
    final o = _rest(), b = _bee();
    final u = filmClamp(e / ClubBoxBeat.land), w = e - ClubBoxBeat.land;
    final cy = filmLerp(_gy - 30, _gy - 320, u) - 3300 * u * (1 - u);
    final gasp = w < 1.2;
    final cheer = w < 1.5
        ? const [1.9, 1.7, 0.0]
        : artMix(_down, _up, .8 + .2 * _sin(clock * 12));
    o
      ..mouth = state.mouth
      ..eyes = gasp ? 'wide' : 'happy'
      ..smile = gasp ? 'o' : 'grin'
      ..brows = 1.6
      ..look = [-.8, w < 0 ? -.9 : 0]
      ..armL = cheer
      ..armR = cheer;
    final hop = w > 1.6 ? -46 * _sin(w * 7).abs() : 0.0;
    final arms = w < 0 ? _out : artMix(_out, _down, artSeg(w, 0, .4));
    b
      ..eyes = w < 1.3 ? 'wide' : 'open'
      ..mouth = w < 1.3 ? .6 : .2
      ..look = w > 0 && w < 1.3 ? [_sin(w * 12), .1] : const [-.5, .1]
      ..crouch = w > 0 ? 46 * math.exp(-w * 11) : 0
      ..armL = arms
      ..armR = w > 1.5
          ? artMix(
              _down, [2.3 + .2 * _sin(clock * 9), .3, 0], artSeg(w, 1.5, 1.8))
          : arms;
    void fish() {
      _drawBee(c, b, _beeX, cy + 320,
          math.pi + math.pi * filmSs((u - .15) / .8), 320);
      if (w > -.1) {
        _gear(c, _Gear.bowl, _beeX, _gy - 618 + b.crouch * .8,
            .08 + .05 * _sin(w * 9) * math.exp(-w * 2), 1.1);
      }
    }

    void rod() => _capy(c,
        pull: .9 * (1 - artSeg(e, .1, .5)),
        tight: 1,
        hook: w < 0 ? [_beeX - 20, cy] : const [_beeX - 62, _gy - 400],
        boot: 1,
        glint: filmClamp((w - 1.7) / .5),
        grin: .35 * artSeg(w, 1.6, 1.8));

    _crateBack(c, _boxX);
    _heap(c, 99, inBox: true);
    if (u < .5) _aboveRim(c, fish);
    _crate(c, _boxX);
    // Once he has landed the rod is behind him, not across his face.
    if (w > 0) rod();
    _shade(c, _bogyX);
    _drawBogy(c, o, _bogyX, _gy + hop);
    _plaster(c, _bogyX + 60, _gy + hop - 555 * _bogyK);
    if (u >= .5) {
      if (w > -.1) _shade(c, _beeX);
      fish();
    }
    if (w <= 0) rod();
    _heap(c, 99, inBox: false, hide: _Gear.ball);
    artDizzy(c, _beeX, _gy - 760, w, 1.6);
  }

  @override
  bool shouldRepaint(ClubBoxPainter old) =>
      old.film != film || old.clock != clock || old.state != state;
}
