import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../flutter_teacher/svg_path.dart';
import 'film_gfx.dart';

const _line = Color(0xFF4A2C1C);
const _lw = 12.5;
const _th = 12.0;
const _fr = Color(0xFF241C18);
const _sk = Color(0xFFFFDA32);
const _sk2 = Color(0xFFFCC728);
const _sk3 = Color(0xFFFFEA80);
const _shirt = Color(0xFF1594EC);
const _shirt2 = Color(0xFF0F82D6);
const _mx = 645.0;
const _up = 296.0;
const _fo = 236.0;
const _aw = 176.0;

final _body = parseSvgPath(
    'M404,394 C398,470 330,540 284,650 C236,770 220,960 212,1200 L214,1400 L646,1540 L1072,1400 L1074,1200 C1068,1010 1052,850 1004,700 C958,560 850,440 818,326 C690,290 520,310 404,394 Z');
final _bodyS = parseSvgPath(
    'M760,300 C800,460 950,610 972,840 C984,980 978,1120 970,1500 L1300,1500 L1300,260 Z');
final _hi1 = parseSvgPath('M444,488 C392,560 342,640 320,730');
final _hi2 = parseSvgPath('M306,800 L304,824');
final _stem = parseSvgPath(
    'M404,394 C390,330 368,268 350,212 C342,184 352,164 376,146 C460,88 570,58 690,58 C768,58 796,82 800,118 L818,326 C690,306 530,322 404,394 Z');
final _stemS =
    parseSvgPath('M720,40 L900,40 L900,360 L736,360 C744,240 742,140 720,40 Z');
final _stemH = parseSvgPath('M404,186 C480,136 580,108 686,104');
final _shirtP = parseSvgPath(
    'M206,1200 L648,1472 L1084,1200 L1118,1271 C1130,1380 1090,1440 1070,1536 C1086,1640 1096,1740 1104,1817 L1126,2150 C960,2186 800,2186 668,2176 L646,2128 L624,2176 C480,2186 330,2186 162,2150 L182,1817 C192,1720 206,1620 220,1540 C200,1440 160,1380 172,1271 Z');
final _shirtS = parseSvgPath(
    'M1010,1300 L1300,1300 L1300,2660 L1066,2660 C1060,2000 1040,1600 1010,1300 Z');
final _shirtLine = parseSvgPath(
    'M220,1540 C206,1620 192,1720 182,1817 L162,2150 C330,2186 480,2186 624,2176 L646,2128 L668,2176 C800,2186 960,2186 1126,2150 L1104,1817 C1096,1720 1084,1620 1070,1540');
final _placket =
    parseSvgPath('M648,1472 C622,1488 620,1508 620,1540 L624,2176');
final _strap = parseSvgPath('M960,1380 C880,1500 700,1660 478,1818 L330,1920');
final _shoe = parseSvgPath(
    'M258,2488 C262,2570 250,2600 214,2638 C182,2672 168,2708 168,2756 L168,2778 Q170,2820 212,2820 L576,2820 Q618,2820 618,2778 L612,2640 C608,2580 606,2540 606,2488 C500,2464 360,2464 258,2488 Z');
final _sole = parseSvgPath('M100,2752 L700,2752 L700,2900 L100,2900 Z');
final _soleL = parseSvgPath('M168,2752 L618,2752');
final _shoeS =
    parseSvgPath('M520,2440 C540,2560 530,2660 536,2760 L700,2760 L700,2440 Z');
final _lace = parseSvgPath('M316,2584 L440,2576 M324,2622 L452,2614');
final _stripe = parseSvgPath('M236,2760 L300,2640 M322,2760 L386,2640');
final _bag = parseSvgPath(
    'M44,1900 Q46,1872 78,1872 L372,1884 Q404,1886 402,1916 L386,2256 Q384,2290 350,2288 L58,2270 Q26,2268 28,2234 Z');
final _flap = parseSvgPath(
    'M44,1900 Q46,1872 78,1872 L372,1884 Q404,1886 402,1916 L396,2062 Q392,2090 362,2088 L66,2076 Q34,2072 36,2044 Z');
final _clasp = parseSvgPath(
    'M184,2040 Q186,2024 202,2024 L240,2026 Q256,2028 255,2044 L250,2128 Q248,2144 232,2143 L196,2140 Q180,2138 181,2122 Z');
final _flapLine = parseSvgPath('M76,1904 L360,1916');
final _collar = parseSvgPath(
    'M206,1200 C190,1212 168,1256 174,1276 C214,1344 270,1416 322,1468 Q338,1484 356,1470 C410,1424 456,1418 520,1428 C580,1436 610,1456 648,1472 Z');
final _collarLine = parseSvgPath(
    'M648,1472 L222,1204 Q206,1194 198,1212 C184,1240 170,1262 178,1280 C214,1344 270,1416 322,1468 Q338,1484 356,1470 C410,1424 456,1418 520,1428');

class CelebrateTeacherPose {
  CelebrateTeacherPose({
    this.dx = 0,
    this.crouch = 0,
    this.hipX = 0,
    this.bend = 0,
    this.headTilt = 0,
    this.nod = 0,
    this.hair = 0,
    this.stem = 0,
    this.bag = 0,
    List<double>? armL,
    List<double>? armR,
    List<double>? footL,
    List<double>? footR,
    this.handL = 'mitt',
    this.handR = 'mitt',
    this.look = const [0, 0],
    this.eyes = 'open',
    this.mouth = 0,
    this.mood = 'idle',
    this.age = 9,
    this.blink = 0,
    this.brows = 0,
    this.noShadow = false,
  })  : armL = armL ?? const [.2, .12, 0],
        armR = armR ?? const [.2, .12, 0],
        footL = footL ?? const [0, 0, 0],
        footR = footR ?? const [0, 0, 0];

  double dx, crouch, hipX, bend, headTilt, nod, hair, stem, bag;
  List<double> armL, armR, footL, footR, look;
  String handL, handR, eyes, mood;
  double mouth, age, blink, brows;
  bool noShadow;
}

void _pen(FilmGfx g, double w, Color c) {
  g.lineWidth = w;
  g.strokeStyle = c;
}

void _fill(FilmGfx g, Path p, Color c) {
  g.fillStyle = c;
  g.fill(p);
}

void _stroke(FilmGfx g, Path p, [double w = _lw, Color c = _line]) {
  _pen(g, w, c);
  g.stroke(p);
}

void _part(FilmGfx g, Path p, Color c, [void Function()? inner]) {
  _fill(g, p, c);
  if (inner != null) {
    g.save();
    g.clip(p);
    inner();
    g.restore();
  }
  _stroke(g, p);
}

void _el(FilmGfx g, double x, double y, double a, double b, Color c,
    [double r = 0]) {
  g.fillStyle = c;
  g.beginPath();
  g.ellipse(x, y, math.max(0, a), math.max(0, b), r, 0, filmTau);
  g.fill();
}

void _cv(FilmGfx g, List<num> a, List<num> q, List<num> b, double w, Color c) {
  g.beginPath();
  g.moveTo(a[0].toDouble(), a[1].toDouble());
  g.quadraticCurveTo(
      q[0].toDouble(), q[1].toDouble(), b[0].toDouble(), b[1].toDouble());
  _pen(g, w, c);
  g.stroke();
}

void _flower(FilmGfx g, double x, double y, double r, [double a = 0]) {
  g.save();
  g.translate(x, y);
  g.rotate(a);
  for (var i = 0; i < 5; i++) {
    g.save();
    g.rotate(i * filmTau / 5);
    _el(g, 0, -r * .62, r * .36, r * .40, const Color(0xFFFFFFFF));
    g.restore();
  }
  _el(g, 0, 0, r * .44, r * .44, const Color(0xFFFFFFFF));
  _el(g, 0, 0, r * .29, r * .29, const Color(0xFFFFC51C));
  g.restore();
}

List<double> _openUp(List<double> a) {
  final h = 1 - filmSs((a[0] - .2) / .4);
  return [a[0] + .23 * h, a[1] - .16 * h, a.length > 2 ? a[2] : 0];
}

/// Point just beyond the wrist, where Teacher B catches a star.
Offset celebrateTeacherHandPoint({
  required List<double> arm,
  required bool left,
  required Offset feet,
  required double scale,
  required double crouch,
  required double bend,
  required double headTilt,
}) {
  const rigScale = 3.78, hip = 2160.0, floor = 2820.0;
  final side = left ? -1 : 1;
  final opened = _openUp(arm);
  final upper = opened[0] * side;
  final forearm = upper + opened[1] * side;
  final tilt = bend * .8 + headTilt * .30;
  final x = (left ? 205 : _mx * 2 - 205) +
      math.sin(upper) * _up +
      math.sin(forearm) * (_fo + 120) -
      _mx;
  final y =
      1400 + math.cos(upper) * _up + math.cos(forearm) * (_fo + 120) - hip;
  return feet +
      Offset(
            x * math.cos(tilt) - y * math.sin(tilt),
            x * math.sin(tilt) +
                y * math.cos(tilt) +
                crouch * rigScale +
                hip -
                floor,
          ) *
          (scale / rigScale);
}

class _Cap {
  const _Cap(this.x0, this.y0, this.x1, this.y1, this.w);
  final double x0, y0, x1, y1, w;
}

void _arm(
    FilmGfx g, double sx, double sy, double s, List<double> arm, String hand) {
  final opened = _openUp(arm);
  final u = opened[0] * s, f = u + opened[1] * s;
  final ex = sx + math.sin(u) * _up, ey = sy + math.cos(u) * _up;
  final wx = ex + math.sin(f) * _fo, wy = ey + math.cos(f) * _fo;
  final up = hand == 'up';
  final bone = Path()
    ..moveTo(sx, sy)
    ..lineTo(filmLerp(ex, sx, .46), filmLerp(ey, sy, .46))
    ..quadraticBezierTo(ex, ey, filmLerp(ex, wx, .46), filmLerp(ey, wy, .46))
    ..lineTo(wx, wy);
  final ang = up ? opened[0] * .06 * s : math.pi - (f + opened[2] * s);
  final blobs = hand == 'open'
      ? const [_Cap(0, -52, 0, -70, 192)]
      : hand == 'up'
          ? const [_Cap(-34, -66, 14, -66, 186)]
          : hand == 'point'
              ? const [_Cap(-24, -58, 22, -58, 184)]
              : const [_Cap(0, -40, 0, -78, 190)];
  final fingers = hand == 'open'
      ? const [
          _Cap(-62, -104, -108, -196, 78),
          _Cap(-2, -126, -8, -248, 80),
          _Cap(58, -100, 100, -194, 76),
        ]
      : hand == 'up'
          ? const [
              _Cap(20, -124, 88, -124, 62),
              _Cap(20, -68, 98, -68, 62),
              _Cap(20, -12, 86, -12, 60),
            ]
          : hand == 'point'
              ? const [
                  _Cap(-72, -98, -76, -132, 66),
                  _Cap(-8, -112, -8, -152, 68),
                  _Cap(62, -100, 78, -296, 80),
                ]
              : const <_Cap>[];
  final thumb = hand == 'open'
      ? const [_Cap(66, -32, 160, -70, 70)]
      : hand == 'up'
          ? const [_Cap(-44, -110, -78, -226, 98)]
          : hand == 'mitt'
              ? const [_Cap(70, -20, 84, -78, 74)]
              : const <_Cap>[];
  final all = [...blobs, ...fingers, ...thumb];
  void draw(_Cap q, double w, Color c, [double dx = 0, double dy = 0]) {
    g.beginPath();
    g.moveTo(q.x0 + dx, q.y0 + dy);
    g.lineTo(q.x1 + dx + .01, q.y1 + dy);
    _pen(g, w, c);
    g.stroke();
  }

  void handDraw(void Function() fn) {
    g.save();
    g.translate(wx, wy);
    g.rotate(ang);
    g.scaleBy(s > 0 ? -1.12 : 1.12, 1.12);
    fn();
    g.restore();
  }

  g.lineCap = 'round';
  g.lineJoin = 'round';
  _stroke(g, bone, _aw + _lw);
  handDraw(() {
    for (final q in all) {
      draw(q, q.w + _lw, _line);
    }
  });
  _stroke(g, bone, _aw - _lw, _sk2);
  handDraw(() {
    for (final q in all) {
      draw(q, q.w - _lw, _sk2);
    }
  });
  g.save();
  g.translate(-13, -10);
  _stroke(g, bone, _aw - _lw - 34, _sk);
  g.restore();
  final lx = s > 0 ? 8.0 : -8.0;
  handDraw(() {
    for (final q in all) {
      draw(q, q.w - _lw - 22, _sk, math.cos(ang) * lx, -6);
    }
  });
}

void _sleeve(FilmGfx g, double sx, double sy, double s, List<double> arm) {
  final u = _openUp(arm)[0] * s;
  final d = [math.sin(u), math.cos(u)];
  final n = [d[1] * s, -d[0] * s];
  List<double> w(double a, double o) =>
      [sx + d[0] * a + n[0] * o, sy + d[1] * a + n[1] * o];
  double xOf(double x) => _mx + s * (x - _mx);
  final q = [xOf(1116), 1284.0];
  final pit = [xOf(1070), 1544.0];
  final c1 = w(60, 134),
      c2 = w(150, 146),
      hO = w(246, 124),
      hO2 = w(254, 104),
      hI = w(244, -104),
      m = w(150, -84);
  final path = Path()
    ..moveTo(q[0], q[1])
    ..cubicTo(c1[0], c1[1], c2[0], c2[1], hO[0], hO[1])
    ..quadraticBezierTo(w(256, 120)[0], w(256, 120)[1], hO2[0], hO2[1])
    ..lineTo(hI[0], hI[1]);
  final rest = math.cos(u) > .7;
  if (rest) {
    path.lineTo(w(246, -104)[0], w(246, -104)[1]);
  } else {
    path.quadraticBezierTo(m[0], m[1], pit[0], pit[1]);
  }
  final fill = Path.from(path);
  if (rest) fill.lineTo(pit[0], pit[1]);
  fill
    ..lineTo(xOf(1000), 1500)
    ..lineTo(xOf(1000), 1330)
    ..close();
  _fill(g, fill, _shirt);
  g.save();
  g.clip(fill);
  final flowerAt = w(106, 4);
  _flower(g, flowerAt[0], flowerAt[1], 102, u + .25 * s);
  g.restore();
  _stroke(g, path);
  if (rest) {
    _stroke(
        g,
        Path()
          ..moveTo(pit[0], pit[1])
          ..lineTo(hI[0], hI[1]));
  }
}

void _face(FilmGfx g, CelebrateTeacherPose o, double t, {required bool film}) {
  final look = o.look;
  final joy = o.eyes == 'happy';
  final glare = o.mood == 'glare';
  final wonder = film && o.mood == 'wonder';
  g.globalAlpha = .55;
  _el(g, _mx - 252, 1042, 57, 36, const Color(0xFFFF9A2E));
  _el(g, _mx + 252, 1042, 57, 36, const Color(0xFFFF9A2E));
  g.globalAlpha = 1;
  for (final eye in [
    [_mx - 158, 855.0, 110.0, 122.0, 24.0, 4.0, -1.0],
    [_mx + 158, 855.0, 110.0, 122.0, -24.0, 4.0, 1.0],
  ]) {
    final x = eye[0], y = eye[1], rx = eye[2], ry = eye[3];
    if (glare) continue;
    if (joy) {
      _cv(g, [x - 76, y + 28], [x, y - 112], [x + 76, y + 28], 34,
          const Color(0xFF33201A));
      continue;
    }
    if (o.blink > .9) {
      _cv(g, [x - 78, y + 8], [x, y + 74], [x + 78, y + 8], 30,
          const Color(0xFF33201A));
      continue;
    }
    g.save();
    g.translate(x, y);
    final e = Path()
      ..addOval(
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2));
    _fill(g, e, const Color(0xFFFFFFFF));
    g.save();
    g.clip(e);
    if (film) {
      final upperShade = Path()
        ..moveTo(-200, -240)
        ..lineTo(200, -240)
        ..lineTo(200, -ry * .62)
        ..quadraticBezierTo(0, -ry * .86, -200, -ry * .62)
        ..close();
      _fill(g, upperShade, const Color(0x4DE6D3DA));
    }
    final px = eye[4] + look[0] * 30, py = eye[5] + look[1] * 38;
    final pupil = wonder ? 1.26 : 1.0;
    _el(g, px, py, 49 * pupil, 69 * pupil, const Color(0xFF241C18));
    _el(g, px - 9 * pupil, py - 27 * pupil, 19 * pupil, 20 * pupil,
        const Color(0xFFFFFFFF));
    if (wonder) {
      final twinkle = 3 * math.sin(t * 7 + eye[6]);
      _el(g, px, py + 44, 38, 26, const Color(0xFF6B4A33));
      _el(g, px + 22 + twinkle, py + 34, 12, 13, const Color(0xFFFFFFFF));
      _el(g, px - 20 - twinkle, py + 50, 7, 8, const Color(0xFFFFFFFF));
    }
    g.restore();
    g.restore();
  }
  if (glare) {
    for (final glass in [
      [_mx - 178, 851.0, 153.0],
      [_mx + 178, 851.0, 153.0],
    ]) {
      g.save();
      g.beginPath();
      g.ellipse(glass[0], glass[1], glass[2], glass[2], 0, 0, filmTau);
      g.clip();
      g.fillStyle = const Color(0xFFF6FBFF);
      g.fillRect(glass[0] - 200, glass[1] - 200, 400, 400);
      final u = ((o.age * .7) % 1.6) * 560 - 330;
      g.fillStyle = const Color(0xFFB4D0F2);
      g.beginPath();
      g.moveTo(glass[0] + u, glass[1] - 200);
      g.lineTo(glass[0] + u + 90, glass[1] - 200);
      g.lineTo(glass[0] + u - 60, glass[1] + 200);
      g.lineTo(glass[0] + u - 150, glass[1] + 200);
      g.closePath();
      g.fill();
      g.restore();
    }
  }
  _pen(g, 35, _fr);
  for (final glass in [
    [_mx - 178, 851.0, 153.0],
    [_mx + 178, 851.0, 153.0],
  ]) {
    g.beginPath();
    g.ellipse(glass[0], glass[1], glass[2], glass[2], 0, 0, filmTau);
    g.stroke();
  }
  g.lineCap = 'butt';
  _cv(g, [_mx - 42, 838], [_mx, 826], [_mx + 42, 838], 50, _fr);
  g.lineCap = 'round';
  if (film) {
    for (final side in [-1, 1]) {
      g.beginPath();
      g.ellipse(
          _mx + side * 178, 851, 155, 155, 0, math.pi * 1.21, math.pi * 1.39);
      _pen(g, 11, const Color(0x6BFFFFFF));
      g.stroke();
    }
  }
  for (final b in [
    [_mx - 168, 598.0, 0],
    [_mx + 168, 598.0, 1],
  ]) {
    g.save();
    final left = b[2] == 0;
    final brow = film && glare ? (left ? -24.0 : -20.0) : o.brows * 26;
    g.translate(b[0].toDouble(), b[1].toDouble() - brow);
    if (film && glare) {
      g.rotate(left ? .26 : -.26);
      _cv(g, [-60, 0], [0, -10], [60, 0], 37, _fr);
    } else if (left) {
      _cv(g, [-62, 24], [-14, -48], [64, 0], 37, _fr);
    } else {
      _cv(g, [62, 24], [14, -48], [-64, 0], 37, _fr);
    }
    g.restore();
  }
  if (glare) {
    _cv(g, [_mx - 100, 1076], [_mx + 36, 1152], [_mx + 116, 1040], 24, _line);
    _cv(g, [_mx + 98, 1028], [_mx + 126, 1026], [_mx + 140, 1050], 18, _line);
    final r = 120 * math.sin(filmClamp((o.age - .45) / .6) * math.pi);
    if (film && r > .01) {
      g.save();
      g.translate(960, 740);
      g.rotate(o.age * 1.4);
      final sparkle = Path()
        ..moveTo(0, -r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..quadraticBezierTo(0, 0, 0, r)
        ..quadraticBezierTo(0, 0, -r, 0)
        ..quadraticBezierTo(0, 0, 0, -r)
        ..close();
      _fill(g, sparkle, const Color(0xFFFFFFFF));
      g.restore();
    }
  } else if (o.mouth >= .07) {
    final sy = .26 + o.mouth * .86;
    final mouth = Path()
      ..moveTo(-136, 14)
      ..cubicTo(-138, -8, -118, -14, -94, -8)
      ..cubicTo(-34, 8, 34, 8, 94, -8)
      ..cubicTo(118, -14, 138, -8, 136, 14)
      ..cubicTo(126, 112, 76, 178, 0, 178)
      ..cubicTo(-76, 178, -126, 112, -136, 14)
      ..close();
    final placed = mouth.transform((Matrix4.identity()
          ..translateByDouble(_mx, 1034, 0, 1)
          ..scaleByDouble(.96, sy, 1, 1))
        .storage);
    _part(g, placed, const Color(0xFF5E2A22), () {
      _el(g, _mx, 1034 + 176 * sy, 122, 30 + 50 * sy, const Color(0xFFFA6A61));
    });
  } else {
    g.beginPath();
    g.moveTo(_mx - 102, 1058);
    g.bezierCurveTo(_mx - 62, 1120, _mx + 62, 1120, _mx + 102, 1058);
    _pen(g, 23, _line);
    g.stroke();
  }
}

/// Full-body Teacher B used by the Nice and Great films.
Path _mirror(Path path) => path.transform((Matrix4.identity()
      ..translateByDouble(_mx * 2, 0, 0, 1)
      ..scaleByDouble(-1, 1, 1, 1))
    .storage);

List<double> _mix(List<double> a, List<double> b, double u) =>
    [a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u];

void paintCelebrateTeacher(
  FilmGfx g,
  double t,
  CelebrateTeacherPose o,
  double x,
  double gy,
  double k, {
  bool shorts = true,
}) {
  const fs = 3.78, floor = 2820.0, hip = 2160.0;
  final q = k / fs;
  final tilt = o.bend * .8 + o.headTilt * .30;
  final c = math.cos(tilt), s = math.sin(tilt);
  final tx = o.hipX * fs, ty = o.crouch * fs;
  List<double> at(double px, double py) => [
        _mx + tx + (px - _mx) * c - (py - hip) * s,
        hip + ty + (px - _mx) * s + (py - hip) * c,
      ];
  g.save();
  g.lineCap = 'round';
  g.lineJoin = 'round';
  g.translate(x + o.dx * k, gy);
  g.scaleBy(q, q);
  g.translate(-_mx, -floor);
  if (!o.noShadow) _el(g, _mx, floor - 4, 600, 52, const Color(0x33601E28));

  final parts = <Path>[];
  final limbs = <List<Object>>[];
  final feet = <int, List<double>>{};
  final kneeY = shorts ? 2625.0 : 2520.0;
  final kneeO = shorts ? 372.0 : 376.0;
  final kneeI = shorts ? 56.0 : 52.0;
  for (final side in [-1, 1]) {
    final foot = side < 0 ? o.footL : o.footR;
    final ax = _mx + side * 217, ay = 2500.0;
    final rot = foot[2] * side * .6;
    final rc = math.cos(rot), rn = math.sin(rot);
    List<double> ankle(double px, double py) => [
          ax +
              foot[0] * fs +
              side * foot[2].abs() * 130 +
              (px - ax) * rc -
              (py - ay) * rn,
          ay + foot[1] * fs + (px - ax) * rn + (py - ay) * rc,
        ];
    feet[side] = [
      ax,
      ay,
      foot[0] * fs + side * foot[2].abs() * 130,
      foot[1] * fs,
      rot
    ];
    final hO = at(_mx + side * 412, hip - 60);
    final hI = at(_mx + side * 34, hip + 84);
    final kO = ankle(_mx + side * kneeO, kneeY);
    final kI = ankle(_mx + side * kneeI, kneeY);
    final b = math.max(0, ty - foot[1] * fs) * .55;
    parts.add(Path()
      ..moveTo(hO[0], hO[1])
      ..quadraticBezierTo((hO[0] + kO[0]) / 2 + side * (16 + b),
          (hO[1] + kO[1]) / 2, kO[0], kO[1])
      ..lineTo(kI[0], kI[1])
      ..quadraticBezierTo(
          (hI[0] + kI[0]) / 2 + side * 10, (hI[1] + kI[1]) / 2, hI[0], hI[1])
      ..lineTo(
          at(_mx - side * 30, hip + 84)[0], at(_mx - side * 30, hip + 84)[1])
      ..lineTo(
          at(_mx - side * 30, hip - 60)[0], at(_mx - side * 30, hip - 60)[1])
      ..close());
    limbs.add([side, hO, hI, kO, kI]);
  }
  for (final p in parts) {
    _stroke(g, p, _lw * 2);
  }
  for (final p in parts) {
    _fill(g, p, _sk);
  }
  if (shorts) {
    for (final limb in limbs) {
      final side = limb[0] as int;
      final hO = limb[1] as List<double>;
      final hI = limb[2] as List<double>;
      final kO = limb[3] as List<double>;
      final kI = limb[4] as List<double>;
      List<double> outer(double u, [double w = 0]) {
        final q = _mix(hO, kO, u);
        return [q[0] + side * w, q[1]];
      }

      List<double> inner(double u, [double w = 0]) {
        final q = _mix(hI, kI, u);
        return [q[0] - side * w, q[1]];
      }

      final sock = Path()
        ..moveTo(outer(.74, 10)[0], outer(.74, 10)[1])
        ..lineTo(outer(1, 6)[0], outer(1, 6)[1])
        ..quadraticBezierTo(
          (outer(1, 6)[0] + inner(1, 6)[0]) / 2,
          (outer(1, 6)[1] + inner(1, 6)[1]) / 2 + 10,
          inner(1, 6)[0],
          inner(1, 6)[1],
        )
        ..lineTo(inner(.69, 10)[0], inner(.69, 10)[1])
        ..close();
      _part(g, sock, const Color(0xFFFFFFFF), () {
        for (final u in [.79, .87]) {
          final a = outer(u, 40), b = inner(u - .03, 40);
          _stroke(
              g,
              Path()
                ..moveTo(a[0], a[1])
                ..lineTo(b[0], b[1]),
              26,
              const Color(0xFFFFC62B));
        }
      });
      final h1 = _mix(hO, kO, .47)..[0] += side * 34;
      final h2 = _mix(hI, kI, .36)..[0] -= side * 8;
      final short = Path()
        ..moveTo(hO[0] + side * 10, hO[1])
        ..lineTo(h1[0], h1[1])
        ..quadraticBezierTo(
            (h1[0] + h2[0]) / 2, (h1[1] + h2[1]) / 2 + 22, h2[0], h2[1])
        ..lineTo(hI[0] - side * 44, hI[1])
        ..lineTo(hI[0] - side * 44, hO[1])
        ..close();
      _part(g, short, const Color(0xFFC99F68), () {
        g.fillStyle = const Color(0xFFB18650);
        g.fillRect((side > 0 ? h1[0] : h2[0]) - 120, hO[1] - 40, 220, 700);
      });
    }
  }
  for (final side in [-1, 1]) {
    final f = feet[side]!;
    g.save();
    g.translate(f[0] + f[2], f[1] + f[3]);
    g.rotate(f[4]);
    g.translate(-f[0], -f[1]);
    if (shorts) {
      g.translate(0, floor * .24);
      g.scaleBy(1, .76);
    }
    final drawn = side < 0 ? _shoe : _mirror(_shoe);
    _part(g, drawn, const Color(0xFFFFFFFF), () {
      if (side < 0) {
        _fill(g, _shoeS, const Color(0xFFE6E5F0));
      } else {
        g.save();
        g.translate(500, 0);
        _fill(g, _shoeS, const Color(0xFFE6E5F0));
        g.restore();
      }
      if (shorts)
        _stroke(g, side < 0 ? _stripe : _mirror(_stripe), 36,
            const Color(0xFFFFC62B));
      _fill(g, _sole, const Color(0xFFD9DAE4));
      _stroke(g, side < 0 ? _soleL : _mirror(_soleL), 13);
    });
    _stroke(g, side < 0 ? _lace : _mirror(_lace), 13);
    g.restore();
  }

  g.translate(tx, ty);
  g.translate(_mx, hip);
  g.rotate(tilt);
  g.translate(-_mx, -hip);
  final lateL = o.armL[0] > 1.25 || o.armL[0] + o.armL[1] > 2.2;
  final lateR = o.armR[0] > 1.25 || o.armR[0] + o.armR[1] > 2.2;
  if (!lateL) _arm(g, 205, 1400, -1, o.armL, o.handL);
  if (!lateR) _arm(g, _mx * 2 - 205, 1400, 1, o.armR, o.handR);
  _part(g, _body, _sk, () {
    _fill(g, _bodyS, _sk2);
    _stroke(g, _hi1, 30, _sk3);
    _stroke(g, _hi2, 28, _sk3);
  });
  g.save();
  g.translate(610, 340);
  g.rotate(o.stem * .35 + o.hair * .4);
  g.translate(-610, -340);
  _part(g, _stem, const Color(0xFF8B4F24), () {
    _fill(g, _stemS, const Color(0xFF7A4219));
    _stroke(g, _stemH, 24, const Color(0xFFA8683A));
  });
  g.restore();
  _fill(g, _shirtP, _shirt);
  g.save();
  g.clip(_shirtP);
  _fill(g, _shirtS, _shirt2);
  _flower(g, 415, 1640, 120);
  _flower(g, 921, 1726, 120, .1);
  _flower(g, 500, 2030, 106, .3);
  _flower(g, 930, 2070, 100, -.1);
  _stroke(g, _placket, _th);
  for (final y in [1552.0, 1782.0, 2012.0]) {
    _el(g, 668, y, 37, 37, _line);
    _el(g, 668, y, 27, 27, const Color(0xFFFFFFFF));
  }
  g.lineCap = 'butt';
  _stroke(g, _strap, 124);
  _stroke(g, _strap, 90, const Color(0xFF8B4F24));
  g.lineCap = 'round';
  g.restore();
  _stroke(g, _shirtLine);
  if (!lateL) _sleeve(g, 205, 1400, -1, o.armL);
  if (!lateR) _sleeve(g, _mx * 2 - 205, 1400, 1, o.armR);
  for (final side in [1.0, -1.0]) {
    g.save();
    g.translate(_mx + 2, 0);
    g.scaleBy(side, 1);
    g.translate(-_mx - 2, 0);
    _fill(g, _collar, _shirt);
    _stroke(g, _collarLine);
    g.restore();
  }
  void place() {
    g.translate(_mx + o.look[0] * 16, 900 + o.look[1] * 12 + o.nod * 2.4);
    g.rotate(o.headTilt * .12);
    g.translate(-_mx, -900);
  }

  g.save();
  place();
  g.beginPath();
  for (final side in [-1, 1]) {
    g.moveTo(_mx + side * 318, 846);
    g.lineTo(_mx + side * 424, 868);
  }
  _pen(g, 40, _fr);
  g.stroke();
  g.restore();
  g.save();
  place();
  _face(g, o, t, film: !shorts);
  g.restore();
  if (lateL) {
    _arm(g, 205, 1400, -1, o.armL, o.handL);
    _sleeve(g, 205, 1400, -1, o.armL);
  }
  if (lateR) {
    _arm(g, _mx * 2 - 205, 1400, 1, o.armR, o.handR);
    _sleeve(g, _mx * 2 - 205, 1400, 1, o.armR);
  }
  g.save();
  g.translate(372, 1900);
  g.rotate(o.bag - tilt * .6);
  g.translate(-372, -1900);
  _part(g, _bag, const Color(0xFF7A4219), () {
    g.fillStyle = const Color(0xFF69370F);
    g.fillRect(300, 1800, 160, 600);
  });
  _part(g, _flap, const Color(0xFFA5642B), () {
    _stroke(g, _flapLine, 16, const Color(0xFFC07E42));
  });
  _part(g, _clasp, const Color(0xFFC98A45));
  g.restore();
  g.restore();
}
