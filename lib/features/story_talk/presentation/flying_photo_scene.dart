import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../ui_v2/presentation/flutter_celebration/cast_rig.dart';
import '../../ui_v2/presentation/flutter_celebration/celebrate_teacher.dart';
import '../../ui_v2/presentation/flutter_celebration/film_gfx.dart';
import '../domain/flying_photo_story.dart';
import 'story_art.dart';
import 'story_talk_story.dart';

/// Film seconds of each beat.
abstract final class FlyingPhotoBeat {
  static const wind = .35;
  static const gust = .7;
  static const splat = 2.5;
  static const reach = 3.35;
  static const peel = 3.8;
  static const look = 4.35;
  static const ask = 5.0;
  static const chat = 6.2;
}

/// Everything the painter needs besides the clock. [step] is 3 when all three
/// answers are said.
abstract class FlyingPhotoState extends StoryTalkStory {
  PhotoPerson pick = PhotoPerson.mother;

  /// Clock times; -9 means "not yet".
  double pickedAt = -9;
  double flashAt = -9;

  /// The selfie: the room at the moment of the flash.
  ui.Picture? snap;
  double snapTop = 0;
}

const _w = storyWidth, _gy = storyGround;
const _tbX = 325.0, _tbK = 1.02, _maxX = 755.0;
const _faceX = _tbX, _faceY = _gy - 508 * _tbK;
const _ink = Color(0xFF2E211B);

class _Photo {
  const _Photo(this.x, this.y, this.width, [this.turn = 0, this.flip = 1]);
  final double x, y, width, turn;

  /// Horizontal scale while it tumbles; negative shows the paper back.
  final double flip;
}

class _Frame {
  final bee = CelebrateTeacherPose(
    handL: 'open',
    handR: 'open',
    mouth: .18,
    mood: 'x',
    noShadow: true,
  );
  final max = CastPose(brows: .4, blush: .3, noShadow: true);
  double beeX = 0, beeY = 0, maxY = 0;
  _Photo? photo;
}

const _down = [.24, -.12, 0.0];
const _up = [2.5, .3, 0.0];
const _hold = [.75, 1.0, 0.0];
const _flail = [1.7, .4, 0.0];

/// The photo's flight around the room, ending on Teacher B's face.
const _path = [
  [540.0, _gy + 330],
  [250.0, _gy - 60],
  [420.0, _gy - 640],
  [800.0, _gy - 1080],
  [980.0, _gy - 620],
  [640.0, _gy - 420],
  [470.0, _gy - 760],
  [_faceX, _faceY],
];

List<double> _along(double u) {
  final n = _path.length - 1;
  final v = filmClamp(u) * n;
  final i = math.min(n - 1, v.floor());
  final f = v - i;
  List<double> p(int j) => _path[j.clamp(0, n)];
  return [
    for (var a = 0; a < 2; a++)
      () {
        final p0 = p(i - 1)[a],
            p1 = p(i)[a],
            p2 = p(i + 1)[a],
            p3 = p(i + 2)[a];
        return .5 *
            (2 * p1 +
                (p2 - p0) * f +
                (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f +
                (3 * p1 - p0 - 3 * p2 + p3) * f * f * f);
      }(),
  ];
}

List<double> _lookAt(double x, double y, List<double> to) {
  final dx = to[0] - x, dy = to[1] - y;
  final d = math.max(1.0, math.sqrt(dx * dx + dy * dy));
  return [dx / d, dy / d];
}

_Frame _pose(double t, double clock, FlyingPhotoState st) {
  final f = _Frame();
  final b = f.bee, m = f.max;
  b
    ..armL = _down
    ..armR = _down
    ..crouch = 3 + 3 * math.sin(clock * 2.3)
    ..headTilt = .1 * math.sin(clock * 1.1)
    ..blink = clock % 3.4 < .12 ? 1 : 0;
  m
    ..armL = _down
    ..armR = _down
    ..crouch = 3 + 3 * math.sin(clock * 2.1 + 1)
    ..headTilt = .03 * math.sin(clock * 1.3);
  if (t < FlyingPhotoBeat.gust) return f;

  if (t < FlyingPhotoBeat.splat) {
    final u = (t - FlyingPhotoBeat.gust) /
        (FlyingPhotoBeat.splat - FlyingPhotoBeat.gust);
    final p = _along(u * u * .35 + u * .65);
    final tumble = math.cos(t * 9) * (1 - u) + u;
    f.photo = _Photo(
      p[0],
      p[1],
      filmLerp(330, 430, u),
      .5 * math.sin(t * 7) * (1 - u),
      math.max(.25, tumble.abs()) * (tumble > 0 ? 1 : -1),
    );
    b.look = _lookAt(_faceX, _faceY, p);
    final l = _lookAt(_maxX, _gy - 590, p);
    // Max is drawn mirrored, so his left is ours.
    m
      ..look = [-l[0], l[1]]
      ..eyes = 'wide'
      ..smile = 'o'
      ..brows = 1.4
      ..headTilt = l[0] * .1
      ..hair = math.sin(t * 12) * .2;
    b
      ..headTilt = b.look[0] * .8
      ..bend = -.03 * u
      ..hair = math.sin(t * 14) * .3;
    return f;
  }

  final v = t - FlyingPhotoBeat.splat;
  if (t < FlyingPhotoBeat.peel) {
    final fade = math.exp(-v * 1.1);
    final wob = math.sin(v * 26) * fade;
    final step = math.sin(v * 13);
    f.beeX = 20 * step * fade;
    b
      ..armL = [_flail[0] + .8 * wob, _flail[1], 0]
      ..armR = [_flail[0] - .8 * wob, _flail[1], 0]
      ..bend = -.13 * math.exp(-v * 5) + .035 * step
      ..footL = [0, -26 * math.max(0, step), 0]
      ..footR = [0, -26 * math.max(0, -step), 0]
      ..blink = 0;
    f.photo = _Photo(
      _faceX + f.beeX + b.bend * 480,
      _faceY + 8 * wob,
      430 * (1 + .14 * math.exp(-v * 14)),
      .06 * step,
    );
    final r = artSeg(t, FlyingPhotoBeat.reach, FlyingPhotoBeat.peel - .08);
    m
      ..eyes = 'wide'
      ..smile = r > .1 ? 'smile' : 'o'
      ..brows = 1.7 - r
      ..look = const [.9, .05]
      ..bend = -.12 * r
      ..armL = artMix(_down, const [1.55, .12, 0], r)
      ..dx = -60 * r;
    return f;
  }

  // Max swings the photo out in front of both of them.
  final u = t - FlyingPhotoBeat.peel;
  final k = artSeg(t, FlyingPhotoBeat.peel, FlyingPhotoBeat.look);
  final arms = artMix(_flail, _down, artSeg(u, 0, .35));
  b
    ..bend = .05 * math.sin(u * 9) * math.exp(-u * 2)
    ..eyes = u < .7 ? 'wide' : 'open'
    ..mouth = u < .7 ? .5 : .2
    ..look = u < .8 ? [math.sin(u * 14), .1] : const [.7, .5]
    ..armL = arms
    ..armR = arms;
  m
    ..bend = filmLerp(-.12, -.03, k)
    ..dx = filmLerp(-60, 0, k)
    ..armL = artMix(const [1.55, .12, 0], _hold, k)
    ..look = const [.55, .75]
    ..eyes = t > FlyingPhotoBeat.look && t < FlyingPhotoBeat.ask + .5
        ? 'wide'
        : 'open'
    ..brows = t > FlyingPhotoBeat.look ? 1.5 : .6
    ..mouth = st.mouth
    ..smile = 'smile';
  f.photo = _Photo(
    filmLerp(_faceX, 540, k),
    filmLerp(_faceY, _gy - 235, k) - 170 * math.sin(math.pi * k),
    filmLerp(430, 560, artOutBack(k, 1.3)),
    -.5 * math.sin(math.pi * k) - .02 * k + .012 * math.sin(clock * 1.7),
  );
  if (t > FlyingPhotoBeat.ask + 1.5 || st.chatting) {
    m
      ..look = const [0, 0]
      ..eyes = 'open'
      ..brows = .8 + .5 * math.sin(clock * .8);
  }
  if (!st.chatting) return f;

  final r = clock - st.reactAt;
  if (r >= 0 && r < 1.1) {
    final hop = math.sin(r * math.pi / .55).abs() * (1 - r / 1.4);
    final wave = artMix(_down, _up, filmSs(r / .2) * filmSs((1.1 - r) / .3));
    m
      ..eyes = 'happy'
      ..smile = 'grin'
      ..mouth = math.max(m.mouth, .35)
      ..armR = wave;
    f.maxY = -60 * hop;
    b.eyes = 'happy';
    if (st.step >= 2) {
      f.beeY = -70 * hop;
      b
        ..mouth = .6
        ..armL = wave;
    } else {
      b.headTilt = .5 * math.sin(r * 9);
    }
  }
  if (st.listening) {
    m
      ..headTilt = .1
      ..eyes = 'open'
      ..brows = 1.4;
    b
      ..look = const [.5, .35]
      ..headTilt = .5;
  }
  if (st.step >= 3) {
    m
      ..eyes = 'happy'
      ..smile = 'grin'
      ..armR = [2.35 + .12 * math.sin(clock * 5), .3, 0];
    b
      ..eyes = 'happy'
      ..mouth = .55
      ..armL = [2.35 - .12 * math.sin(clock * 5), .3, 0];
  }
  final photo = f.photo;
  if (st.snap != null && photo != null) {
    // Make room for the selfie beside it.
    final k = filmSs((clock - st.flashAt - .1) / .4);
    f.photo = _Photo(
      filmLerp(photo.x, 318, k),
      filmLerp(photo.y, _gy - 215, k),
      filmLerp(photo.width, 430, k),
      filmLerp(photo.turn, -.07, k),
    );
  }
  return f;
}

// ─── Still art, recorded once ────────────────────────────────────────────

const _roomLeft = storyLeft, _roomWidth = storySpan;

/// Drawn at (-210, -500) in scene space.
final ui.Picture _room = artRecord((c) {
  const floor = _gy + 500 - 130;
  c.drawRect(
    const Rect.fromLTWH(_roomLeft, 0, _roomWidth, floor),
    Paint()
      ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, floor),
          const [Color(0xFFFBE9C4), Color(0xFFF8DCA6)]),
  );
  c.drawRect(const Rect.fromLTWH(_roomLeft, floor, _roomWidth, 1700),
      artFill(0xFFE3B47A));
  for (var i = 0; i < 7; i++) {
    c.drawRect(
        Rect.fromLTWH(
            _roomLeft, floor + 30 + i * i * 22 + i * 40, _roomWidth, 5),
        artFill(0xFFD9A567));
  }
  c.drawRect(const Rect.fromLTWH(_roomLeft, floor - 44, _roomWidth, 44),
      artFill(0xFFFFF6E2));
  // Window.
  artBox(c, 230, 720, 470, 560, 26, 0xFFFFF8E8);
  const pane = Rect.fromLTWH(256, 746, 418, 508);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(pane, const Radius.circular(14)));
  c.drawRect(
    pane,
    Paint()
      ..shader = ui.Gradient.linear(pane.topLeft, pane.bottomLeft,
          const [Color(0xFF8FD3F7), Color(0xFFD9F2FD)]),
  );
  for (final p in const [
    [360.0, 860.0, 38.0],
    [410.0, 845.0, 50.0],
    [462.0, 864.0, 36.0],
    [570.0, 960.0, 30.0],
    [606.0, 950.0, 40.0],
  ]) {
    c.drawCircle(Offset(p[0], p[1]), p[2], artFill(0xFFFFFFFF));
  }
  for (final p in const [
    [280.0, 120.0],
    [430.0, 150.0],
    [600.0, 130.0],
  ]) {
    c.drawCircle(Offset(p[0], 1290), p[1], artFill(0xFF8CC96B));
  }
  c.restore();
  c.drawRect(const Rect.fromLTWH(456, 746, 18, 508), artFill(0xFFFFF8E8));
  // Blackboard.
  artBox(c, 800, 740, 520, 380, 22, 0xFFA8703F);
  artBox(c, 822, 762, 476, 336, 12, 0xFF3E7A64);
  artPoly(
    c,
    const [
      Offset(960, 1020),
      Offset(960, 950),
      Offset(1060, 890),
      Offset(1160, 950),
      Offset(1160, 1020),
      Offset(960, 1020),
    ],
    7,
    0xBFFFFFFF,
  );
});

void _face(Canvas c, double x, double y, double r) {
  artOval(c, x, y, r, r * 1.04, 0xFFFFD0A8);
  for (final d in const [-1, 1]) {
    artOval(c, x + d * r * .55, y + r * .36, r * .17, r * .11, 0xFFFF9E86);
    c.drawArc(
      Rect.fromCircle(
          center: Offset(x + d * r * .36, y + r * .06), radius: r * .14),
      math.pi,
      math.pi,
      false,
      artLine(6, 0xFF3B2822),
    );
  }
  c.drawArc(
    Rect.fromCircle(center: Offset(x, y + r * .26), radius: r * .3),
    .15,
    math.pi - .3,
    false,
    artLine(6, 0xFF8A3B33),
  );
}

void _hair(Canvas c, List<double> p, int color) => c.drawPath(
      Path()
        ..moveTo(p[0], p[1])
        ..quadraticBezierTo(p[2], p[3], p[4], p[5])
        ..quadraticBezierTo(p[6], p[7], p[8], p[9])
        ..quadraticBezierTo(p[10], p[11], p[12], p[13])
        ..quadraticBezierTo(p[14], p[15], p[0], p[1])
        ..close(),
      artFill(color),
    );

/// 720 × 560: father the teacher, mother the doctor, sister the student.
final ui.Picture _photoArt = artRecord((c) {
  artBox(c, 0, 0, 720, 560, 18, 0xFFFFFFFF);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(
      const Rect.fromLTWH(26, 26, 668, 452), const Radius.circular(10)));
  artBox(c, 0, 0, 720, 480, 0, 0xFFBFE6F5);
  artOval(c, 120, 500, 260, 150, 0xFF9FD07A);
  artOval(c, 560, 510, 300, 160, 0xFF8CC368);
  artOval(c, 610, 90, 40, 40, 0xFFFFE27A);
  // Father: shirt, tie, glasses, a book.
  artBox(c, 278, 300, 168, 260, 56, 0xFF5B8DD6);
  artPoly(c, const [Offset(362, 318), Offset(362, 420)], 20, 0xFFC94A3B);
  artOval(c, 362, 192, 82, 82, 0xFF3F2D26);
  _face(c, 362, 214, 72);
  _hair(
      c,
      const [
        288,
        200,
        300,
        112,
        378,
        116,
        440,
        126,
        437,
        200,
        410,
        158,
        372,
        160,
        320,
        162
      ],
      0xFF3F2D26);
  for (final x in const [336.0, 388.0]) {
    c.drawCircle(Offset(x, 218), 22, artLine(5, 0xFF2B2420));
  }
  artPoly(c, const [Offset(358, 216), Offset(366, 216)], 5, 0xFF2B2420);
  artBox(c, 388, 372, 74, 92, 8, 0xFFF2B53A);
  artBox(c, 398, 384, 54, 10, 4, 0xFFFFFFFF);
  artOval(c, 392, 430, 16, 14, 0xFFFFD0A8);
  // Mother: long hair, white coat, stethoscope.
  artOval(c, 170, 268, 84, 104, 0xFF6B4230);
  artBox(c, 92, 336, 158, 240, 54, 0xFFFFFFFF);
  artBox(c, 148, 336, 46, 200, 8, 0xFF7CCBB8);
  artPoly(c, const [Offset(148, 350), Offset(148, 480)], 5, 0xFFD5DDE6);
  artPoly(c, const [Offset(194, 350), Offset(194, 480)], 5, 0xFFD5DDE6);
  _face(c, 170, 262, 66);
  _hair(
      c,
      const [
        100,
        268,
        100,
        172,
        176,
        170,
        244,
        176,
        242,
        268,
        226,
        214,
        186,
        208,
        128,
        222
      ],
      0xFF6B4230);
  c.drawPath(
    Path()
      ..moveTo(132, 338)
      ..quadraticBezierTo(140, 420, 172, 420)
      ..quadraticBezierTo(204, 420, 208, 338)
      ..moveTo(172, 420)
      ..lineTo(172, 440),
    artLine(8, 0xFF4A5568),
  );
  artOval(c, 172, 450, 14, 14, 0xFF4A5568);
  // Sister: two pigtails, school shirt, backpack straps.
  artOval(c, 468, 330, 26, 40, 0xFF4C332A);
  artOval(c, 636, 330, 26, 40, 0xFF4C332A);
  artOval(c, 552, 300, 66, 64, 0xFF4C332A);
  artBox(c, 490, 372, 126, 200, 44, 0xFFFFFFFF);
  artPoly(c, const [Offset(516, 384), Offset(516, 480)], 20, 0xFFF07FA8);
  artPoly(c, const [Offset(590, 384), Offset(590, 480)], 20, 0xFFF07FA8);
  artPoly(c, const [Offset(552, 384), Offset(552, 420)], 12, 0xFF28477A);
  _face(c, 552, 318, 58);
  _hair(
      c,
      const [
        490,
        322,
        490,
        240,
        554,
        240,
        616,
        242,
        614,
        322,
        596,
        282,
        552,
        280,
        508,
        282
      ],
      0xFF4C332A);
  artOval(c, 480, 296, 12, 12, 0xFFF07FA8);
  artOval(c, 624, 296, 12, 12, 0xFFF07FA8);
  c.restore();
});

void _paintPhoto(Canvas c, _Photo p, {PhotoPerson? ring, double ringAt = 1}) {
  final q = p.width / 720;
  const card = Rect.fromLTWH(-360, -280, 720, 560);
  c.save();
  c.translate(p.x, p.y);
  c.rotate(p.turn);
  c.scale(q * p.flip, q);
  artShadow(c, card, 18, 0x47462308, 16, 16);
  if (p.flip < 0) {
    artBox(c, -360, -280, 720, 560, 18, 0xFFF4EBDD);
  } else {
    c.translate(-360, -280);
    c.drawPicture(_photoArt);
    if (ring != null) {
      final (x, y, rx, ry) = switch (ring) {
        PhotoPerson.mother => (170.0, 262.0, 100.0, 116.0),
        PhotoPerson.father => (362.0, 200.0, 98.0, 106.0),
        PhotoPerson.sister => (552.0, 312.0, 100.0, 94.0),
      };
      c.drawArc(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
        -1.2,
        (filmTau + .25) * ringAt,
        false,
        artLine(13, 0xFFFFC21A),
      );
    }
  }
  c.restore();
}

// ─── Painter ─────────────────────────────────────────────────────────────

class FlyingPhotoPainter extends CustomPainter {
  FlyingPhotoPainter({
    required this.film,
    required this.clock,
    required this.state,
  });

  /// Film seconds: where we are in the story.
  final double film;

  /// Free-running seconds: breathing, blinking, reactions.
  final double clock;
  final FlyingPhotoState state;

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

  /// Records what is on screen now for the selfie at the end.
  void takeSnap(Size size) {
    final height = size.height / storyUnit(size);
    state.snap = artRecord((c) => _paintAll(c, height));
    state.snapTop = math.max(0, height * .625 - 1110);
    state.flashAt = clock;
  }

  void _paintAll(Canvas c, double height) {
    final t = film;
    final f = _pose(t, clock, state);
    final settle =
        artSeg(t, FlyingPhotoBeat.chat - .3, FlyingPhotoBeat.chat + .2);
    final push = artSeg(t, FlyingPhotoBeat.look, FlyingPhotoBeat.ask) *
        (1 - artSeg(t, FlyingPhotoBeat.chat - .35, FlyingPhotoBeat.chat + .3));
    final hit = t - FlyingPhotoBeat.splat;
    final shake =
        hit > 0 && hit < .3 && !state.still ? (1 - hit / .3) * 18 : 0.0;
    final zoom =
        filmLerp(filmLerp(1.08, 1.24, artSeg(t, 1.2, 2.3)), 1.1, settle) +
            .2 * push;
    // Feet sit lower during the film, then move up to clear the answer panel.
    final ground = filmLerp(height * .72, height * .625, settle);

    c.save();
    c.translate(_w / 2 + math.sin(t * 90) * shake,
        ground + math.sin(t * 70) * shake + 130 * push);
    c.scale(zoom);
    c.translate(-filmLerp(540, 620, push), -_gy);
    c.save();
    c.translate(-210, -500);
    c.drawPicture(_room);
    c.restore();
    artLabel(
        c, 'My Family', const Offset(850, 340), 58, const Color(0xE0FFFFFF));

    void shade(double x, double k, double y) => c.drawOval(
          Rect.fromCenter(
              center: Offset(x, _gy + 6), width: 340 * k, height: 44 * k),
          Paint()..color = Color.fromRGBO(80, 40, 10, .18 * (1 + y / 300)),
        );
    shade(_tbX + f.beeX, _tbK, f.beeY);
    shade(_maxX + f.max.dx, 1, f.maxY);

    final photo = f.photo;
    // Max's hand goes over the photo only while he peels it off.
    final under = t > FlyingPhotoBeat.reach && t < FlyingPhotoBeat.peel;
    final gfx = FilmGfx(c);
    paintCelebrateTeacher(gfx, clock, f.bee, _tbX + f.beeX, _gy + f.beeY, _tbK);
    if (under && photo != null) _paintPhoto(c, photo);
    paintPuppet(gfx, 'max', clock, f.max, _maxX, _gy + f.maxY, 1);
    _wind(c, t);
    if (!under && photo != null) {
      _paintPhoto(
        c,
        photo,
        ring: state.chatting && state.step < 2 ? state.pick : null,
        ringAt: filmSs((clock - state.pickedAt) / .35),
      );
    }
    _impact(c, hit);
    artDizzy(c, _tbX, _gy - 800 * _tbK, t - FlyingPhotoBeat.peel, 1.3);
    _selfie(c);
    c.restore();
    _notebook(c, t, height);

    final flash = clock - state.flashAt;
    if (flash >= 0 && flash < .35 && !state.still) {
      c.drawRect(
          Rect.fromLTWH(-4000, 0, 9000, height),
          Paint()
            ..color = Colors.white.withValues(alpha: .95 * (1 - flash / .35)));
    }
  }

  void _selfie(Canvas c) {
    final snap = state.snap;
    if (snap == null) return;
    final k = artOutBack((clock - state.flashAt - .25) / .45, 1.4);
    if (k <= 0) return;
    const window = Rect.fromLTWH(-148, -133, 296, 236);
    c.save();
    c.translate(filmLerp(900, 778, k), _gy - 225);
    c.rotate(.08);
    c.scale(k);
    artShadow(
        c, const Rect.fromLTWH(-165, -150, 330, 320), 12, 0x4D462308, 11, 10);
    artBox(c, -165, -150, 330, 320, 12, 0xFFFFFFFF);
    c.save();
    c.clipRect(window);
    c.translate(window.left, window.top);
    c.scale(window.width / 960);
    c.translate(-60, -state.snapTop);
    c.drawPicture(snap);
    c.restore();
    artLabel(c, 'Max & Teacher B', const Offset(0, 137), 29, _ink);
    c.restore();
  }

  /// The learner's own notebook, before the gust takes the photo.
  void _notebook(Canvas c, double t, double height) {
    final y = filmLerp(height - 330, height + 420, artSeg(t, 1.3, 2.1));
    if (y > height + 380) return;
    final lift = artSeg(t, FlyingPhotoBeat.gust - .35, FlyingPhotoBeat.gust);
    c.save();
    c.translate(_w / 2, y);
    for (final d in const [-1.0, 1.0]) {
      c.drawPath(
        Path()
          ..lineTo(d * 500, -26)
          ..lineTo(d * 560, 420)
          ..lineTo(0, 440)
          ..close(),
        artFill(0xFF1D86CF),
      );
      c.drawPath(
        Path()
          ..moveTo(0, -14)
          ..quadraticBezierTo(d * 200, -62, d * 480, -34)
          ..lineTo(d * 536, 400)
          ..lineTo(0, 420)
          ..close(),
        artFill(d < 0 ? 0xFFFFFDF6 : 0xFFFFF8E8),
      );
      for (var i = 0; i < 6; i++) {
        c.drawLine(Offset(d * 50, 60.0 + i * 58),
            Offset(d * (440 + i * 9), 40.0 + i * 58), artLine(5, 0xFFDDE7EE));
      }
    }
    if (t > FlyingPhotoBeat.gust - .3 && t < 1.9) {
      final q = (t * 3) % 1;
      final x = filmLerp(470, -470, q);
      final rise = 190 * math.sin(math.pi * q);
      final page = Path()
        ..moveTo(0, -14)
        ..quadraticBezierTo(x * .5, -rise - 50, x, -rise - 30)
        ..lineTo(x * 1.1, 390 - rise)
        ..lineTo(0, 420)
        ..close();
      c.drawPath(page, artFill(0xFFFFFEFA));
      c.drawPath(page, artLine(4, 0xFFE8DEC8));
    }
    c.restore();
    if (t < FlyingPhotoBeat.gust) {
      _paintPhoto(
        c,
        _Photo(_w / 2 + 6 * math.sin(t * 40) * lift, height - 180 - 40 * lift,
            400, -.06 + .1 * lift),
      );
    }
  }

  void _wind(Canvas c, double t) {
    final a = artSeg(t, .35, .7) * (1 - artSeg(t, 2.0, 2.6));
    if (a <= 0) return;
    for (var i = 0; i < 6; i++) {
      final x = filmLerp(-300, _w + 300, (t * .9 + i * .19) % 1);
      final y = _gy - 1000 + i * 210;
      final p = Path()
        ..moveTo(x - 230, y + 14)
        ..cubicTo(x - 120, y - 34, x - 30, y + 40, x + 70, y - 4);
      if (i.isOdd) p.cubicTo(x + 150, y - 46, x + 96, y - 100, x + 62, y - 58);
      c.drawPath(
        p,
        artLine(9.0 - i % 3 * 2, 0xFFFFFFFF)
          ..color = Colors.white.withValues(alpha: a * .85),
      );
    }
  }

  void _impact(Canvas c, double u) {
    if (u < 0 || u > .45) return;
    final k = u / .45;
    final r = 270 + 190 * (1 - (1 - k) * (1 - k) * (1 - k));
    final paint = artLine(16, 0xFFFFFFFF)
      ..color = Colors.white.withValues(alpha: 1 - k);
    for (var i = 0; i < 12; i++) {
      final d = Offset.fromDirection(i / 12 * filmTau + .1);
      const at = Offset(_faceX, _faceY);
      c.drawLine(at + d * r, at + d * (r + 70), paint);
    }
  }

  @override
  bool shouldRepaint(FlyingPhotoPainter old) => true;
}
