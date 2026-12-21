import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cast_rig.dart';
import 'film_gfx.dart';
import 'film_teacher.dart';

const moonDuration = 9.0;

double _alt(double t) {
  if (t < 1.5) return 0;
  return (9000 *
          (1 - math.pow(1 - filmClamp((t - 1.5) / (4.5 - 1.5 - .35)), 2.3)))
      .toDouble();
}

List<double> _cam(double t) {
  final k = filmSs((t - 4.7) / 1.1);
  return [filmLerp(1.9, 1, k), filmLerp(540, 430, k), filmLerp(1240, 1126, k)];
}

List<double> _where(double t) {
  if (t < 1.5) return [540, 1352, 1.1];
  final c = _cam(t);
  if (t >= 4.5) return [c[1], c[2], .62 * c[0]];
  final up = t - 1.5;
  final jump = 490 * _out(up / .22, 2) * (1 - filmSs((up - .16) / .75));
  final y = 1352 -
      jump +
      filmLerp(0, -70, filmSs(up / .9)) +
      10 * math.sin(t * 5) * (1 - filmSs((t - 3.4) / .3));
  final floatArc = -110 * math.sin(filmClamp((t - 3.45) / 1.05) * math.pi);
  final d = filmSs((t - 3.75) / (4.5 - 3.75));
  return [
    540,
    filmLerp(y, 1240, d) + floatArc,
    filmLerp(1.1, .62 * 1.9, filmSs(up / 1.2))
  ];
}

double _out(double k, [double p = 3]) =>
    1 - math.pow(1 - filmClamp(k), p).toDouble();

void paintMoonScene(FilmGfx g, double t, double w, double h) {
  final up = t - 1.5;
  final sh = up > 0 ? math.exp(-up * 3.2) : .16 * filmSs((t - 1) / .5);
  g.save();
  g.translate(13 * sh * math.sin(t * 83), 13 * sh * math.cos(t * 71));
  _sky(g, t, w, h);
  _clouds(g, t, false, w);
  _roof(g, t, w, h);
  _speedLines(g, t, w);
  if (t > 3.6) {
    final c = _cam(t);
    final dy = (1 - filmSs((t - 3.7) / (4.5 - 3.7))) * 1500;
    _earth(g, filmSs((t - 4.7) / 1));
    g.save();
    g.translate(0, dy);
    g.translate(c[1], c[2]);
    g.scaleBy(c[0], c[0]);
    g.translate(-430, -1126);
    _moon(g);
    g.restore();
  }
  _copy(g, t);
  _trail(g, t);
  _landingDust(g, t);
  _teacher(g, t);
  _clouds(g, t, true, w);
  g.restore();
  _shootingStar(g, t);
  if (up > 0 && up < .22) {
    g.fillStyle = Color.fromRGBO(255, 236, 196, .75 * (1 - up / .22));
    g.fillRect(0, 0, w, h);
  }
  if (t > 5.3) _stars(g, t);
  if (t < 6) {
    final vignette = g.createRadialGradient(540, 900, 700, 540, 960, 1350);
    vignette.addColorStop(0, 'rgba(8,8,40,0)');
    vignette.addColorStop(1, 'rgba(8,8,40,.38)');
    g.fillStyle = vignette;
    g.fillRect(0, 0, w, h);
  }
}

const _skyPalette = [
  (0.0, Color(0xFF2E4A8F), Color(0xFFB8669A), Color(0xFFFFC08A)),
  (.28, Color(0xFF2A55A8), Color(0xFF5C8AD6), Color(0xFFF3B7B0)),
  (.5, Color(0xFF142C70), Color(0xFF2C55A8), Color(0xFF7FB2EA)),
  (.74, Color(0xFF090F33), Color(0xFF141E58), Color(0xFF2D3C8C)),
  (1.0, Color(0xFF060920), Color(0xFF0D1238), Color(0xFF1E2058)),
];

double _flightSpeed(double t) => (_alt(t + .02) - _alt(t - .02)) / .04;

void _sky(FilmGfx g, double t, double w, double h) {
  final altitude = _alt(t);
  final fraction = altitude / 9000;
  var band = 0;
  while (band < _skyPalette.length - 2 && _skyPalette[band + 1].$1 < fraction) {
    band++;
  }
  final lower = _skyPalette[band];
  final upper = _skyPalette[band + 1];
  final blend = filmClamp((fraction - lower.$1) / (upper.$1 - lower.$1));
  final sky = g.createLinearGradient(0, 0, 0, h);
  sky.stops.addAll([
    FilmStop(0, Color.lerp(lower.$2, upper.$2, blend)!),
    FilmStop(.52, Color.lerp(lower.$3, upper.$3, blend)!),
    FilmStop(1, Color.lerp(lower.$4, upper.$4, blend)!),
  ]);
  g.fillStyle = sky;
  g.fillRect(-60, -60, w + 120, h + 120);

  final night = filmSs((fraction - .45) / .3);
  if (night == 0) return;

  g.save();
  g.globalCompositeOperation = 'lighter';
  _moonGlow(g, 820, 420, 720, '92,62,170', .34 * night, verticalScale: .8);
  _moonGlow(g, 160, 1050, 700, '40,90,190', .30 * night, verticalScale: .9);
  g.restore();

  final speed = _flightSpeed(t);
  g.save();
  g.fillStyle = '#EAF0FF';
  for (var j = 0; j < 170; j++) {
    final y = (filmSceneryRnd(j) * 2100 +
                altitude * (.03 + .05 * filmSceneryRnd(j + 9))) %
            2000 -
        40;
    final x = filmSceneryRnd(j + 300) * w;
    final radius = .8 + 2.4 * math.pow(filmSceneryRnd(j + 600), 3);
    final streak = speed * .0035 * (1 + radius);
    g.globalAlpha = night *
        (.35 + .65 * filmSceneryRnd(j + 80)) *
        (.75 + .25 * math.sin(t * 2.2 + j));
    g.beginPath();
    g.roundRect(x - radius, y - radius - streak / 2, 2 * radius,
        2 * radius + streak, radius.toDouble());
    g.fill();
  }
  g.restore();
}

void _roof(FilmGfx g, double t, double w, double h) {
  final a = _alt(t);
  if (a > 2600) return;
  g.save();
  g.translate(0, a * .55);
  _moonGlow(g, 760, 1120, 620, '255,214,150', .85);
  g.fillStyle = '#FFEBC4';
  g.beginPath();
  g.ellipse(760, 1120, 118, 118, 0, 0, filmTau);
  g.fill();
  g.restore();
  g.save();
  _skyline(g, a);
  g.translate(0, a);
  final ground = g.createLinearGradient(0, 1240, 0, 2000);
  ground.addColorStop(0, '#4B3E7E');
  ground.addColorStop(1, '#2A2456');
  g.fillStyle = ground;
  g.fillRect(-60, 1262, w + 120, 800);
  g.fillStyle = '#6C589E';
  g.fillRect(-60, 1222, w + 120, 46);
  g.fillStyle = '#FFC79A';
  g.fillRect(-60, 1222, w + 120, 7);
  g.strokeStyle = 'rgba(255,214,170,.12)';
  g.lineWidth = 3;
  g.beginPath();
  for (var i = -6; i <= 6; i++) {
    g.moveTo(540 + i * 110.0, 1268);
    g.lineTo(540 + i * 330.0, 2000);
  }
  for (final y in [1330.0, 1430.0, 1590.0]) {
    g.moveTo(-60, y);
    g.lineTo(w + 60, y);
  }
  g.stroke();
  g.restore();
}

void _cloud(
    FilmGfx g, double x, double y, double k, String top, String bot, double a) {
  g.save();
  g.translate(x, y);
  g.scaleBy(k, k);
  g.globalAlpha = a;
  final q = g.createLinearGradient(0, -150, 0, 90);
  q.addColorStop(0, top);
  q.addColorStop(1, bot);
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

void _clouds(FilmGfx g, double t, bool near, double w) {
  final a = _alt(t);
  if (!near) {
    _cloud(g, 210 + 6 * t, 520 + a * .5, .62, '#FFD9C8', '#D58AA8', .75);
    _cloud(g, 880 + 4 * t, 700 + a * .45, .46, '#FFCDB8', '#C77FA6', .6);
  }
  if (a == 0) return;
  for (var i = 0; i < 34; i++) {
    final deck = i > 11;
    final ca = deck ? 3000 + 900 * filmRnd(i) : 500 + 5200 * filmRnd(i + 4);
    final x = filmRnd(i + 50) * 1300 - 110;
    final k = deck ? 1 + 1.1 * filmRnd(i + 70) : .35 + .6 * filmRnd(i + 70);
    final d = filmRnd(i + 90);
    if ((d > .62) != near) continue;
    final p = near ? 1.25 : .6 + .5 * d;
    final y = 700 + (a - ca) * p;
    if (y < -300 || y > 2300) continue;
    _cloud(g, x, y, k * (near ? 1.5 : 1), '#FFFFFF',
        near ? '#C9DAF6' : '#9DBBE8', near ? .9 : .82);
  }
}

const _moonInner = [
  Offset(86, 742),
  Offset(150, 930),
  Offset(300, 1080),
  Offset(470, 1126),
  Offset(640, 1118),
  Offset(800, 1044),
  Offset(926, 900),
  Offset(986, 730),
];
const _moonOuter = [
  Offset(1052, 742),
  Offset(1030, 960),
  Offset(920, 1170),
  Offset(730, 1300),
  Offset(520, 1330),
  Offset(320, 1276),
  Offset(150, 1130),
  Offset(60, 930),
  Offset(44, 770),
];

void _moonCurve(Path path, List<Offset> points, {bool move = true}) {
  if (move) path.moveTo(points.first.dx, points.first.dy);
  for (var i = 0; i + 1 < points.length; i++) {
    final a = points[math.max(0, i - 1)];
    final b = points[i];
    final c = points[i + 1];
    final d = points[math.min(i + 2, points.length - 1)];
    final first = b + (c - a) / 6;
    final second = c - (d - b) / 6;
    path.cubicTo(first.dx, first.dy, second.dx, second.dy, c.dx, c.dy);
  }
}

void _moon(FilmGfx g) {
  final halo = g.createRadialGradient(545, 1080, 20, 545, 1080, 760);
  halo.addColorStop(0, 'rgba(255,206,96,.26)');
  halo.addColorStop(1, 'rgba(255,206,96,0)');
  g.fillStyle = halo;
  g.fillRect(-215, 320, 1520, 1520);

  final body = Path();
  _moonCurve(body, _moonInner);
  body.lineTo(_moonOuter.first.dx, _moonOuter.first.dy);
  _moonCurve(body, _moonOuter, move: false);
  body.close();

  final stem = Path()
    ..moveTo(978, 760)
    ..cubicTo(984, 690, 1000, 640, 996, 590)
    ..quadraticBezierTo(996, 574, 1012, 572)
    ..lineTo(1050, 576)
    ..quadraticBezierTo(1064, 578, 1062, 594)
    ..cubicTo(1054, 650, 1056, 700, 1060, 762)
    ..close();
  final tip = Path()
    ..moveTo(42, 790)
    ..cubicTo(36, 756, 44, 722, 60, 706)
    ..quadraticBezierTo(74, 694, 86, 708)
    ..cubicTo(98, 726, 96, 752, 92, 776)
    ..close();
  final stemShade = g.createLinearGradient(0, 570, 0, 770);
  stemShade.addColorStop(0, '#7A5230');
  stemShade.addColorStop(.5, '#B98A2E');
  stemShade.addColorStop(1, '#F0BE3C');
  g.lineWidth = 7;
  g.strokeStyle = '#8A5412';
  g.lineJoin = 'round';
  for (final end in [stem, tip]) {
    g.fillStyle = stemShade;
    g.fill(end);
    g.stroke(end);
  }
  g.fillStyle = '#5E3E26';
  g.beginPath();
  g.ellipse(1029, 579, 32, 9, .06, 0, filmTau);
  g.fill();

  final peel = g.createLinearGradient(0, 740, 0, 1330);
  peel.addColorStop(0, '#F5C742');
  peel.addColorStop(.55, '#FFDD6E');
  peel.addColorStop(.72, '#FBCB4C');
  peel.addColorStop(1, '#D99A2A');
  g.fillStyle = peel;
  g.fill(body);
  g.stroke(body);
  g.save();
  g.clip(body);
  g.lineCap = 'round';
  final rim = Path();
  _moonCurve(rim, _moonInner);
  g.strokeStyle = '#FFF0B4';
  g.lineWidth = 26;
  g.stroke(rim);
  final ridge = Path();
  _moonCurve(ridge, const [
    Offset(70, 800),
    Offset(160, 1010),
    Offset(320, 1166),
    Offset(530, 1218),
    Offset(740, 1190),
    Offset(920, 1064),
    Offset(1012, 800),
  ]);
  g.strokeStyle = 'rgba(176,112,20,.38)';
  g.lineWidth = 6;
  g.stroke(ridge);
  for (final (x, y, rx, ry) in const [
    (300.0, 1150.0, 40.0, 13.0),
    (560.0, 1176.0, 56.0, 16.0),
    (690.0, 1168.0, 24.0, 8.0),
    (430.0, 1262.0, 46.0, 14.0),
    (820.0, 1120.0, 38.0, 12.0),
    (640.0, 1272.0, 34.0, 11.0),
    (204.0, 1050.0, 26.0, 9.0),
    (940.0, 960.0, 22.0, 9.0),
    (380.0, 1196.0, 18.0, 6.0),
  ]) {
    final tilt = (x - 545) * -.0009;
    g.fillStyle = 'rgba(186,122,26,.42)';
    g.beginPath();
    g.ellipse(x, y, rx, ry, tilt, 0, filmTau);
    g.fill();
    g.fillStyle = 'rgba(255,226,130,.75)';
    g.beginPath();
    g.ellipse(x, y + ry * .34, rx * .86, ry * .7, tilt, 0, filmTau);
    g.fill();
  }
  g.restore();
}

void _earth(FilmGfx g, double a) {
  if (a <= 0) return;
  const x = 196.0, y = 560.0, r = 92.0;
  g.save();
  g.globalAlpha = a;
  final glow = g.createRadialGradient(x, y, 0, x, y, 210);
  glow.addColorStop(0, 'rgba(90,160,255,.5)');
  glow.addColorStop(1, 'rgba(90,160,255,0)');
  g.fillStyle = glow;
  g.fillRect(x - 210, y - 210, 420, 420);
  g.fillStyle = '#3E8FE0';
  g.beginPath();
  g.ellipse(x, y, r, r, 0, 0, filmTau);
  g.fill();
  g.save();
  g.beginPath();
  g.ellipse(x, y, r, r, 0, 0, filmTau);
  g.clip();
  g.fillStyle = '#7CCB92';
  for (final land in [
    [-34.0, -40.0, 44.0, 26.0, .4],
    [26.0, -8.0, 30.0, 42.0, -.3],
    [-30.0, 44.0, 36.0, 20.0, .2],
    [64.0, 50.0, 26.0, 18.0, 0.0],
  ]) {
    g.beginPath();
    g.ellipse(x + land[0], y + land[1], land[2], land[3], land[4], 0, filmTau);
    g.fill();
  }
  g.fillStyle = 'rgba(255,255,255,.75)';
  for (final cloud in [
    [-20.0, -8.0, 48.0],
    [34.0, 40.0, 40.0],
    [20.0, -62.0, 36.0],
  ]) {
    g.beginPath();
    g.roundRect(x + cloud[0] - cloud[2] / 2, y + cloud[1], cloud[2], 9, 5);
    g.fill();
  }
  final shade = g.createRadialGradient(x - 30, y - 34, 20, x, y, r * 1.1);
  shade.addColorStop(0, 'rgba(255,255,255,.16)');
  shade.addColorStop(.6, 'rgba(6,10,50,.05)');
  shade.addColorStop(1, 'rgba(6,10,50,.72)');
  g.fillStyle = shade;
  g.fillRect(x - r, y - r, r * 2, r * 2);
  g.restore();
  g.restore();
}

void _moonGlow(
  FilmGfx g,
  double x,
  double y,
  double radius,
  String rgb,
  double alpha, {
  double verticalScale = 1,
}) {
  g.save();
  g.translate(x, y);
  g.scaleBy(1, verticalScale);
  g.globalAlpha *= alpha;
  final glow = g.createRadialGradient(0, 0, 0, 0, 0, radius);
  glow.addColorStop(0, 'rgba($rgb,1)');
  glow.addColorStop(.35, 'rgba($rgb,.42)');
  glow.addColorStop(1, 'rgba($rgb,0)');
  g.fillStyle = glow;
  g.fillRect(-radius, -radius, radius * 2, radius * 2);
  g.restore();
}

void _skyline(FilmGfx g, double altitude) {
  const layers = [
    ('#9A6BA6', 860.0, .7, 120.0),
    ('#6A4E93', 980.0, .82, 150.0),
    ('#43376F', 1090.0, .93, 170.0),
  ];
  for (final (index, (color, top, parallax, width)) in layers.indexed) {
    g.save();
    g.translate(0, altitude * parallax);
    for (var i = -1; i < 10; i++) {
      final x = i * width * .86 + 30 * filmRnd(i + index * 20);
      final w = width * (.62 + .4 * filmRnd(i + index * 31));
      final y = top + 190 * filmRnd(i + index * 47);
      g.fillStyle = color;
      g.beginPath();
      g.roundRect(x, y, w, 900, 8);
      g.fill();
      if (index == 0) continue;
      g.fillStyle = index == 2 ? '#FFD48A' : '#E9B5A8';
      for (var window = 0; window < 14; window++) {
        if (filmRnd(window + i * 17 + index * 5) <= .52) continue;
        g.fillRect(x + w * .2 + (window % 2) * w * .36,
            y + 32 + (window ~/ 2) * 48.0, w * .2, 20);
      }
    }
    g.restore();
  }
}

void _speedLines(FilmGfx g, double t, double w) {
  final speed = filmClamp(_flightSpeed(t) / 7000);
  if (speed < .06) return;
  g.save();
  g.globalCompositeOperation = 'lighter';
  g.globalAlpha = .34 * speed;
  for (var i = 0; i < 26; i++) {
    final x = filmSceneryRnd(i) * w;
    if ((x - w / 2).abs() < 170) continue;
    final length = (160 + 420 * filmSceneryRnd(i + 40)) * speed;
    final y = (filmSceneryRnd(i + 80) * 2400 +
                t * (5200 + 2600 * filmSceneryRnd(i + 20))) %
            2600 -
        400;
    final shine = g.createLinearGradient(0, y, 0, y + length);
    shine.addColorStop(0, 'rgba(255,255,255,0)');
    shine.addColorStop(.5, '#FFFFFF');
    shine.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = shine;
    g.fillRect(x, y, 2 + 3 * filmSceneryRnd(i + 60), length);
  }
  g.restore();
}

void _trail(FilmGfx g, double t) {
  if (t < .85 || t > 3.85) return;
  final p = _where(t);
  final x = p[0], y = p[1];
  g.save();
  g.globalCompositeOperation = 'lighter';
  if (t < 1.5) {
    final charge = filmSs((t - .85) / .6);
    _moonGlow(g, x, y - 6, 120 + 420 * charge, '255,190,80', .75 * charge,
        verticalScale: .3);
    _moonGlow(g, x, y - 10, 60 + 160 * charge, '255,244,210', .9 * charge,
        verticalScale: .3);
    for (var i = 0; i < 18; i++) {
      final progress = (t * 1.7 + filmRnd(i)) % 1;
      final angle = i / 18 * filmTau;
      g.globalAlpha = charge * math.sin(progress * math.pi);
      g.fillStyle = '#FFE7A8';
      g.beginPath();
      g.arc(
        x + math.cos(angle) * (330 - 250 * progress),
        y -
            10 -
            260 * progress * progress * filmRnd(i + 5) +
            math.sin(angle) * 60 * (1 - progress),
        4,
        0,
        filmTau,
      );
      g.fill();
    }
  } else {
    final fade = 1 - filmSs((t - 3.5) / .3);
    if (fade > 0) {
      final width = 1 + .06 * math.sin(t * 70);
      final length = 900 * fade;
      for (final (halfWidth, rgb, alpha) in const [
        (112.0, '255,140,50', .5),
        (66.0, '255,196,90', .75),
        (28.0, '255,250,226', 1.0),
      ]) {
        final plume = g.createLinearGradient(0, y - 30, 0, y + length);
        plume.addColorStop(0, 'rgba($rgb,${alpha * fade})');
        plume.addColorStop(.3, 'rgba($rgb,${alpha * .55 * fade})');
        plume.addColorStop(1, 'rgba($rgb,0)');
        g.fillStyle = plume;
        g.beginPath();
        g.moveTo(x - halfWidth * .55 * width, y - 22);
        g.quadraticCurveTo(x - halfWidth * 1.25 * width, y + length * .22,
            x - halfWidth * .16, y + length);
        g.lineTo(x + halfWidth * .16, y + length);
        g.quadraticCurveTo(x + halfWidth * 1.25 * width, y + length * .22,
            x + halfWidth * .55 * width, y - 22);
        g.closePath();
        g.fill();
      }
      _moonGlow(g, x, y, 300 * fade, '255,200,110', .6 * fade);
    }
  }
  g.restore();
}

void _landingDust(FilmGfx g, double t) {
  final progress = (t - 4.5) / .55;
  if (progress < 0 || progress >= 1) return;
  final camera = _cam(t);
  final spread = _out(progress);
  g.save();
  g.globalAlpha = math.pow(1 - progress, 1.5).toDouble() * .8;
  g.fillStyle = '#FFE9A6';
  for (final side in [-1, 1]) {
    for (var i = 0; i < 5; i++) {
      final size = (1 - .4 * progress) * (.6 + filmRnd(i + 3));
      g.beginPath();
      g.ellipse(
        camera[1] + side * (90 + 190 * spread * (.5 + filmRnd(i))),
        camera[2] - 10 - 46 * spread * filmRnd(i + 7),
        26 * size,
        16 * size,
        0,
        0,
        filmTau,
      );
      g.fill();
    }
  }
  g.restore();
}

void _shootingStar(FilmGfx g, double t) {
  final progress = (t - 4.95) / .55;
  if (progress <= 0 || progress >= 1) return;
  final x = filmLerp(980, 560, progress);
  final y = filmLerp(470, 640, progress);
  final tail = g.createLinearGradient(x, y, x + 190, y - 77);
  tail.addColorStop(0, '#FFFFFF');
  tail.addColorStop(1, 'rgba(255,255,255,0)');
  g.save();
  g.globalCompositeOperation = 'lighter';
  g.globalAlpha = math.sin(progress * math.pi);
  g.strokeStyle = tail;
  g.lineWidth = 4;
  g.lineCap = 'round';
  g.beginPath();
  g.moveTo(x, y);
  g.lineTo(x + 190, y - 77);
  g.stroke();
  g.restore();
}

class _MoonPose {
  const _MoonPose({
    this.crouch = 0,
    this.bend = 0,
    this.headTilt = 0,
    this.nod = 0,
    this.footL = const [0, 0, 0],
    this.footR = const [0, 0, 0],
    this.armL = const [.2, .12, 0],
    this.armR = const [.2, .12, 0],
    this.handL = 'mitt',
    this.handR = 'mitt',
  });

  final double crouch, bend, headTilt, nod;
  final List<double> footL, footR, armL, armR;
  final String handL, handR;
}

const _atRest = _MoonPose();
const _push = _MoonPose(
  armR: [1.72, 2.1, 0],
  handR: 'point',
  headTilt: -.05,
);
const _coiled = _MoonPose(
  crouch: 32,
  armL: [.62, -.25, 0],
  armR: [.62, -.25, 0],
  nod: 6,
);
const _flying = _MoonPose(
  crouch: -4,
  bend: .05,
  headTilt: .03,
  footL: [-6, 4, .16],
  footR: [-8, -12, .2],
  armL: [.34, .1, 0],
  armR: [2.62, .16, 0],
);
const _drifting = _MoonPose(
  headTilt: .05,
  footL: [-8, 12, .3],
  footR: [-4, 0, .3],
  armL: [1.15, .35, .1],
  armR: [1.3, .3, .1],
  handL: 'open',
  handR: 'open',
);
const _touchdown = _MoonPose(
  crouch: 30,
  armL: [.95, .3, 0],
  armR: [.95, .3, 0],
  handL: 'open',
  handR: 'open',
);
const _standing = _MoonPose(armL: [.62, -1.5, 0], armR: [.62, -1.5, 0]);
const _looking = _MoonPose(headTilt: .05, bend: .02);
const _thumb = _MoonPose(armL: [.75, 1.95, 0], handL: 'up', headTilt: .05);

// Source keyframes in end-moon/film.js. Each transition ends at its key time.
const _poseKeys = <(double, double, _MoonPose)>[
  (0, 0, _atRest),
  (.4, .01, _atRest),
  (.62, .26, _push),
  (.86, .2, _push),
  (1.2, .34, _coiled),
  (1.48, .1, _coiled),
  (1.62, .14, _flying),
  (3.5, .2, _flying),
  (3.95, .5, _drifting),
  (4.44, .2, _drifting),
  (4.56, .12, _touchdown),
  (5, .42, _standing),
  (6.35, .2, _standing),
  (6.6, .3, _looking),
  (7.1, .2, _looking),
  (7.34, .28, _thumb),
];

_MoonPose _teacherPose(double t) {
  var next = 1;
  while (next < _poseKeys.length - 1 && _poseKeys[next].$1 <= t) {
    next++;
  }
  final (_, _, from) = _poseKeys[next - 1];
  final (end, duration, to) = _poseKeys[next];
  final progress = filmClamp((t - (end - duration)) / duration);
  final u = progress - 1;
  final eased = 1 + u * u * (2.4 * u + 1.4);
  List<double> blend(List<double> a, List<double> b) =>
      [for (var i = 0; i < a.length; i++) filmLerp(a[i], b[i], eased)];
  final hands = progress < .45 ? from : to;
  return _MoonPose(
    crouch: filmLerp(from.crouch, to.crouch, eased),
    bend: filmLerp(from.bend, to.bend, eased),
    headTilt: filmLerp(from.headTilt, to.headTilt, eased),
    nod: filmLerp(from.nod, to.nod, eased),
    footL: blend(from.footL, to.footL),
    footR: blend(from.footR, to.footR),
    armL: blend(from.armL, to.armL),
    armR: blend(from.armR, to.armR),
    handL: hands.handL,
    handR: hands.handR,
  );
}

void _teacher(FilmGfx g, double t) {
  final p = _where(t);
  final flying = t > 1.5 && t < 4.5;
  final pose = _teacherPose(t);
  final (moodStart, mood) = switch (t) {
    < .4 => (0.0, 'idle'),
    < 3.62 => (.4, 'glare'),
    < 4.95 => (3.62, 'wonder'),
    < 6.47 => (4.95, 'idle'),
    < 7.15 => (6.47, 'idle'),
    _ => (7.15, 'idle'),
  };
  paintFilmTeacher(
    g,
    t,
    p[0],
    p[1],
    p[2],
    armL: pose.armL,
    armR: pose.armR,
    handL: pose.handL,
    handR: pose.handR,
    mood: mood,
    age: t - moodStart,
    footL: pose.footL,
    footR: pose.footR,
    crouch: pose.crouch + (flying ? 0 : 2 * math.sin(t * 2.4)),
    bend: pose.bend,
    headTilt: pose.headTilt,
    nod: pose.nod,
    hipX: t > 1 && t < 1.5 ? 2.4 * math.sin(t * 95) * filmSs((t - 1) / .4) : 0,
    look: switch (moodStart) {
      6.47 => const [.95, .25],
      3.62 => const [0, .3],
      _ => const [0, 0],
    },
    brows: switch (moodStart) {
      6.47 => 1.3,
      7.15 => .7,
      _ => .25,
    },
    blink: [.2, 5.3, 6.28, 8.2].any((b) => t > b && t < b + .11) ? 1 : 0,
  );
}

void _copy(FilmGfx g, double t) {
  if (t < 4.7) return;
  final c = _cam(t);
  const x = 742.0;
  final y = 1120.0;
  final sx = c[1] + (x - 430) * c[0];
  final sy = c[2] + (y - 1126) * c[0];
  final k = .5 * c[0];
  g.save();
  g.translate(sx, sy);
  g.rotate(-.1);
  paintPuppet(
    g,
    'copy',
    t,
    CastPose(
      armL: const [.3, .1, 0],
      armR: const [.3, .1, 0],
      jig: .012 * math.sin(t * 2),
      glint: t > 6.75 && t < 7.4 ? (t - 6.75) / .65 : 0,
      noShadow: true,
    ),
    0,
    0,
    k,
  );
  g.restore();
  final z = c[0];
  final wave = 5 * math.sin(t * 2.2) * z;
  List<double> place(double px, double py) => [
        c[1] + (px - 430) * z,
        c[2] + (py - 1126) * z,
      ];
  final poleA = place(866, 982);
  final poleB = place(880, 764);
  g.save();
  g.lineCap = 'round';
  g.lineWidth = 11 * z;
  g.strokeStyle = '#4A3B6E';
  g.beginPath();
  g.moveTo(poleA[0], poleA[1]);
  g.lineTo(poleB[0], poleB[1]);
  g.stroke();
  g.lineWidth = 6 * z;
  g.strokeStyle = '#E9ECFA';
  g.stroke();
  g.beginPath();
  g.moveTo(poleB[0], poleB[1]);
  g.bezierCurveTo(
    poleB[0] + 40 * z,
    poleB[1] - 14 * z + wave,
    poleB[0] + 70 * z,
    poleB[1] + 18 * z - wave,
    poleB[0] + 112 * z,
    poleB[1] + 4 * z,
  );
  g.lineTo(poleB[0] + 108 * z, poleB[1] + 72 * z);
  g.bezierCurveTo(
    poleB[0] + 70 * z,
    poleB[1] + 84 * z - wave,
    poleB[0] + 36 * z,
    poleB[1] + 54 * z + wave,
    poleB[0] - 5 * z,
    poleB[1] + 68 * z,
  );
  g.closePath();
  g.fillStyle = '#5FB56B';
  g.fill();
  g.lineJoin = 'round';
  g.lineWidth = 6 * z;
  g.strokeStyle = '#2C5C3A';
  g.stroke();
  g.fillStyle = '#FFF6DC';
  g.beginPath();
  for (var i = 0; i < 10; i++) {
    final ang = -math.pi / 2 + i * math.pi / 5;
    final rr = i.isOdd ? 19 * z * .5 : 19 * z;
    final px = poleB[0] + 52 * z + math.cos(ang) * rr;
    final py = poleB[1] + 35 * z + math.sin(ang) * rr;
    if (i == 0) {
      g.moveTo(px, py);
    } else {
      g.lineTo(px, py);
    }
  }
  g.closePath();
  g.fill();
  g.restore();
  g.save();
  g.translate(sx, sy);
  g.rotate(-.1);
  g.scaleBy(k, k);
  g.lineWidth = 9;
  g.strokeStyle = 'rgba(214,232,255,.85)';
  g.fillStyle = 'rgba(170,205,255,.16)';
  g.beginPath();
  g.ellipse(0, -372, 178, 168, 0, 0, filmTau);
  g.fill();
  g.stroke();
  g.lineWidth = 15;
  g.strokeStyle = 'rgba(255,255,255,.75)';
  g.beginPath();
  g.moveTo(
      150 * math.cos(math.pi * 1.08), -372 + 140 * math.sin(math.pi * 1.08));
  g.arc(0, -372, 145, math.pi * 1.08, math.pi * 1.34);
  g.stroke();
  g.beginPath();
  g.moveTo(150 * math.cos(math.pi * 1.4), -372 + 140 * math.sin(math.pi * 1.4));
  g.arc(0, -372, 145, math.pi * 1.4, math.pi * 1.44);
  g.stroke();
  g.fillStyle = '#DDE5F7';
  g.beginPath();
  g.roundRect(-104, -230, 208, 34, 17);
  g.fill();
  g.fillStyle = '#AFBCDD';
  g.beginPath();
  g.roundRect(-104, -210, 208, 14, 7);
  g.fill();
  g.restore();
}

void _stars(FilmGfx g, double t) {
  const spots = [
    [322.0, 196.0, 34.0],
    [540.0, 138.0, 44.0],
    [758.0, 196.0, 34.0],
  ];
  for (var i = 0; i < 2; i++) {
    final a = t - 5.5 - i * .2;
    final u = filmSs((a - .12) / .22);
    if (u <= 0) continue;
    final s = spots[i], n = spots[i + 1];
    g.lineWidth = 3;
    g.lineCap = 'round';
    g.strokeStyle = 'rgba(255,232,170,.5)';
    g.beginPath();
    g.moveTo(s[0], s[1]);
    g.lineTo(filmLerp(s[0], n[0], u), filmLerp(s[1], n[1], u));
    g.stroke();
  }
  for (var i = 0; i < 3; i++) {
    final a = t - 5.5 - i * .2;
    if (a < 0) continue;
    final [x, y, radius] = spots[i];
    final flash = math.exp(-a * 5);
    g.save();
    g.globalCompositeOperation = 'lighter';
    _moonGlow(
        g, x, y, radius * (3.2 + 4 * flash), '255,206,110', .5 + .5 * flash);
    g.fillStyle = Color.fromRGBO(255, 244, 214, flash);
    g.fillRect(x - 260 * flash, y - 2, 520 * flash, 4);
    g.fillRect(x - 2, y - 170 * flash, 4, 340 * flash);
    g.restore();

    final progress = filmClamp(a / .25) - 1;
    final size = radius * (1 + progress * progress * (2.4 * progress + 1.4));
    if (size <= 0) continue;
    g.save();
    g.fillStyle = '#FFD86B';
    g.strokeStyle = '#FFD86B';
    g.lineWidth = size * .3;
    g.lineJoin = 'round';
    g.beginPath();
    for (var point = 0; point < 10; point++) {
      final angle = -math.pi / 2 + point * math.pi / 5;
      final r = point.isOdd ? size * .5 : size;
      final dx = x + math.cos(angle) * r;
      final dy = y + math.sin(angle) * r;
      if (point == 0) {
        g.moveTo(dx, dy);
      } else {
        g.lineTo(dx, dy);
      }
    }
    g.closePath();
    g.stroke();
    g.fill();
    g.restore();
  }
}
