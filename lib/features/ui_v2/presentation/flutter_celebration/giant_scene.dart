import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cast_rig.dart';
import 'celebrate_teacher.dart' show celebrateTeacherHandPoint;
import 'film_gfx.dart';
import 'film_teacher.dart';

const giantDuration = 9.8;
const _rad = 33000.0;

double _size(double t) {
  if (t < 1.05) return .40;
  if (t < 1.6) return filmLerp(.40, .78, filmSs((t - 1.05) / .42));
  if (t < 2.15) return filmLerp(.78, 1.12, filmSs((t - 1.6) / .42));
  if (t < 3) return filmLerp(1.12, 1.36, filmSs((t - 2.15) / .5));
  if (t < 6) return 1.36;
  if (t < 7.15) return filmLerp(1.36, .74, filmSs((t - 6) / 1.15));
  return .74;
}

List<double> _foot(double t) {
  if (t < 6)
    return [540, filmLerp(1500, 1640, filmSs((t - 1.05) / (3 - 1.05)))];
  if (t < 7.15) {
    return [
      filmLerp(540, 284, filmSs((t - 6) / 1.15)),
      filmLerp(1640, 1372, filmSs((t - 6) / 1.15)),
    ];
  }
  return [284, 1372];
}

double _land(double t) {
  double key(double a, double va, double b, double vb) =>
      filmLerp(va, vb, filmSs((t - a) / (b - a)));
  if (t < 1.05) return 1;
  if (t < 1.55) return math.exp(key(1.05, 0, 1.55, math.log(.46)));
  if (t < 1.6) return .46;
  if (t < 2.1) return math.exp(key(1.6, math.log(.46), 2.1, math.log(.17)));
  if (t < 2.15) return .17;
  if (t < 3.2) return math.exp(key(2.15, math.log(.17), 3.2, math.log(.064)));
  if (t < 6) return math.exp(key(3.2, math.log(.064), 6, math.log(.06)));
  if (t < 7.15) return math.exp(key(6, math.log(.06), 7.15, math.log(.037)));
  return .036;
}

double _high(double t) {
  if (t < 1.05) return 0;
  if (t < 1.6) return filmLerp(0, .16, filmSs((t - 1.05) / .55));
  if (t < 2.1) return filmLerp(.16, .42, filmSs((t - 1.6) / .5));
  if (t < 2.15) return .42;
  if (t < 3.25) return filmLerp(.46, .9, filmSs((t - 2.15) / 1.1));
  if (t < 6) return filmLerp(.9, .94, filmSs((t - 3.25) / 2.75));
  if (t < 7) return filmLerp(.94, 1, filmSs((t - 6) / 1));
  return 1;
}

List<double> _place(double t, double x, double h) {
  final c = _land(t);
  final r = _rad * c;
  final fy = _foot(t)[1];
  final a = x * c / r;
  return [
    540 + math.sin(a) * (r + h * c),
    fy + r - math.cos(a) * (r + h * c),
    a,
    c,
  ];
}

void paintGiantScene(FilmGfx g, double t, double w, double h) {
  var shake = 0.0;
  for (final a in [1.05, 1.6, 2.15]) {
    if (t > a) shake += math.exp(-(t - a) * 6);
  }
  if (t > 4.7 && t < 5.2) shake += .25 * math.sin((t - 4.7) / .5 * math.pi);
  g.save();
  g.translate(15 * shake * math.sin(t * 83), 15 * shake * math.cos(t * 71));
  _sky(g, t, w, h);
  if (t >= 6) _bigCopy(g, t);
  _city(g, t, w, h);
  _clouds(g, t, false);
  if (t <= 5) _stars(g, t);
  _teacher(g, t);
  _growthSurge(g, t);
  _passingPlane(g, t);
  _clouds(g, t, true);
  g.restore();
  _paw(g, t);
  if (t > 5) _stars(g, t);
  if (t > 5.75) _links(g, t);
}

void _growthSurge(FilmGfx g, double t) {
  for (final beat in [1.05, 1.6, 2.15]) {
    final time = (t - beat - .06) / .8;
    if (time <= 0 || time >= 1) continue;
    final spread = 1 - math.pow(1 - time, 3).toDouble();
    final [x, y] = _foot(t);
    final scale = _size(t);
    g.save();
    g.globalAlpha = math.pow(1 - time, 1.6).toDouble();
    for (final side in [-1, 1]) {
      for (var i = 0; i < 7; i++) {
        final variation = .5 + filmRnd(i + 3);
        g.fillStyle = i.isOdd ? '#FFFFFF' : '#EAF3FA';
        g.beginPath();
        g.ellipse(
          x + side * (110 * scale + 420 * spread * (.4 + .6 * filmRnd(i))),
          y - 12 - 90 * spread * filmRnd(i + 7),
          (54 - 14 * time) * variation,
          (40 - 12 * time) * variation,
          0,
          0,
          filmTau,
        );
        g.fill();
      }
    }
    g.globalCompositeOperation = 'lighter';
    g.globalAlpha = .7 * (1 - time);
    g.strokeStyle = '#FFF0BE';
    g.lineWidth = 16 * (1 - time) + 1;
    g.beginPath();
    g.ellipse(x, y, 780 * spread, 120 * spread, 0, 0, filmTau);
    g.stroke();
    g.restore();
  }
}

void _passingPlane(FilmGfx g, double t) {
  final time = (t - 2.75) / 2.6;
  if (time < 0 || time > 1) return;
  g.save();
  g.translate(
      filmLerp(-120, 1200, time), 1180 - 60 * time + 8 * math.sin(t * 3));
  g.rotate(-.05);
  final wake = g.createLinearGradient(-330, 0, -30, 0);
  wake.addColorStop(0, 'rgba(255,255,255,0)');
  wake.addColorStop(1, 'rgba(255,255,255,.8)');
  g.fillStyle = wake;
  g.fillRect(-330, -3, 300, 6);
  g.fillStyle = '#FFFFFF';
  g.beginPath();
  g.roundRect(-34, -8, 70, 17, 8.5);
  g.fill();
  g.fillStyle = '#E4674F';
  g.fill(Path()
    ..moveTo(-34, -2)
    ..lineTo(-46, -24)
    ..lineTo(-30, -24)
    ..lineTo(-16, -4)
    ..close());
  g.fillStyle = '#C9DDF0';
  g.fill(Path()
    ..moveTo(8, 2)
    ..lineTo(-14, 26)
    ..lineTo(-2, 26)
    ..lineTo(22, 2)
    ..close());
  g.restore();
}

String _mix(String a, String b, double k) {
  int ch(String c, int i) => int.parse(c.substring(i, i + 2), radix: 16);
  final rgb = [
    for (final i in [1, 3, 5])
      (ch(a, i) + (ch(b, i) - ch(a, i)) * k).round().clamp(0, 255),
  ];
  return '#${rgb.map((v) => v.toRadixString(16).padLeft(2, '0')).join()}';
}

void _sky(FilmGfx g, double t, double w, double h) {
  const sky = [
    [0.0, '#2F9BE6', '#8FD3F5', '#FFE9C9'],
    [.3, '#2484DA', '#78C3F2', '#D9F1FB'],
    [.6, '#1B4FA8', '#3F8BD8', '#A9DCF7'],
    [.85, '#0A1444', '#1B3480', '#4C8FD8'],
    [1.0, '#070B28', '#101A50', '#274A9E'],
  ];
  final high = _high(t);
  var i = 0;
  while (i < sky.length - 2 && (sky[i + 1][0] as double) < high) {
    i++;
  }
  final a = sky[i], b = sky[i + 1];
  final k = filmClamp(
      (high - (a[0] as double)) / ((b[0] as double) - (a[0] as double)));
  final grad = g.createLinearGradient(0, 0, 0, 1500);
  grad.addColorStop(0, _mix(a[1] as String, b[1] as String, k));
  grad.addColorStop(.55, _mix(a[2] as String, b[2] as String, k));
  grad.addColorStop(1, _mix(a[3] as String, b[3] as String, k));
  g.fillStyle = grad;
  g.fillRect(-60, -60, w + 120, h + 120);
  if (high < .6) {
    const x = 850.0, radius = 420.0;
    final y = 420 + 500 * high;
    g.save();
    g.globalAlpha = 1 - high / .6;
    final glow = g.createRadialGradient(x, y, 0, x, y, radius);
    glow.addColorStop(0, 'rgba(255,246,214,.9)');
    glow.addColorStop(.35, 'rgba(255,246,214,.378)');
    glow.addColorStop(1, 'rgba(255,246,214,0)');
    g.fillStyle = glow;
    g.fillRect(x - radius, y - radius, 2 * radius, 2 * radius);
    g.fillStyle = '#FFFBEA';
    g.beginPath();
    g.ellipse(x, y, 70, 70, 0, 0, filmTau);
    g.fill();
    g.restore();
  }
  final n = filmSs((high - .55) / .35);
  if (n > 0) {
    for (var j = 0; j < 150; j++) {
      final y = filmRnd(j) * 1500;
      g.globalAlpha =
          n * (1 - filmSs((y - 900) / 500)) * (.35 + .65 * filmRnd(j + 80));
      g.fillStyle = '#EFF4FF';
      g.beginPath();
      final sr = .8 + 2.4 * math.pow(filmRnd(j + 600), 3).toDouble();
      g.ellipse(filmRnd(j + 300) * w, y, sr, sr, 0, 0, filmTau);
      g.fill();
    }
    g.globalAlpha = 1;
  }
}

const _hues = [
  ['#FFF3DE', '#F2D9B6'],
  ['#FFB59A', '#EE8E78'],
  ['#8FD3CC', '#63B3B0'],
  ['#FFD98A', '#F0B95C'],
  ['#A9C6F2', '#7FA2DD'],
  ['#F6EFE6', '#D9CFC4'],
];

void _city(FilmGfx g, double t, double w, double h) {
  final c = _land(t);
  final r = _rad * c;
  final fy = _foot(t)[1];
  final far = _high(t);
  g.save();
  if (far > .4) {
    g.globalAlpha = filmSs((far - .4) / .4);
    final q =
        g.createRadialGradient(540, fy + r, r * .985, 540, fy + r, r + 190);
    q.addColorStop(0, 'rgba(150,222,255,.85)');
    q.addColorStop(.3, 'rgba(110,190,255,.34)');
    q.addColorStop(1, 'rgba(90,160,255,0)');
    g.fillStyle = q;
    g.fillRect(-60, 0, w + 120, h + 60);
    g.globalAlpha = 1;
  }
  final reach = math.min(540 / c + 500, _rad * .8);
  final farBuildings = (reach / 168).ceil();
  for (var i = -farBuildings; i <= farBuildings; i++) {
    if (filmSceneryRnd(i + 5) < .1) continue;
    final x = i * 168.0 + 60;
    final width = 168 * (.72 + .24 * filmSceneryRnd(i));
    final height = 520 +
        640 * math.pow(filmSceneryRnd(i + 31), 1.5).toDouble() +
        (x.abs() < 420 ? 160 : 0);
    final p = _place(t, x, 0);
    if (p[0] < -300 || p[0] > w + 300) continue;
    final hue = _hues[(filmSceneryRnd(i + 77) * 6).floor()];
    _building(
      g,
      p,
      width,
      height,
      front: _mix(hue[0], '#BFE3F6', .42),
      side: _mix(hue[1], '#BFE3F6', .42),
      windows: 'rgba(90,140,190,.26)',
      depth: 60,
      topRadius: 10,
      windowTop: 30,
      sideTop: 4,
    );
  }
  g.beginPath();
  g.ellipse(540, fy + r, r, r, 0, 0, filmTau);
  final ground = g.createLinearGradient(0, fy, 0, fy + 700);
  ground.addColorStop(0, _mix('#CFE6C4', '#8FD3A0', far));
  ground.addColorStop(.25, _mix('#B9D9B4', '#4FB0A0', far));
  ground.addColorStop(1, _mix('#8FBFA8', '#1C5C9A', far));
  g.fillStyle = ground;
  g.fill();
  if (far > .42) {
    g.save();
    g.globalAlpha = filmSs((far - .42) / .4);
    g.clip();
    final sea = g.createLinearGradient(0, fy, 0, fy + 700);
    sea.addColorStop(0, '#4FB3E6');
    sea.addColorStop(1, '#1B4F9C');
    g.fillStyle = sea;
    g.fillRect(-60, fy - 10, w + 120, 900);
    g.beginPath();
    const lands = [
      [-5200.0, -60.0, 4600.0, 1500.0],
      [300.0, -60.0, 5200.0, 1900.0],
      [6800.0, -60.0, 4300.0, 1300.0],
      [-3000.0, -3100.0, 2500.0, 800.0],
      [3900.0, -3500.0, 3200.0, 900.0],
      [-7600.0, -4300.0, 2400.0, 900.0],
      [600.0, -5200.0, 2000.0, 600.0],
      [8600.0, -4600.0, 2000.0, 800.0],
    ];
    for (final land in lands) {
      final p = _place(t, land[0], land[1]);
      g.moveTo(
        p[0] + land[2] * c * math.cos(p[2]),
        p[1] + land[2] * c * math.sin(p[2]),
      );
      for (var i = 1; i <= 28; i++) {
        final q = i / 28 * filmTau;
        final m = 1 +
            .13 * math.sin(q * 3 + land[0]) +
            .08 * math.sin(q * 7 + land[1]);
        final u = math.cos(q) * land[2] * c * m;
        final v = math.sin(q) * land[3] * c * m;
        g.lineTo(
          p[0] + u * math.cos(p[2]) - v * math.sin(p[2]),
          p[1] + u * math.sin(p[2]) + v * math.cos(p[2]),
        );
      }
    }
    g.lineJoin = 'round';
    g.lineWidth = 26;
    g.strokeStyle = 'rgba(150,222,240,.45)';
    g.stroke();
    final landFill = g.createLinearGradient(0, fy, 0, fy + 520);
    landFill.addColorStop(0, '#A5DDA0');
    landFill.addColorStop(1, '#4FAE93');
    g.fillStyle = landFill;
    g.fill();
    g.restore();
  }
  final near = (reach / 190).ceil();
  for (var i = -near; i <= near; i++) {
    final x = i * 190.0;
    if (x.abs() < 330) continue;
    final seed = i + 900;
    if (filmSceneryRnd(seed) < .12) continue;
    final height =
        260 + 420 * math.pow(filmSceneryRnd(seed + 31), 1.6).toDouble();
    final p = _place(t, x, 0);
    if (p[0] < -300 || p[0] > w + 300) continue;
    final hue = _hues[(filmSceneryRnd(seed + 77) * 6).floor()];
    _building(
      g,
      p,
      150,
      height,
      front: hue[0],
      side: hue[1],
      windows: 'rgba(62,104,156,.6)',
      depth: 30,
      topRadius: 12,
      windowTop: 28,
      sideTop: 5,
      windowPitch: 62,
    );
  }
  for (var i = -60; i <= 60; i++) {
    final x = i * 74 + 30 * filmSceneryRnd(i + 70);
    final p = _place(t, x, 0);
    if (p[0] < -80 || p[0] > w + 80 || x.abs() < 190) continue;
    g.save();
    g.translate(p[0], p[1]);
    g.rotate(p[2]);
    g.scaleBy(c, c);
    g.fillStyle = '#A9794F';
    g.fillRect(-4, -34, 8, 44);
    g.fillStyle = i.isOdd ? '#5DB88A' : '#79C98F';
    g.beginPath();
    g.ellipse(0, -58, 30, 36, 0, 0, filmTau);
    g.fill();
    g.restore();
  }
  if (c > .3) {
    g.save();
    g.globalAlpha = filmClamp((c - .3) / .3);
    final y = _place(t, 0, 0)[1];
    g.fillStyle = '#8FA6BF';
    g.fillRect(-60, y + 26 * c, w + 120, 250 * c);
    g.fillStyle = '#F4F7FA';
    for (var i = -12; i <= 12; i++) {
      g.beginPath();
      g.roundRect(540 + i * 150 * c - 40 * c, y + 142 * c, 80 * c, 12 * c, 4);
      g.fill();
    }
    g.fillStyle = '#EAF2EC';
    g.fillRect(-60, y + 18 * c, w + 120, 14 * c);
    g.restore();
  }
  g.restore();
}

void _building(
  FilmGfx g,
  List<double> position,
  double width,
  double height, {
  required String front,
  required String side,
  required String windows,
  required double depth,
  required double topRadius,
  required double windowTop,
  required double sideTop,
  double windowPitch = 64,
}) {
  final [x, y, angle, scale] = position;
  g.save();
  g.translate(x, y);
  g.rotate(angle);
  g.scaleBy(scale, scale);
  final corner = Radius.circular(topRadius);
  g.fillStyle = front;
  g.fill(Path()
    ..addRRect(RRect.fromRectAndCorners(
      Rect.fromLTWH(-width / 2, -height, width, height + depth),
      topLeft: corner,
      topRight: corner,
    )));
  g.fillStyle = side;
  g.fillRect(
      width * .2, -height + sideTop, width * .3, height + depth - sideTop);
  if (scale > .15) {
    g.fillStyle = windows;
    for (var floor = 0; floor < height / windowPitch - 1; floor++) {
      for (var column = 0; column < 3; column++) {
        g.fillRect(
          -width * .38 + column * width * .2,
          -height + windowTop + floor * windowPitch,
          width * .12,
          32,
        );
      }
    }
  }
  g.restore();
}

final _cloudsAt = <List<double>>[
  for (var i = 0; i < 120; i++)
    [
      (i - 60) * 330 + 260 * filmRnd(i),
      1750 + 2100 * filmRnd(i + 30),
      1.1 + 1.7 * filmRnd(i + 60),
      filmRnd(i + 90) > .5 ? 1 : 0,
    ],
];

void _cloud(FilmGfx g, double x, double y, double k, double a, double al) {
  g.save();
  g.translate(x, y);
  g.rotate(a);
  g.scaleBy(k, k);
  g.globalAlpha = al;
  final q = g.createLinearGradient(0, -150, 0, 90);
  q.addColorStop(0, '#FFFFFF');
  q.addColorStop(1, '#BFDDF6');
  g.fillStyle = q;
  g.beginPath();
  for (final c in [
    [-190.0, 10.0, 70.0],
    [-100.0, -50.0, 96.0],
    [20.0, -84.0, 120.0],
    [140.0, -36.0, 92.0],
    [220.0, 18.0, 62.0],
  ]) {
    g.ellipse(c[0], c[1], c[2], c[2], 0, 0, filmTau);
  }
  g.roundRect(-262, 0, 546, 82, 41);
  g.fill();
  g.restore();
}

void _clouds(FilmGfx g, double t, bool near) {
  final c = _land(t);
  for (final q in _cloudsAt) {
    if ((q[3] == 1) != near) continue;
    final p = _place(t, q[0] + t * 34, q[1] * (near ? .8 : 1));
    if (p[0] < -900 * c || p[0] > 1080 + 900 * c || p[1] < -400) continue;
    if (near &&
        t > 1.05 &&
        t < 6 &&
        (p[0] - 540).abs() < 200 + 420 * c * q[2] &&
        p[1] < _foot(t)[1] - 330 * _size(t)) {
      continue;
    }
    _cloud(g, p[0], p[1], q[2] * c * 1.15, p[2], near ? .93 : .8);
  }
}

Color highColor(double t) =>
    t > 4 ? const Color(0xFF4FAE93) : const Color(0xFFCFE6C4);

class _GiantPose {
  _GiantPose({
    this.crouch = 0,
    this.bend = 0,
    this.headTilt = 0,
    List<double>? armL,
    List<double>? armR,
    this.handL = 'mitt',
    this.handR = 'mitt',
  })  : armL = armL ?? const [.2, .12, 0],
        armR = armR ?? const [.2, .12, 0];

  double crouch, bend, headTilt;
  List<double> armL, armR;
  String handL, handR;
}

_GiantPose _giantPose(double t) {
  final keys = <(double, _GiantPose, double)>[
    (0, _GiantPose(), .01),
    (.35, _GiantPose(), .01),
    (
      .56,
      _GiantPose(armR: const [1.72, 2.1, 0], handR: 'point', headTilt: -.05),
      .24
    ),
    (
      .82,
      _GiantPose(armR: const [1.72, 2.1, 0], handR: 'point', headTilt: -.05),
      .2
    ),
    (
      1.03,
      _GiantPose(
          crouch: 22, armL: const [.5, -.3, 0], armR: const [.5, -.3, 0]),
      .2
    ),
    (1.3, _GiantPose(armL: const [.8, -.5, 0], armR: const [.8, -.5, 0]), .24),
    (
      1.58,
      _GiantPose(
          crouch: 22, armL: const [.5, -.3, 0], armR: const [.5, -.3, 0]),
      .2
    ),
    (1.85, _GiantPose(armL: const [.8, -.5, 0], armR: const [.8, -.5, 0]), .24),
    (
      2.13,
      _GiantPose(
          crouch: 22, armL: const [.5, -.3, 0], armR: const [.5, -.3, 0]),
      .2
    ),
    (2.45, _GiantPose(armL: const [.8, -.5, 0], armR: const [.8, -.5, 0]), .28),
    (
      2.95,
      _GiantPose(
          armL: const [.75, .7, .1],
          armR: const [.75, .7, .1],
          handL: 'open',
          handR: 'open'),
      .4
    ),
    (
      3.1,
      _GiantPose(
          armL: const [.75, .7, .1],
          armR: const [.75, .7, .1],
          handL: 'open',
          handR: 'open'),
      .1
    ),
    (
      3.35,
      _GiantPose(
          bend: .05,
          headTilt: .05,
          armL: const [.3, .1, 0],
          armR: const [2.15, .3, 0]),
      .24
    ),
    (
      3.5,
      _GiantPose(
          bend: .05,
          headTilt: .05,
          armL: const [.3, .1, 0],
          armR: const [2.15, .3, 0]),
      .1
    ),
    (
      3.95,
      _GiantPose(
          bend: -.05,
          headTilt: -.05,
          armL: const [2.15, .3, 0],
          armR: const [.3, .1, 0]),
      .36
    ),
    (
      4.1,
      _GiantPose(
          bend: -.05,
          headTilt: -.05,
          armL: const [2.15, .3, 0],
          armR: const [.3, .1, 0]),
      .1
    ),
    (
      4.5,
      _GiantPose(
          crouch: -8,
          bend: .09,
          headTilt: .06,
          armL: const [.5, .3, 0],
          armR: const [2.6, .08, 0],
          handR: 'open'),
      .34
    ),
    (
      5.5,
      _GiantPose(
          crouch: -8,
          bend: .09,
          headTilt: .06,
          armL: const [.5, .3, 0],
          armR: const [2.6, .08, 0],
          handR: 'open'),
      .2
    ),
    (5.95, _GiantPose(headTilt: .03), .34),
    (7, _GiantPose(armL: const [.62, -1.5, 0], armR: const [.62, -1.5, 0]), .4),
    (
      7.7,
      _GiantPose(armL: const [.62, -1.5, 0], armR: const [.62, -1.5, 0]),
      .2
    ),
    (
      7.95,
      _GiantPose(armL: const [.75, 1.95, 0], handL: 'up', headTilt: .04),
      .28
    ),
    (
      99,
      _GiantPose(armL: const [.75, 1.95, 0], handL: 'up', headTilt: .04),
      .2
    ),
  ];
  var i = 0;
  while (i < keys.length - 2 && keys[i + 1].$1 <= t) {
    i++;
  }
  final a = keys[i].$2;
  final next = keys[i + 1];
  final u = filmClamp((t - (next.$1 - next.$3)) / next.$3);
  final b = next.$2;
  final n = u - 1;
  final eased = u == 1 ? 1.0 : 1 + n * n * (2.4 * n + 1.4);
  List<double> mix(List<double> p, List<double> q) => [
        filmLerp(p[0], q[0], eased),
        filmLerp(p[1], q[1], eased),
        filmLerp(p[2], q[2], eased),
      ];
  final pose = _GiantPose(
    crouch: filmLerp(a.crouch, b.crouch, eased),
    bend: filmLerp(a.bend, b.bend, eased),
    headTilt: filmLerp(a.headTilt, b.headTilt, eased),
    armL: mix(a.armL, b.armL),
    armR: mix(a.armR, b.armR),
    handL: u < .45 ? a.handL : b.handL,
    handR: u < .45 ? a.handR : b.handR,
  );
  if (t > 4.5 && t < 5.45) {
    final wave = math.max(0.0, math.sin((t - 4.5) * filmTau * 1.9)) *
        (1 - filmSs((t - 5.1) / .3));
    pose.crouch -= 10 * wave;
    pose.armR = [pose.armR[0] + .1 * wave, pose.armR[1], 0];
  }
  if (t < 2.65) {
    pose.crouch += 2 * math.sin(t * 2.4);
  } else {
    pose.crouch += 2.5 * math.sin(t * 1.7);
  }
  return pose;
}

void _teacher(FilmGfx g, double t) {
  final foot = _foot(t);
  final k = _size(t);
  final pose = _giantPose(t);
  final (moodStart, mood) = switch (t) {
    < .35 => (0.0, 'idle'),
    < 2.75 => (.35, 'glare'),
    < 4.3 => (2.75, 'wonder'),
    < 5.98 => (4.3, 'idle'),
    < 6.75 => (5.98, 'idle'),
    < 7.75 => (6.75, 'idle'),
    _ => (7.75, 'idle'),
  };
  paintFilmTeacher(
    g,
    t,
    foot[0],
    foot[1],
    k,
    armL: pose.armL,
    armR: pose.armR,
    handL: pose.handL,
    handR: pose.handR,
    mood: mood,
    age: t - moodStart,
    crouch: pose.crouch,
    bend: pose.bend,
    headTilt: pose.headTilt,
    look: switch (moodStart) {
      6.75 => const [.8, -.75],
      4.3 => const [.6, -.95],
      2.75 => [t < 3.6 ? .5 : -.5, 0],
      _ => const [0, 0],
    },
    brows: switch (moodStart) {
      6.75 => 1.3,
      4.3 => .9,
      7.75 => .7,
      _ => .25,
    },
    blink: [.18, 4.15, 6.3, 7.4, 8.8].any((b) => t > b && t < b + .11) ? 1 : 0,
    mouth: 0,
  );
}

void _star(FilmGfx g, double x, double y, double r) {
  g.beginPath();
  for (var p = 0; p < 10; p++) {
    final ang = -math.pi / 2 + p * math.pi / 5;
    final rr = p.isOdd ? r * .5 : r;
    final px = x + math.cos(ang) * rr, py = y + math.sin(ang) * rr;
    if (p == 0) {
      g.moveTo(px, py);
    } else {
      g.lineTo(px, py);
    }
  }
  g.closePath();
  g.fillStyle = '#FFD86B';
  g.strokeStyle = '#FFD86B';
  g.lineWidth = r * .3;
  g.lineJoin = 'round';
  g.stroke();
  g.fill();
}

List<double> _pawAt(double t) {
  const far = [930.0, 372.0];
  const start = [1260.0, 1060.0];
  const mid = [540.0, 138.0];
  final a = filmSs((t - 4.72) / .5);
  final b = filmSs((t - 5.32) / .4);
  final c = filmSs((t - 5.82) / .42);
  var x = filmLerp(start[0], far[0], a);
  var y = filmLerp(start[1], far[1], a);
  x = filmLerp(x, mid[0], b);
  y = filmLerp(y, mid[1], b) + 120 * math.sin(b * math.pi);
  return [filmLerp(x, 1420, c), filmLerp(y, 900, c)];
}

Offset _pickPoint(double t, {required bool left}) {
  final pose = _giantPose(t);
  final foot = _foot(t);
  return celebrateTeacherHandPoint(
    arm: left ? pose.armL : pose.armR,
    left: left,
    feet: Offset(foot[0], foot[1]),
    scale: _size(t),
    crouch: pose.crouch,
    bend: pose.bend,
    headTilt: pose.headTilt,
  );
}

void _stars(FilmGfx g, double t) {
  if (t < 2.7) return;
  const catches = [3.35, 3.95];
  const targets = [Offset(322, 196), Offset(758, 196), Offset(540, 138)];
  final picks = [
    _pickPoint(catches[0], left: false),
    _pickPoint(catches[1], left: true),
    const Offset(930, 372),
  ];
  final on = filmSs((t - 2.75) / .4);
  for (var i = 0; i < 3; i++) {
    final byHand = i < 2;
    final targetRadius = byHand ? 34.0 : 44.0;
    final release = byHand ? catches[i] + .16 : 5.42;
    final landed = byHand ? release + .42 : 5.75;
    final travel = byHand ? filmSs((t - release) / .42) : 0.0;
    final point = Offset.lerp(picks[i], targets[i], travel)!;
    var x = point.dx, y = point.dy - 90 * math.sin(travel * math.pi);
    var r = filmLerp(26, targetRadius, travel);
    if (!byHand && t > 5.02) {
      final paw = _pawAt(t);
      x = t > landed ? targets[i].dx : paw[0];
      y = t > landed ? targets[i].dy : paw[1];
      r = filmLerp(26, targetRadius, filmSs((t - 5.3) / .4));
    }
    final flash = t > landed
        ? math.exp(-(t - landed) * 5)
        : byHand && t > catches[i]
            ? math.exp(-(t - catches[i]) * 6)
            : 0.0;
    final radius = r * (3.2 + 4 * flash + .3 * math.sin(t * 4 + i));
    g.save();
    g.globalAlpha = on;
    g.save();
    g.globalCompositeOperation = 'lighter';
    final glow = g.createRadialGradient(x, y, 0, x, y, radius);
    final alpha = .5 + .5 * flash;
    glow.addColorStop(0, 'rgba(255,206,110,$alpha)');
    glow.addColorStop(.35, 'rgba(255,206,110,${alpha * .42})');
    glow.addColorStop(1, 'rgba(255,206,110,0)');
    g.fillStyle = glow;
    g.fillRect(x - radius, y - radius, radius * 2, radius * 2);
    if (flash > 0) {
      g.fillStyle = Color.fromRGBO(255, 244, 214, flash);
      g.fillRect(x - 240 * flash, y - 2, 480 * flash, 4);
      g.fillRect(x - 2, y - 160 * flash, 4, 320 * flash);
    }
    g.restore();
    _star(g, x, y, r * (1 + .25 * flash));
    g.restore();
  }
}

void _links(FilmGfx g, double t) {
  const spots = [
    [322.0, 196.0],
    [758.0, 196.0],
    [540.0, 138.0],
  ];
  for (var i = 0; i < 2; i++) {
    final u = filmSs((t - (5.75 + .1 + i * .12)) / .3);
    if (u <= 0) continue;
    g.lineWidth = 3;
    g.lineCap = 'round';
    g.strokeStyle = 'rgba(255,232,170,.5)';
    g.beginPath();
    final from = i == 0 ? spots[0] : spots[2];
    final to = i == 0 ? spots[2] : spots[1];
    g.moveTo(from[0], from[1]);
    g.lineTo(filmLerp(from[0], to[0], u), filmLerp(from[1], to[1], u));
    g.stroke();
  }
}

void _paw(FilmGfx g, double t) {
  if (t < 4.7 || t > 6.3) return;
  final at = _pawAt(t);
  const sh = [1540.0, 1290.0];
  final open = t > 5.79
      ? filmSs((t - 5.79) / .12)
      : t < 5.1
          ? 1 - filmSs((t - 5.02) / .12)
          : 0.0;
  final ang = math.atan2(sh[1] - at[1], sh[0] - at[0]);
  g.save();
  g.translate(at[0], at[1]);
  g.rotate(ang);
  g.beginPath();
  g.moveTo(150, -92);
  g.bezierCurveTo(420, -120, 800, -160, 1700, -190);
  g.lineTo(1700, 190);
  g.bezierCurveTo(800, 160, 420, 120, 150, 92);
  g.closePath();
  g.fillStyle = '#B9784A';
  g.fill();
  g.beginPath();
  g.moveTo(600, -168);
  g.quadraticCurveTo(572, 0, 600, 168);
  g.lineTo(1700, 290);
  g.lineTo(1700, -290);
  g.closePath();
  g.fillStyle = '#86C24A';
  g.fill();
  g.fillStyle = '#7A4A2E';
  g.beginPath();
  g.ellipse(168, 0, 124, 112, 0, 0, filmTau);
  g.fill();
  for (final fin in [
    [-62.0, .42 + .3 * open, 116.0],
    [62.0, -.42 - .3 * open, 116.0],
    [0.0, 0.0, 60.0],
  ]) {
    g.save();
    g.translate(128, fin[0]);
    g.rotate(fin[1]);
    g.beginPath();
    g.roundRect(-fin[2], -33, fin[2] + 40, 66, 33);
    g.fill();
    g.restore();
  }
  for (final flower in [
    [690.0, -70.0],
    [760.0, 74.0],
  ]) {
    g.fillStyle = '#FFFDF2';
    for (var i = 0; i < 5; i++) {
      g.beginPath();
      g.ellipse(
        flower[0] + 25 * math.cos(i * filmTau / 5),
        flower[1] + 25 * math.sin(i * filmTau / 5),
        18,
        18,
        0,
        0,
        filmTau,
      );
      g.fill();
    }
    g.fillStyle = '#FFD23F';
    g.beginPath();
    g.ellipse(flower[0], flower[1], 13, 13, 0, 0, filmTau);
    g.fill();
  }
  g.fillStyle = '#93603F';
  g.beginPath();
  g.ellipse(190, 4, 52, 46, 0, 0, filmTau);
  g.fill();
  g.restore();
}

void _bigCopy(FilmGfx g, double t) {
  final u = 1 - math.pow(1 - filmClamp((t - 6.1) / 1.25), 3).toDouble();
  final y = filmLerp(3000, 1742, u) + 5 * math.sin(t * 1.3);
  paintPuppet(
    g,
    'copy',
    t,
    CastPose(
      armL: const [.3, .1, 0],
      armR: const [.3, .1, 0],
      jig: .006 * math.sin(t * 1.4),
      glint: t > 7.2 && t < 8 ? (t - 7.2) / .8 : 0,
      noShadow: true,
    ),
    766,
    y,
    2.02,
    daisyCopy: true,
  );
}
