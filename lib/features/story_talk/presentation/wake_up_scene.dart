import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../ui_v2/presentation/flutter_celebration/cast_rig.dart';
import '../../ui_v2/presentation/flutter_celebration/celebrate_teacher.dart';
import '../../ui_v2/presentation/flutter_celebration/film_gfx.dart';
import '../domain/wake_up_story.dart';
import 'story_art.dart';
import 'story_talk_story.dart';

/// Film seconds of each beat.
abstract final class WakeUpBeat {
  static const ring = 1.0;
  static const up = 1.75;
  static const land = 2.25;
  static const dash = 2.45;
  static const stop = 3.6;
  static const see = 4.3;
  static const drop = 4.9;
  static const floor = 5.2;
  static const ask = 5.8;
  static const chat = 7.4;
}

/// Everything the painter needs besides the clock.
abstract class WakeUpState extends StoryTalkStory with StoryPanelCamera {
  WakeUpClock alarm =
      WakeUpClock.values[math.Random().nextInt(WakeUpClock.values.length)];

  /// What the picture shows: 0 the clock, 1 the learner's bag, 2 Max's bag.
  /// It moves on while Max is still talking, before [step] does.
  int scene = 0;
  bool ready = true;

  /// Clock times. [notYet] is finite, so easing from it is 0 and not NaN.
  static const notYet = 1e9;
  double pickedAt = notYet;
  double bagAt = notYet;
  double mineAt = notYet;
  double tableAt = notYet;

  /// When they ran out of the door.
  double? endAt;
}

const _w = storyWidth, _gy = storyGround;
const _tbX = 325.0, _tbK = 1.02, _maxX = 755.0;

const _down = [.24, -.12, 0.0];
const _up = [2.5, .3, 0.0];
const _hold = [.75, 1.0, 0.0];
const _carry = [2.75, .12, 0.0];
const _run = [.9, 1.1, 0.0];
const _cheeks = [1.9, 1.7, 0.0];

const _floor = _gy - 130;

// ─── Still art, recorded once ────────────────────────────────────────────

Paint _down3(double y0, double y1, List<Color> colors) => Paint()
  ..shader = ui.Gradient.linear(Offset(0, y0), Offset(0, y1), colors,
      [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)]);

/// The curtains are shut, so nobody can see that it is dark outside.
final ui.Picture _room = artRecord((c) {
  c.drawRect(const Rect.fromLTWH(storyLeft, -500, storySpan, _floor + 500),
      _down3(-500, _floor, const [Color(0xFFF3D9C9), Color(0xFFF9E3C4)]));
  for (var x = storyLeft; x < storyLeft + storySpan; x += 120) {
    c.drawRect(Rect.fromLTWH(x, -500, 44, _floor + 500), artFill(0x38FFFFFF));
  }
  c.drawRect(const Rect.fromLTWH(storyLeft, _floor, storySpan, 1700),
      artFill(0xFFD9A06B));
  for (var i = 0; i < 7; i++) {
    c.drawRect(
        Rect.fromLTWH(
            storyLeft, _floor + 30 + i * i * 22 + i * 40, storySpan, 5),
        artFill(0xFFCC9059));
  }
  c.drawRect(const Rect.fromLTWH(storyLeft, _floor - 40, storySpan, 40),
      artFill(0xFFFFF6E8));
  // Window and curtains.
  artBox(c, 70, 330, 450, 520, 22, 0xFFFFF6E8);
  artBox(c, 92, 352, 406, 476, 12, 0xFF3E4C8C);
  for (final (x, d) in const [(92.0, 1.0), (498.0, -1.0)]) {
    c.drawPath(
      Path()
        ..moveTo(x, 344)
        ..lineTo(x + d * 212, 344)
        ..quadraticBezierTo(x + d * 196, 600, x + d * 208, 846)
        ..lineTo(x - d * 16, 846)
        ..close(),
      artFill(0xFF6FB6D9),
    );
    for (var i = 1; i < 4; i++) {
      c.drawPath(
        Path()
          ..moveTo(x + d * i * 50, 356)
          ..quadraticBezierTo(
              x + d * (i * 50 - 10), 600, x + d * (i * 50 + 4), 836),
        artLine(7, 0xFF5AA2C7)..strokeCap = StrokeCap.butt,
      );
    }
  }
  artBox(c, 40, 318, 510, 30, 15, 0xFFA8703F);
  // Poster; its words are drawn live, once the font is there.
  artBox(c, 690, 420, 200, 250, 12, 0xFFFFFFFF);
  artBox(c, 706, 436, 168, 218, 6, 0xFFFFD95E);
  c.drawPath(
    Path()
      ..moveTo(812, 538)
      ..cubicTo(780, 516, 784, 490, 800, 490)
      ..cubicTo(808, 490, 812, 498, 812, 502)
      ..cubicTo(812, 498, 816, 490, 824, 490)
      ..cubicTo(840, 490, 844, 516, 812, 538)
      ..close(),
    artFill(0xFFE9503F),
  );
  // Shelf.
  artBox(c, 960, 610, 330, 24, 10, 0xFFA8703F);
  for (final (x, w, h, color) in const [
    (985.0, 34.0, 130.0, 0xFFE9705C),
    (1022.0, 28.0, 108.0, 0xFF4FB08A),
    (1054.0, 40.0, 142.0, 0xFF5B8DD6),
  ]) {
    artBox(c, x, 610 - h, w, h, 5, color);
  }
  artOval(c, 560, _gy + 30, 520, 86, 0xFFC94A3B);
  artOval(c, 560, _gy + 26, 450, 68, 0xFFE9705C);
});

/// In front of the school, at night.
final ui.Picture _street = artRecord((c) {
  c.drawRect(
      const Rect.fromLTWH(storyLeft, -500, storySpan, _floor + 500),
      _down3(-500, _floor, const [
        Color(0xFF121C49),
        Color(0xFF26377C),
        Color(0xFF5568B4),
      ]));
  for (var tile = -3; tile < 4; tile++) {
    for (var i = 0; i < 90; i++) {
      c.drawCircle(
        Offset((i * 397) % 1500 - 210.0 + tile * 1500, (i * 613) % 1500 - 460),
        2.5 + i % 4,
        artFill(0xFFFFF7D6)
          ..color =
              const Color(0xFFFFF7D6).withValues(alpha: .35 + (i % 5) * .13),
      );
    }
  }
  for (final (x, w, h) in const [
    (-900.0, 420.0, 230.0),
    (-440.0, 200.0, 330.0),
    (-210.0, 260.0, 300.0),
    (30.0, 170.0, 210.0),
    (1010.0, 280.0, 260.0),
    (1320.0, 240.0, 340.0),
    (1590.0, 420.0, 220.0),
  ]) {
    artBox(c, x, _floor - h, w, h + 10, 8, 0xFF22306A);
  }
  // School.
  artBox(c, 190, _floor - 560, 700, 570, 12, 0xFF3A4A93);
  c.drawPath(
    Path()
      ..addPolygon(const [
        Offset(150, _floor - 550),
        Offset(540, _floor - 740),
        Offset(930, _floor - 550),
      ], true),
    artFill(0xFF2D3B7C),
  );
  for (final x in const [235.0, 365.0, 645.0, 775.0]) {
    for (final y in const [470.0, 300.0]) {
      artBox(c, x, _floor - y, 80, 100, 6, 0xFF26356F);
    }
  }
  artBox(c, 470, _floor - 220, 140, 230, 10, 0xFF1D2A60);
  c.drawRect(const Rect.fromLTWH(storyLeft, _floor, storySpan, 1700),
      artFill(0xFF3B4470));
  c.drawRect(const Rect.fromLTWH(storyLeft, _floor, storySpan, 34),
      artFill(0xFF505A8C));
  for (var x = -160 - 260 * 14.0; x < 5000; x += 260) {
    c.drawRect(Rect.fromLTWH(x, _floor + 330, 150, 16), artFill(0x1FFFFFFF));
  }
  // Lamp.
  c.drawRect(
      const Rect.fromLTWH(1010, _floor - 780, 20, 800), artFill(0xFF1B2555));
  artBox(c, 960, _floor - 810, 120, 40, 20, 0xFF1B2555);
  _glow(c, 1020, _floor - 760, 10, 330, const Color(0xFFFFE27A), .75);
});

void _glow(Canvas c, double x, double y, double inner, double outer,
    Color color, double alpha) {
  final at = Offset(x, y);
  c.drawCircle(
    at,
    outer,
    Paint()
      ..shader = ui.Gradient.radial(
        at,
        outer,
        [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
        [inner / outer, 1],
      ),
  );
}

// ─── Painter ─────────────────────────────────────────────────────────────

class WakeUpPainter extends CustomPainter {
  WakeUpPainter({
    required this.film,
    required this.clock,
    required this.state,
  });

  /// Film seconds: where we are in the story.
  final double film;

  /// Free-running seconds: breathing, blinking, reactions.
  final double clock;
  final WakeUpState state;

  double _sin(double x) => math.sin(x);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final unit = storyUnit(size);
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
    final night = e >= .98;
    final ease = state.panelEase(clock);

    final zoom = artSeg(t, WakeUpBeat.stop, WakeUpBeat.stop + .2) *
        (1 - artSeg(t, WakeUpBeat.drop, WakeUpBeat.floor));
    final bedCam = 1 - artSeg(t, WakeUpBeat.up, WakeUpBeat.land);
    final hit = t - WakeUpBeat.floor;
    final shake =
        hit > 0 && hit < .25 && !state.still ? (1 - hit / .25) * 16 : 0.0;
    final scale = night
        ? filmLerp(.98, 1.04, ease)
        : filmLerp(filmLerp(1.06, .92, bedCam), 1.1, ease) - .06 * zoom;
    final cx = e >= 0 ? 540.0 : filmLerp(540, 590, bedCam);
    final ground = filmLerp(height * .7, height * .625, ease);

    c.save();
    c.translate(_w / 2 + _sin(t * 90) * shake, ground + _sin(t * 70) * shake);
    c.scale(scale);
    c.translate(-cx, -_gy);
    c.drawPicture(night ? _street : _room);
    if (night) {
      artLabel(c, 'SCHOOL', const Offset(540, _floor - 516), 50,
          const Color(0xFFDDE4FF));
      _moon(c, e);
      _clock(c, 540, _gy - 745, .62, 0xFFDDE4FF, 0xFF2D3B7C);
      _runAway(c, e);
    } else {
      artLabel(c, 'I', const Offset(766, 514), 44, const Color(0xFF2E211B));
      artLabel(c, 'SLEEP', const Offset(790, 576), 44, const Color(0xFF2E211B));
      if (e >= 0) {
        _runAway(c, e);
      } else if (state.chatting) {
        _chat(c, ease);
      } else {
        final ring = _film(c, t);
        _table(c, filmLerp(330, 0, ease), ring, 0, ease);
      }
    }
    c.restore();
    if (e >= 0) _iris(c, e, ground, height);
  }

  /// Closes on the bedroom and opens on the street.
  void _iris(Canvas c, double e, double ground, double height) {
    final k = e < .98 ? 1 - artSeg(e, .6, .95) : artSeg(e, 1, 1.4);
    if (k >= 1) return;
    c.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromLTWH(storyLeft, 0, storySpan, height))
        ..addOval(Rect.fromCircle(
            center: Offset(_w / 2, ground - 420),
            radius: math.max(0, k * height * .8))),
      artFill(0xFF121C49),
    );
  }

  // ─── Characters ─────────────────────────────────────────────────────────

  CastPose _max() =>
      CastPose(blush: .3, noShadow: true, pack: false, brows: .8);
  CelebrateTeacherPose _bee() => CelebrateTeacherPose(
        handL: 'open',
        handR: 'open',
        armL: _down,
        armR: _down,
        mouth: .18,
        mood: 'x',
        noShadow: true,
        blink: clock % 3.4 < .12 ? 1 : 0,
      );

  void _at(Canvas c, double x, double y, double turn, void Function() draw) {
    c.save();
    c.translate(x, y);
    c.rotate(turn);
    draw();
    c.restore();
  }

  void _drawMax(Canvas c, CastPose pose, double x, double y,
          [double turn = 0]) =>
      _at(c, x, y, turn,
          () => paintPuppet(FilmGfx(c), 'max', clock, pose, 0, 0, 1));
  void _drawBee(Canvas c, CelebrateTeacherPose pose, double x, double y,
          [double turn = 0]) =>
      _at(c, x, y, turn,
          () => paintCelebrateTeacher(FilmGfx(c), clock, pose, 0, 0, _tbK));

  (List<double>, List<double>) _steps(double f, [double h = 70]) => (
        [0, -h * math.max(0, _sin(f)), 0],
        [0, -h * math.max(0, -_sin(f)), 0],
      );

  void _shade(Canvas c, double x, [double k = 1]) => c.drawOval(
        Rect.fromCenter(
            center: Offset(x, _gy + 6), width: 340 * k, height: 44 * k),
        Paint()..color = Color.fromRGBO(60, 30, 10, .18 * k),
      );

  // ─── Opening film ───────────────────────────────────────────────────────

  /// Draws the bedroom and returns how hard the alarm rings.
  double _film(Canvas c, double t) {
    final m = _max()..brows = .5;
    final b = _bee();
    _bed(c);
    final ring = artSeg(t, WakeUpBeat.ring, WakeUpBeat.ring + .08) *
        (1 - artSeg(t, WakeUpBeat.stop - .1, WakeUpBeat.stop + .2));

    if (t < WakeUpBeat.up) {
      final j = ring * _sin(clock * 50) * 4;
      m
        ..eyes = t > WakeUpBeat.up - .22 ? 'wide' : 'shut'
        ..armL = const [.02, -.02, 0]
        ..armR = const [.02, -.02, 0]
        ..mouth = .1 + .1 * _sin(clock * 2.4);
      _drawMax(c, m, 372 + j, _gy - 262, math.pi / 2);
      c.save();
      c.translate(625, _gy - 245);
      c.scale(1.1, 1.12);
      _blanket(c, 0, 0, 0, 16 * _sin(clock * 2.4) + j * 2);
      c.restore();
      if (t < WakeUpBeat.ring) _snore(c, 1010, _gy - 470);
      return ring;
    }

    final v = artSeg(t, WakeUpBeat.up, WakeUpBeat.land);
    final u = (t - WakeUpBeat.up) / .95;
    if (u < 1) {
      _blanket(c, 640 - 180 * u, _gy - 230 - 1500 * u, -2.6 * u, 0);
    } else {
      _blanket(c, 660, _gy - 190, 0, -60);
    }
    if (t < WakeUpBeat.dash) {
      final arms = artMix(_down, _up, _sin(math.pi * v) * .5 + .5);
      m
        ..eyes = 'wide'
        ..smile = 'o'
        ..mouth = .7
        ..brows = 1.8
        ..armL = arms
        ..armR = arms
        ..hair = _sin(t * 20) * .3
        ..crouch = t > WakeUpBeat.land
            ? 34 * math.exp(-(t - WakeUpBeat.land) * 14)
            : 0;
      _drawMax(c, m, filmLerp(372, _maxX, v),
          _gy - 262 * (1 - v) - 420 * _sin(math.pi * v), math.pi / 2 * (1 - v));
      return ring;
    }
    if (t < WakeUpBeat.stop) {
      _dash(c, t, m, b);
      return ring;
    }
    if (t < WakeUpBeat.drop) {
      final u = t - WakeUpBeat.stop;
      final seen = t > WakeUpBeat.see;
      _shade(c, 640);
      m
        ..armL = _carry
        ..armR = _carry
        ..crouch = 26 * math.exp(-u * 9)
        ..smile = seen ? 'o' : 'grin'
        ..eyes = seen ? 'wide' : 'open'
        ..brows = seen ? 1.9 : 1
        ..mouth = seen ? .3 : 0
        ..look = seen ? const [-.2, -1] : const [0, 0]
        ..nod = seen ? -.2 : 0
        ..dx = 8 * _sin(u * 26) * math.exp(-u * 5);
      _drawMax(c, m, 640, _gy);
      _carried(c, 640, t, b);
      return 0;
    }

    // Teacher B is put back on his feet.
    final d = artSeg(t, WakeUpBeat.drop, WakeUpBeat.floor);
    final w = t - WakeUpBeat.floor;
    final mx = filmLerp(
        640, _maxX, artSeg(t, WakeUpBeat.drop, WakeUpBeat.floor + .25));
    final asks = t > WakeUpBeat.ask - .1;
    final arms = asks
        ? artMix(
            _down, _cheeks, artSeg(t, WakeUpBeat.ask - .1, WakeUpBeat.ask + .2))
        : artMix(_carry, _down, d);
    m
      ..armL = arms
      ..armR = arms
      ..eyes = t < WakeUpBeat.chat ? 'wide' : 'open'
      ..brows = 1.6
      ..look = asks ? const [0, .35] : const [.4, .1]
      ..mouth = state.mouth;
    final beeArms = artMix(const [1.9, .2, 0], _down,
        artSeg(t, WakeUpBeat.floor, WakeUpBeat.floor + .4));
    b
      ..eyes = w < .9 ? 'wide' : 'open'
      ..mouth = w < .9 ? .5 : .2
      ..look = w < .9 && w > 0 ? [_sin(w * 14), .1] : const [.6, .1]
      ..crouch = w > 0 ? 44 * math.exp(-w * 12) : 0
      ..armL = beeArms
      ..armR = beeArms
      ..bend = w > 0 ? .05 * _sin(w * 9) * math.exp(-w * 2) : 0;
    _shade(c, _tbX, d);
    _shade(c, mx);
    _drawBee(
        c,
        b,
        filmLerp(980, _tbX, d),
        filmLerp(_gy - 905, _gy, d * d) - 60 * _sin(math.pi * d),
        -math.pi / 2 * (1 - d));
    _drawMax(c, m, mx, _gy);
    artDizzy(c, _tbX, _gy - 800, w, 1.2);
    return 0;
  }

  /// Out on the right, across to the left, and back with "his bag".
  void _dash(Canvas c, double t, CastPose m, CelebrateTeacherPose b) {
    const d = WakeUpBeat.dash;
    final (from, to, x0, x1) = t < d + .3
        ? (d, d + .3, _maxX, 1500.0)
        : t < d + .74
            ? (d + .42, d + .74, 1500.0, -500.0)
            : (d + .82, WakeUpBeat.stop, -500.0, 640.0);
    final back = x1 == 640;
    final u = filmClamp((t - from) / (to - from));
    final x = filmLerp(x0, x1, back ? 1 - (1 - u) * (1 - u) : u);
    final dir = x1 > x0 ? 1.0 : -1.0;
    final (left, right) = _steps(t * 42);
    m
      ..eyes = 'wide'
      ..smile = 'o'
      ..mouth = .5
      ..brows = 1.6
      ..armL = back ? _carry : _run
      ..armR = back ? _carry : _run
      ..footL = left
      ..footR = right;
    _speed(c, x, dir, back ? 1 - u : .9);
    _drawMax(c, m, x, _gy - 14, dir * .2 * (back ? 1 - u : 1));
    if (back) _carried(c, x, t, b);
  }

  /// Teacher B lying on Max's hands. Once seen, he waves.
  void _carried(Canvas c, double x, double t, CelebrateTeacherPose b) {
    final seen = t > WakeUpBeat.see;
    b
      ..eyes = 'wide'
      ..mouth = .25
      ..look = seen ? [_sin((t - WakeUpBeat.see) * 9) * .3, .9] : const [0, 0]
      ..armL = const [.5, .1, 0]
      ..armR = seen ? [2 + .35 * _sin(t * 16), .3, 0] : const [.5, .1, 0]
      ..footL = [0, -10 * _sin(t * 11), 0];
    _drawBee(c, b, x + 340, _gy - 905 + 7 * _sin(t * 24), -math.pi / 2);
  }

  // ─── Questions ──────────────────────────────────────────────────────────

  void _chat(Canvas c, double ease) {
    final scene = state.scene;
    final r = clock - state.reactAt;
    final m = _max()
      ..mouth = state.mouth
      ..brows = .8 + .5 * _sin(clock * .8)
      ..crouch = 3 + 3 * _sin(clock * 2.1 + 1);
    final b = _bee()
      ..crouch = 3 + 3 * _sin(clock * 2.3)
      ..headTilt = .1 * _sin(clock * 1.1);
    _bed(c);
    _blanket(c, 660, _gy - 190, 0, -60);

    final hold = artSeg(clock, state.bagAt, state.bagAt + .4);
    final gone = artSeg(clock, state.mineAt, state.mineAt + .55);
    final give = artSeg(clock, state.mineAt + .5, state.mineAt + .9);
    switch (scene) {
      case 0:
        final arms = [1.9 + .05 * _sin(clock * 9), 1.7, 0.0];
        m
          ..look = const [-.3, .8]
          ..brows = 1.5
          ..eyes = 'wide'
          ..armL = arms
          ..armR = arms;
        b.look = const [.5, .7];
      case 1:
        m
          ..armL =
              gone > 0 ? artMix(_hold, _down, gone) : artMix(_down, _hold, hold)
          ..look = const [0, .1];
        b.look = const [.7, .4];
      default:
        m.look = const [0, 0];
        b
          ..armR = _hold
          ..look = const [.5, .3];
    }
    if (state.listening) {
      m
        ..headTilt = .1
        ..eyes = 'open'
        ..brows = 1.4
        ..look = const [0, .1];
      b
        ..headTilt = .5
        ..look = const [.5, .35];
    }
    var hop = 0.0;
    if (r >= 0 && r < 1.1) {
      final k = filmSs(r / .2) * filmSs((1.1 - r) / .3);
      m
        ..eyes = 'wide'
        ..smile = 'o';
      if (scene == 0) {
        final arms = artMix(_down, _up, k);
        m
          ..mouth = .7
          ..brows = 1.9
          ..armL = arms
          ..armR = arms;
        hop = 80 * _sin(r * math.pi / .55).abs() * (1 - r / 1.4);
      } else {
        m
          ..brows = 1.8
          ..nod = .1
          ..armR = artMix(_down, const [2.2, 1.9, 0], k);
      }
      b
        ..eyes = 'happy'
        ..headTilt = .5 * _sin(r * 9);
    }
    _shade(c, _tbX);
    _shade(c, _maxX);
    _drawBee(c, b, _tbX, _gy);
    _drawMax(c, m, _maxX, _gy - hop);
    if (hold > 0 && gone < 1) {
      _bag(
          c,
          540,
          _gy - 250 + 1100 * gone * gone - 90 * _sin(math.pi * gone),
          .3 + .82 * artOutBack(hold, 1.2),
          .03 * _sin(clock * 1.9) - .3 * gone,
          0xFF4FA8E8,
          0xFF2F7DB8,
          state.english ? 'YOU' : 'ของคุณ');
    }
    if (give > 0) {
      _bag(c, filmLerp(430, 530, give), _gy - 240, .92 * artOutBack(give, 1.4),
          .04 * _sin(clock * 1.6), 0xFF8A5738, 0xFF6F442C, 'MAX');
    }
    final away =
        scene > 0 ? artSeg(clock, state.tableAt, state.tableAt + .45) : 0.0;
    _table(c, 900 * away, 0,
        scene == 0 ? artOutBack((clock - state.pickedAt) / .5, 1) : 0, ease);
  }

  // ─── Out of the door ────────────────────────────────────────────────────

  void _runAway(Canvas c, double e) {
    final m = _max()
      ..smile = 'grin'
      ..pack = true;
    final b = _bee()..mouth = .4;
    if (e < .98) {
      final u = filmClamp(e / .75);
      final x = 1100 * u * u;
      _bed(c);
      _blanket(c, 660, _gy - 190, 0, -60);
      final (left, right) = _steps(e * 40);
      final (beeLeft, beeRight) = _steps(e * 40 + 2);
      m
        ..armL = _run
        ..armR = _run
        ..footL = left
        ..footR = right;
      b
        ..armL = _run
        ..armR = _run
        ..footL = beeLeft
        ..footR = beeRight;
      _speed(c, _maxX + x, 1, u);
      _drawBee(c, b, _tbX + x, _gy - 10, .16);
      _drawMax(c, m, _maxX + x, _gy - 10, .16);
      return;
    }

    final u = filmClamp((e - 1.15) / .7);
    final stop = 1 - (1 - u) * (1 - u) * (1 - u);
    final x = -1000 * (1 - stop);
    // s = seconds since they stopped: look up, wave good night, fall asleep.
    final s = e - 1.9;
    final up = artSeg(s, .55, .85);
    final nap = artSeg(s, 3.4, 4);
    final amazed = up > .3 && s < 1.7;
    final waves = s > 1.7;
    final (left, right) = _steps(e * 40, 70 * (1 - stop));
    final (beeLeft, beeRight) = _steps(e * 40 + 2, 70 * (1 - stop));
    final arms = artMix(_run, _down, up);
    m
      ..footL = left
      ..footR = right
      ..armL = arms
      ..armR = waves
          ? artMix(_down, [2.3 + .2 * _sin(clock * 9), .3, 0],
              artSeg(s, 1.7, 1.95) * (1 - artSeg(s, 3, 3.3)))
          : arms
      ..look = waves ? const [0, 0] : [-.35 * up, -up]
      ..eyes = nap > .4
          ? 'shut'
          : amazed
              ? 'wide'
              : 'open'
      ..smile = up > .3 ? (amazed ? 'o' : 'smile') : 'grin'
      ..brows = nap > 0 ? 0 : .6 + 1.2 * up
      ..mouth = nap > 0
          ? .1 + .08 * _sin(clock * 2.4)
          : math.max(state.mouth, up > .3 && s < 1.2 ? .25 : 0)
      ..nod = -.1 * up * (1 - nap)
      ..headTilt = -.16 * nap;
    b
      ..footL = beeLeft
      ..footR = beeRight
      ..armL = arms
      ..armR = nap > 0 ? artMix(_down, const [.6, .5, 0], nap) : arms
      ..look = nap > 0
          ? [.8 * nap, 0]
          : waves
              ? const [0, 0]
              : [.35 * up, -up]
      ..eyes = amazed ? 'wide' : 'open'
      ..mouth = amazed ? .5 : .2
      ..bend = -.02 * nap;
    final brake = -.24 * _sin(math.pi * filmClamp((e - 1.6) / .5));
    _speed(c, _maxX + x, 1, u > 0 ? 1 - u : 0);
    _shade(c, _tbX + x);
    _shade(c, _maxX + x - 90 * nap);
    _drawBee(c, b, _tbX + x, _gy, brake);
    _drawMax(c, m, _maxX + x - 120 * nap, _gy + 3 * _sin(clock * 2.4) * nap,
        brake - .13 * nap);
    if (nap > .9) _snore(c, _maxX - 60, _gy - 800);
  }

  void _moon(Canvas c, double e) {
    const x = 300.0, y = _gy - 1090;
    _glow(c, x, y, 60, 420, const Color(0xFFFFF0BE),
        .35 + .25 * artSeg(e, 1.9, 2.8));
    artOval(c, x, y, 128, 128, 0xFFFFF0B8);
    artOval(c, x - 60, y + 40, 20, 20, 0xFFF5DE93);
    artOval(c, x + 54, y - 58, 26, 26, 0xFFF5DE93);
    artOval(c, x + 70, y + 46, 13, 13, 0xFFF5DE93);
    final pen = artLine(8, 0xFF8B6F3A);
    for (final (dx, dy, r, from) in const [
      (-34.0, -6.0, 13.0, .1),
      (34.0, -6.0, 13.0, .1),
      (0.0, 24.0, 20.0, .2),
    ]) {
      c.drawArc(Rect.fromCircle(center: Offset(x + dx, y + dy), radius: r),
          from, math.pi - from * 2, false, pen);
    }
  }

  // ─── Things ─────────────────────────────────────────────────────────────

  void _bed(Canvas c) {
    artBox(c, 330, _gy - 215, 830, 150, 26, 0xFFFFF8EE);
    artBox(c, 320, _gy - 120, 850, 90, 18, 0xFFA8703F);
    for (final x in const [350.0, 1100.0]) {
      c.drawRect(Rect.fromLTWH(x, _gy - 40, 40, 50), artFill(0xFF8A5730));
    }
    artBox(c, 1130, _gy - 560, 60, 560, 26, 0xFFA8703F);
    artBox(c, 900, _gy - 330, 240, 130, 56, 0xFFFFFFFF);
  }

  void _blanket(Canvas c, double x, double y, double turn, double puff) {
    c.save();
    c.translate(x, y);
    c.rotate(turn);
    c.drawPath(
      Path()
        ..moveTo(-300, 130)
        ..quadraticBezierTo(-330, -90 - puff, -190, -120 - puff)
        ..quadraticBezierTo(20, -175 - puff, 230, -128 - puff)
        ..quadraticBezierTo(290, -20, 270, 130)
        ..close(),
      artFill(0xFF7C6BD6),
    );
    c.drawPath(
      Path()
        ..moveTo(196, -134 - puff)
        ..quadraticBezierTo(262, -150 - puff, 282, -60)
        ..lineTo(290, 130)
        ..lineTo(222, 130)
        ..quadraticBezierTo(240, -20, 196, -134 - puff),
      artFill(0xFFFFFFFF),
    );
    for (final (a, b) in const [
      (-190.0, -10.0), (-90.0, 60.0), (-20.0, -70.0), //
      (90.0, 20.0), (150.0, 90.0), (-230.0, 90.0),
    ]) {
      artOval(c, a, b - puff * .5, 15, 15, 0xFFFFD95E);
    }
    c.restore();
  }

  void _snore(Canvas c, double x, double y) {
    for (var i = 0; i < 3; i++) {
      final u = (clock * .5 + i / 3) % 1;
      final a = (_sin(math.pi * u) * 5).round() / 5;
      if (a <= 0) continue;
      c.save();
      c.translate(x + 50 * u + 16 * _sin(u * 8), y - 190 * u - 20);
      c.scale((44 + 50 * u) / 94);
      artLabel(c, 'Z', Offset.zero, 94,
          const Color(0xFF463C78).withValues(alpha: .55 * a),
          stroke: 14);
      artLabel(c, 'Z', Offset.zero, 94, Colors.white.withValues(alpha: a));
      c.restore();
    }
  }

  void _speed(Canvas c, double x, double dir, double alpha) {
    if (alpha <= 0) return;
    for (var i = 0; i < 8; i++) {
      final y = _gy - 720 + i * 94;
      final o = 130.0 + (i * 83) % 120;
      c.drawLine(
        Offset(x - dir * o, y),
        Offset(x - dir * (o + 260 + (i * 57) % 160), y),
        artLine(16.0 - i % 3 * 4, 0xFFFFFFFF)
          ..color = Colors.white.withValues(alpha: filmClamp(alpha)),
      );
    }
  }

  void _table(Canvas c, double dy, double shake, double ring, double ease) {
    final y = _gy - 170 + dy;
    if (dy >= 890) return;
    for (final x in const [70.0, 960.0]) {
      c.drawRect(Rect.fromLTWH(x, y + 30, 50, 700), artFill(0xFF8A5730));
    }
    artBox(c, 20, y, 1040, 46, 16, 0xFFA8703F);
    artBox(c, 20, y, 1040, 16, 8, 0xFFC08A55);
    final q = filmLerp(1.1, 1.4, ease);
    _clock(c, 540, y - 128 * q, q, 0xFFF0604D, 0xFFB93C2E,
        shake: state.still ? 0 : shake, ring: ring);
  }

  void _clock(Canvas c, double x, double y, double q, int color, int dark,
      {double shake = 0, double ring = 0}) {
    c.save();
    c.translate(x + _sin(clock * 70) * shake * 5,
        y - _sin(clock * 34).abs() * shake * 16);
    c.rotate(_sin(clock * 60) * shake * .09);
    c.scale(q);
    for (final d in const [-1.0, 1.0]) {
      c.drawLine(Offset(d * 62, 84), Offset(d * 88, 122), artLine(20, dark));
      c.save();
      c.translate(d * 66, -104);
      c.rotate(d * .6);
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 40), math.pi,
          math.pi, true, artFill(color));
      c.restore();
    }
    c.drawLine(const Offset(0, -112), const Offset(0, -140), artLine(12, dark));
    artOval(c, 0, 0, 116, 116, dark);
    artOval(c, 0, -4, 112, 112, color);
    artOval(c, 0, 0, 90, 90, 0xFFFFFDF6);
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * filmTau;
      if (i % 3 == 0) {
        artLabel(
            c,
            '${i == 0 ? 12 : i}',
            Offset(_sin(a) * 67, -math.cos(a) * 67),
            31,
            const Color(0xFF2E211B));
      } else {
        artOval(c, _sin(a) * 72, -math.cos(a) * 72, 4, 4, 0xFFB9AEA2);
      }
    }
    final minute = state.alarm.minute;
    void hand(double a, double length, double width, int color) => c.drawLine(
        Offset.zero,
        Offset(_sin(a) * length, -math.cos(a) * length),
        artLine(width, color));
    hand((7 + minute / 60) / 12 * filmTau, 38, 13, 0xFF2E211B);
    hand(minute / 60 * filmTau, 58, 8, 0xFF1594EC);
    artOval(c, 0, 0, 9, 9, 0xFF2E211B);
    if (ring > 0) {
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 137), -1.2,
          (filmTau + .1) * ring, false, artLine(14, 0xFFFFC21A));
    }
    c.restore();
  }

  void _bag(Canvas c, double x, double y, double q, double turn, int color,
      int dark, String tag) {
    c.save();
    c.translate(x, y);
    c.rotate(turn);
    c.scale(q);
    c.drawArc(Rect.fromCircle(center: const Offset(0, -150), radius: 44),
        math.pi, math.pi, false, artLine(20, dark));
    artShadow(
        c, const Rect.fromLTWH(-150, -160, 300, 330), 74, 0x47462308, 11, 12);
    artBox(c, -150, -160, 300, 330, 74, color);
    artBox(c, -118, 20, 236, 124, 34, dark);
    artBox(c, -106, 14, 212, 118, 30, color);
    c.drawLine(const Offset(-70, 40), const Offset(70, 40), artLine(8, dark));
    artBox(c, 60, 34, 14, 30, 7, 0xFFFFD43B);
    final w = math.max(150.0, artLabelWidth(tag, 46) + 50);
    c.translate(0, -62);
    c.rotate(-.04);
    artBox(c, -w / 2, -40, w, 80, 16, 0xFFFFFFFF);
    artLabel(c, tag, Offset.zero, 46, const Color(0xFF2E211B));
    c.restore();
  }

  @override
  bool shouldRepaint(WakeUpPainter old) => true;
}
