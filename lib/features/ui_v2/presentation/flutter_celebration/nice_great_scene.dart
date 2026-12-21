import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cast_rig.dart';
import 'celebrate_teacher.dart';
import 'film_gfx.dart';

const celebrateCast = [
  'minnie',
  'bogie',
  'nina',
  'john',
  'may',
  'max',
  'torto'
];

class NiceGreatScene {
  NiceGreatScene({required this.great, required this.turn});

  final bool great;
  final int turn;

  List<String> get friends => great
      ? [celebrateCast[turn % 7], celebrateCast[(turn + 3) % 7]]
      : [celebrateCast[turn % 7]];

  double get readyAt => great ? 2.4 : 2.0;

  void paint(FilmGfx g, double time, double width, double height) {
    final hit = great ? .45 : .7;
    const stop = .09;
    final story = time < hit
        ? time
        : time < hit + stop
            ? hit
            : time - stop;
    final gy = height * .63;
    final u = time - hit;
    final shake = u > 0 && u < .3 ? (1 - u / .3) * 22 : 0.0;
    final fit = math.min(.9, height / 2100);
    final rays = great
        ? _outB((story - 1) / .4, 1.4) * .6 + _outB(u / .35, 1.4) * .4
        : _outB(u / .35, 1.6);
    _stage(g, story, time, width, height, gy, u, hit, rays);
    g.save();
    g.translate(
      (filmRnd(time * 60) - .5) * shake,
      (filmRnd(time * 60, 9) - .5) * shake,
    );
    final zoom = fit * (1 + .05 * math.max(0, 1 - (u - .05).abs() / .3));
    g.translate(width / 2, gy);
    g.scaleBy(zoom, zoom);
    g.translate(-width / 2, -gy);
    final spots = great
        ? [
            ['L', .2, 1.0],
            ['R', .8, 1.0],
            ['B', .5, 1.22],
          ]
        : [
            ['F', .69, 1.22],
            ['B', .33, 1.42],
          ];
    for (final spot in spots) {
      final who = spot[0] as String;
      final pose = great ? _greatPose(story, who) : _normalPose(story, who);
      final name = who == 'B'
          ? 'B'
          : who == 'R'
              ? friends[1]
              : friends[0];
      _actor(g, story, name, pose, width * (spot[1] as double),
          spot[2] as double, gy, height);
    }
    if (!great) {
      _burst(g, width * .6, height * .26, u);
      _stars(g, width * .6, height * .26, u - .02);
    } else {
      _dust(g, width / 2, gy, u);
      _burst(g, width / 2, gy - 120, u - .01);
      _cannons(g, time, width, height);
      _stars(g, width / 2, gy - 900, time - 1.05, 9);
    }
    g.restore();
    _word(g, time, great ? 'Great!' : 'Nice!', great ? 1.48 : hit, fit, shake,
        gy, width);
    if (u > 0 && u < .16) {
      g.fillStyle = Color.fromRGBO(255, 255, 255, .55 * (1 - u / .16));
      g.fillRect(0, 0, width, height);
    }
  }

  void _stage(FilmGfx g, double t, double time, double w, double h, double gy,
      double u, double hit, double rays) {
    final cx = w / 2, cy = gy - 560, r = math.sqrt(w * w + h * h);
    final bg = g.createRadialGradient(cx, cy, 30, cx, cy, r * .75);
    if (great) {
      bg.addColorStop(0, '#E3F4FF');
      bg.addColorStop(.35, '#66C1F7');
      bg.addColorStop(1, '#1594EC');
    } else {
      bg.addColorStop(0, '#FFF8D6');
      bg.addColorStop(.35, '#FFE066');
      bg.addColorStop(1, '#FFC233');
    }
    g.fillStyle = bg;
    g.fillRect(-60, -60, w + 120, h + 120);
    if (rays > 0) {
      g.save();
      g.translate(cx, cy);
      g.rotate(time * .14);
      g.scaleBy(rays, rays);
      for (var i = 0; i < 18; i++) {
        g.rotate(filmTau / 18);
        g.fillStyle = i.isOdd
            ? (great ? 'rgba(255,255,255,.16)' : 'rgba(255,255,255,.34)')
            : (great ? 'rgba(255,217,78,.22)' : 'rgba(255,255,255,.12)');
        g.beginPath();
        g.moveTo(0, 0);
        g.lineTo(-115, -r);
        g.lineTo(115, -r);
        g.closePath();
        g.fill();
      }
      g.restore();
    }
    final halo = g.createRadialGradient(cx, cy, 20, cx, cy, 520);
    halo.addColorStop(0, 'rgba(255,255,255,.7)');
    halo.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = halo;
    g.fillRect(cx - 520, cy - 520, 1040, 1040);
  }

  void _actor(FilmGfx g, double t, String name, _Pose p, double x0, double k,
      double gy, double h) {
    final x = x0 + p.x;
    if (p.x.abs() > 1500 || p.y > 1500) return;
    final air = filmClamp(-p.y / 400);
    final sh = 1 - air;
    g.fillStyle = Color.fromRGBO(80, 40, 10, (great ? .22 : .16) * sh);
    g.beginPath();
    g.ellipse(x, gy + 6, 190 * k * (.55 + .45 * sh), 26 * k * (.55 + .45 * sh),
        0, 0, filmTau);
    g.fill();
    g.save();
    g.translate(x, gy);
    g.scaleBy(p.sx, p.sy);
    g.translate(-x, -gy);
    if (name == 'B') {
      paintCelebrateTeacher(
        g,
        t,
        CelebrateTeacherPose(
          crouch: p.crouch,
          bend: p.bend,
          armL: p.armL,
          armR: p.armR,
          handL: 'open',
          handR: 'open',
          eyes: p.eyes,
          mouth: p.mouth,
          noShadow: true,
          look: const [0, -.05],
        ),
        x,
        gy + p.y,
        k,
      );
    } else {
      paintPuppet(
        g,
        name,
        t,
        CastPose(
          crouch: p.crouch,
          bend: p.bend,
          armL: p.armL,
          armR: p.armR,
          eyes: p.eyes,
          mouth: p.mouth,
          smile: p.mouth > .4
              ? 'grin'
              : p.eyes == 'wide'
                  ? 'o'
                  : 'smile',
          brows: p.eyes == 'wide' ? 1.6 : 1.1,
          blush: .35,
          noShadow: true,
          look: const [0, -.05],
        ),
        x,
        gy + p.y,
        k,
      );
    }
    g.restore();
  }

  void _burst(FilmGfx g, double x, double y, double u) {
    if (u < 0 || u > .5) return;
    final k = _outC(u / .14), f = 1 - filmClamp((u - .1) / .25);
    g.save();
    g.translate(x, y);
    g.rotate(.2);
    g.globalAlpha = f;
    g.beginPath();
    for (var i = 0; i < 24; i++) {
      final r = (i.isOdd ? 90 : 230 + 60 * filmRnd(i)) * k;
      final a = i / 24 * filmTau;
      g.lineTo(math.cos(a) * r, math.sin(a) * r);
    }
    g.closePath();
    g.fillStyle = '#FFFFFF';
    g.fill();
    g.restore();
    final ring = 60 + 900 * _outC(u / .5);
    g.save();
    g.globalAlpha = 1 - u / .5;
    g.lineWidth = 34 * (1 - u / .5);
    g.strokeStyle = '#FFFFFF';
    g.beginPath();
    g.ellipse(x, y, ring, ring, 0, 0, filmTau);
    g.stroke();
    g.restore();
  }

  void _stars(FilmGfx g, double x, double y, double u, [int n = 11]) {
    if (u < 0) return;
    const cols = ['#FFFFFF', '#FFD94E', '#1594EC', '#F98B61', '#FFFFFF'];
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + (i / (n - 1) - .5) * 2.8 + .2 * filmRnd(i);
      final v = 900 + 600 * filmRnd(i, 2);
      final px = x + math.cos(a) * v * u;
      final py = y + math.sin(a) * v * u + 1600 * u * u;
      final sc = (26 + 26 * filmRnd(i, 3)) *
          (1 - filmClamp((u - .7) / .4)) *
          _outB(u / .15, 2);
      if (sc <= 0) continue;
      g.save();
      g.translate(px, py);
      g.rotate(u * 6 * (filmRnd(i, 5) - .5));
      g.beginPath();
      for (var p = 0; p < 10; p++) {
        final r = p.isOdd ? sc * .45 : sc;
        final ang = p / 10 * filmTau - math.pi / 2;
        if (p == 0) {
          g.moveTo(math.cos(ang) * r, math.sin(ang) * r);
        } else {
          g.lineTo(math.cos(ang) * r, math.sin(ang) * r);
        }
      }
      g.closePath();
      g.fillStyle = cols[i % 5];
      g.fill();
      g.restore();
    }
  }

  void _cannons(FilmGfx g, double t, double w, double h) {
    if (!great) return;
    const conf = [
      '#FFD94E',
      '#FFFFFF',
      '#F98B61',
      '#A9DACE',
      '#F59B8C',
      '#FFE9B0'
    ];
    for (var i = 0; i < 110; i++) {
      final left = i.isEven;
      final a = (left ? -1.2 : -1.94) + (filmRnd(i) - .5) * .5;
      final v = 2700 + 1200 * filmRnd(i, 2);
      final at = 1.0 + .12 * filmRnd(i, 7);
      final u = t - at;
      if (u < 0 || u > 3.2) continue;
      final drag = 1 - math.exp(-1.6 * u);
      final x = (left ? -20 : w + 20) + math.cos(a) * v * drag / 1.6;
      final y =
          h * .7 + math.sin(a) * v * drag / 1.6 + 520 * u * u * .9 + 120 * u;
      if (y > h + 80) continue;
      g.save();
      g.translate(x, y);
      g.rotate(filmTau * filmRnd(i, 6) + u * 4);
      g.fillStyle = conf[i % 6];
      g.beginPath();
      g.roundRect(-12, -20, 24, 40, 5);
      g.fill();
      g.restore();
    }
  }

  void _dust(FilmGfx g, double x, double y, double u) {
    if (u < 0 || u > .6) return;
    final k = _outC(u / .6);
    g.save();
    g.globalAlpha = .7 * (1 - k);
    g.fillStyle = '#FFFFFF';
    for (final s in [-1, 1]) {
      for (var i = 0; i < 4; i++) {
        g.beginPath();
        final dustR = (46 - i * 8) * (1 + k * .6);
        g.ellipse(x + s * (120 + 260 * k + i * 50), y - 20 - i * 14 - 40 * k,
            dustR, dustR, 0, 0, filmTau);
        g.fill();
      }
    }
    g.restore();
  }

  void _word(FilmGfx g, double t, String text, double at, double fit,
      double shake, double gy, double w) {
    final u = t - at;
    if (u < 0) return;
    final k = _outB(u / .26, 2.2);
    final sc = filmLerp(2.4, 1, k) * (1 + .015 * math.sin(u * 3));
    g.save();
    g.globalAlpha = filmClamp(u / .08);
    g.translate(w / 2 + (filmRnd((t * 60).floorToDouble(), 4) - .5) * shake,
        gy - 1300 * fit - 40);
    g.rotate(-.06 + .02 * math.sin(u * 2.2));
    g.scaleBy(sc, sc);
    g.lineWidth = 22;
    g.strokeStyle = '#2E211B';
    g.strokeText(text, 0, 0);
    g.fillStyle = '#2E211B';
    g.fillText(text, 0, 14, size: 200);
    g.fillStyle = '#FFFFFF';
    g.fillText(text, 0, 0, size: 200);
    g.restore();
  }
}

class _Pose {
  _Pose();
  double x = 0, y = 0, sx = 1, sy = 1, bend = 0, crouch = 0, mouth = .25;
  List<double> armL = [.24, -.12, 0], armR = [.24, -.12, 0];
  String eyes = 'open';
}

const _down = <double>[.24, -.12, 0];
const _fold = <double>[.55, -2.3, 0];
const _v = <double>[2.6, .2, 0];
const _wind = <double>[2.95, .1, 0];
const _five = <double>[2.72, 0.0, 0];
const _tada = <double>[2.15, .1, 0];
const _present = <double>[1.35, .35, 0];
const _back = <double>[.1, -.4, 0];

List<double> _mix(List<double> a, List<double> b, double k) =>
    [for (var i = 0; i < a.length; i++) filmLerp(a[i], b[i], k)];

double _outC(double x) => 1 - math.pow(1 - filmClamp(x), 3).toDouble();
double _outB(double x, [double s = 1.7]) {
  x = filmClamp(x) - 1;
  return 1 + (s + 1) * x * x * x + s * x * x;
}

double _sm(double x) {
  x = filmClamp(x);
  return x * x * (3 - 2 * x);
}

_Pose _normalPose(double t, String who) {
  final b = who == 'B';
  final p = _Pose();
  if (b) {
    final e = t / .32;
    p.x = filmLerp(-760, 0, _outB(e, 1.2));
    p.bend = .1 * (1 - _sm(e));
  } else {
    final e = (t - .1) / .32;
    p.y = filmLerp(1100, 0, _outB(e, 1.5));
    p.sy = 1 + .1 * math.sin(math.pi * filmClamp(e));
    p.sx = 1 - .06 * math.sin(math.pi * filmClamp(e));
    if (t < .1) p.y = 2000;
  }
  final lean = b ? 1.0 : -1.0;
  if (t > .36 && t < .62) {
    final k = _sm((t - .36) / .22);
    final arm =
        k < .5 ? _mix(_down, _fold, k * 2) : _mix(_fold, _wind, k * 2 - 1);
    if (b) {
      p.armR = arm;
    } else {
      p.armL = arm;
    }
    p.bend = -.07 * lean * k;
    p.crouch = 22 * k;
    p.eyes = 'wide';
    p.mouth = .15;
  } else if (t >= .62 && t < .7) {
    final k = _outC((t - .62) / .08);
    if (b) {
      p.armR = _mix(_wind, _five, k);
    } else {
      p.armL = _mix(_wind, _five, k);
    }
    p.bend = filmLerp(-.07, .09, k) * lean;
    p.crouch = 22 * (1 - k);
  } else if (t >= .7) {
    final u = t - .7, k = _sm(u / .25);
    final hop = u < .55 ? math.sin(math.pi * filmClamp((u - .12) / .43)) : 0.0;
    if (b) {
      p.armR = _mix(_five, _v, k);
      p.armL = _mix(_down, _v, _sm((u - .08) / .25));
    } else {
      p.armL = _mix(_five, _v, k);
      p.armR = _mix(_down, _v, _sm((u - .08) / .25));
    }
    p.bend = .09 * lean * (1 - k);
    p.y = -150 * hop;
    p.eyes = 'happy';
    p.mouth = .6;
    if (u > .7) {
      final v = u - .7, w = math.sin(v * 2.2);
      p.armL = <double>[2.6 + .05 * w, .2, 0];
      p.armR = <double>[2.6 - .05 * w, .2, 0];
      p.y = -8 * w.abs();
      p.mouth = .45;
      p.eyes = (v % 3) < 1.6 ? 'happy' : 'open';
    }
  }
  return p;
}

_Pose _greatPose(double t, String who) {
  final p = _Pose();
  final side = who == 'L'
      ? -1.0
      : who == 'R'
          ? 1.0
          : 0.0;
  if (who == 'B') {
    if (t < .45) {
      final e = t / .45;
      p.y = filmLerp(-1900, 0, filmClamp(e) * filmClamp(e));
      p.armL = _v;
      p.armR = _v;
      p.eyes = 'wide';
      p.mouth = .5;
    } else if (t < .7) {
      final d = math.sin(math.pi * (t - .45) / .25);
      p.sy = 1 - .16 * d;
      p.sx = 1 + .1 * d;
      p.crouch = 30 * d;
      p.armL = _mix(_v, _down, d);
      p.armR = _mix(_v, _down, d);
    }
  } else {
    final e = (t - .5) / .3;
    p.x = side * filmLerp(900, 0, _outB(e, 1.1));
    p.bend = -side * .12 * (1 - _sm(e));
    if (t < .5) p.x = side * 2000;
  }
  final lag = who == 'B'
      ? 0.0
      : who == 'L'
          ? .05
          : .09;
  final u = t - lag;
  if (u > .82 && u < 1) {
    final k = _sm((u - .82) / .18);
    p.crouch = 34 * k;
    p.armL = _mix(_down, _back, k);
    p.armR = _mix(_down, _back, k);
  } else if (u >= 1 && u < 1.48) {
    final k = (u - 1) / .48, arc = math.sin(math.pi * k);
    p.y = -240 * arc;
    p.armL = _v;
    p.armR = _v;
    p.eyes = 'happy';
    p.mouth = .65;
  } else if (u >= 1.48) {
    final land =
        u < 1.68 ? math.sin(math.pi * filmClamp((u - 1.48) / .2)) : 0.0;
    p.crouch = 26 * land;
    final k = _outB((u - 1.48) / .25, 2.4);
    final jazz = u < 2.1
        ? .08 * math.sin(u * 40) * (1 - filmClamp((u - 1.8) / .3))
        : 0.0;
    final out = <double>[_tada[0] + jazz, _tada[1], 0.0];
    final inn = <double>[_present[0] - jazz, _present[1], 0.0];
    if (who == 'L') {
      p.armL = _mix(_v, out, k);
      p.armR = _mix(_v, inn, k);
    } else if (who == 'R') {
      p.armR = _mix(_v, out, k);
      p.armL = _mix(_v, inn, k);
    } else {
      p.armL = _mix(_v, <double>[2.55 + jazz, .25, 0], k);
      p.armR = _mix(_v, <double>[2.55 - jazz, .25, 0], k);
    }
    p.mouth = .6;
    final v = u - 2.1;
    if (v > 0) {
      p.sy *= 1 + .008 * math.sin(v * 2.4);
      p.eyes = (v % 3.2) < 1.8 ? 'happy' : 'open';
      p.mouth = .5;
    } else {
      p.eyes = 'happy';
    }
  }
  return p;
}
