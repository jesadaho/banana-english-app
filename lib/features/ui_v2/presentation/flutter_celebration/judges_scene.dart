import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cast_rig.dart';
import 'film_gfx.dart';

/// Perfect film: three judges score the lesson. Drumroll, then 10 · 10 · 10
/// (Capy last, with a shades glint), then the lights come up.
/// Ported from the UI Studio demo `studio/judges/film.js`.
const judgesDuration = 6.7;
const _cheer = 4.2;
const _w = 1080.0;
const _deskTop = 1270.0;

class _Judge {
  const _Judge(this.x, this.gy, this.k, this.raise, this.arm);
  final double x, gy, k, raise, arm;
}

const _judges = {
  'minnie': _Judge(200, 1500, .82, 2.55, 2.75),
  'bogie': _Judge(845, 1500, .82, 3.0, 3.1),
};
const _capyX = 540.0, _capyGy = 1310.0, _capyK = .98, _capyRaise = 3.45;

double _ease(double t) => 1 - math.pow(1 - filmClamp(t), 3).toDouble();
double _back(double t) {
  t = filmClamp(t);
  const c = 1.9;
  return 1 + (c + 1) * math.pow(t - 1, 3) + c * math.pow(t - 1, 2);
}

String _rgba(int r, int g, int b, double a) => 'rgba($r,$g,$b,$a)';

void paintJudgesScene(FilmGfx g, double t, double w, double h) {
  _stage(g, h);
  _spotlights(g, t, h);
  _judge(g, t, 'minnie');
  _judge(g, t, 'bogie');
  _capy(g, t);
  _desk(g, t);
  _confetti(g, t, h);
}

void _stage(FilmGfx g, double h) {
  final wall = g.createLinearGradient(0, 0, 0, h)
    ..addColorStop(0, '#2A1446')
    ..addColorStop(.55, '#3B1A55')
    ..addColorStop(1, '#1B0E2E');
  g.fillStyle = wall;
  g.fillRect(0, 0, _w, h);
  for (final side in [-1, 1]) {
    g.save();
    if (side > 0) {
      g.translate(_w, 0);
      g.scaleBy(-1, 1);
    }
    final cg = g.createLinearGradient(0, 0, 230, 0);
    for (var i = 0; i <= 6; i++) {
      cg.addColorStop(i / 6, i.isOdd ? '#B3123A' : '#7E0A27');
    }
    g.fillStyle = cg;
    g.beginPath();
    g.moveTo(0, 0);
    g.lineTo(250, 0);
    g.quadraticCurveTo(150, 700, 210, 1300);
    g.lineTo(0, 1300);
    g.closePath();
    g.fill();
    g.restore();
  }
  final vg = g.createLinearGradient(0, 0, 0, 170)
    ..addColorStop(0, '#C8173F')
    ..addColorStop(1, '#8C0C2C');
  g.fillStyle = vg;
  g.beginPath();
  g.moveTo(0, 0);
  g.lineTo(_w, 0);
  g.lineTo(_w, 120);
  for (var i = 8; i >= 0; i--) {
    g.quadraticCurveTo(i * _w / 8 + _w / 16, 190, i * _w / 8, 120);
  }
  g.closePath();
  g.fill();
  g.fillStyle = const Color(0xFFF2B926);
  g.fillRect(0, 116, _w, 8);
  final fl = g.createLinearGradient(0, 1300, 0, h)
    ..addColorStop(0, '#5A2E1A')
    ..addColorStop(1, '#2A140B');
  g.fillStyle = fl;
  g.fillRect(0, 1300, _w, h - 1300);
}

void _spotlights(FilmGfx g, double t, double h) {
  final sweep = t < 2.4 ? math.sin(t * 3.4) : 0.0;
  final on = t >= _cheer;
  final beams = on
      ? const [
          [180.0, .9],
          [540.0, 1.0],
          [900.0, .9],
        ]
      : [
          [540 + sweep * 330, t < .4 ? t / .4 * .7 : .7],
        ];
  g.save();
  g.globalCompositeOperation = 'lighter';
  for (final b in beams) {
    final x = b[0], a = b[1];
    final top = x < 540 ? 120.0 : (x > 540 ? 960.0 : 540.0);
    final gr = g.createLinearGradient(0, 120, 0, 1500)
      ..addColorStop(0, _rgba(255, 236, 170, .34 * a))
      ..addColorStop(1, _rgba(255, 236, 170, .04 * a));
    g.fillStyle = gr;
    g.beginPath();
    g.moveTo(top - 30, 120);
    g.lineTo(top + 30, 120);
    g.lineTo(x + 230, 1500);
    g.lineTo(x - 230, 1500);
    g.closePath();
    g.fill();
    final pool = g.createRadialGradient(x, 1500, 10, x, 1500, 260)
      ..addColorStop(0, _rgba(255, 240, 190, .35 * a))
      ..addColorStop(1, _rgba(255, 240, 190, 0));
    g.fillStyle = pool;
    g.fillRect(x - 280, 1380, 560, 240);
  }
  if (on) {
    final k = 1 - filmClamp((t - _cheer) / .5);
    g.fillStyle = _rgba(255, 245, 200, .55 * k);
    g.fillRect(0, 0, _w, h);
  }
  g.restore();
}

void _scoreCard(FilmGfx g, double x, double y, double k, double tilt) {
  g.save();
  g.translate(x, y);
  g.rotate(tilt);
  g.scaleBy(k, k);
  g.fillStyle = const Color(0xFF8A5A2B);
  g.fillRect(-7, 0, 14, 120);
  g.fillStyle = const Color(0xFF2E211B);
  g.beginPath();
  g.roundRect(-98, -150, 196, 150, 20);
  g.fill();
  g.fillStyle = const Color(0xFFFFFFFF);
  g.beginPath();
  g.roundRect(-92, -144, 184, 138, 16);
  g.fill();
  g.fillStyle = const Color(0xFFE53950);
  g.fillText('10', 0, -72, size: 112);
  g.restore();
}

void _judge(FilmGfx g, double t, String name) {
  final j = _judges[name]!;
  final up = _ease((t - j.raise) / .35);
  final bob = math.sin(t * 2.2 + j.x) * 4;
  final drum = t > 1.2 && t < j.raise ? math.sin(t * 40) * 2 : 0.0;
  final cheer = t > _cheer ? math.sin((t - _cheer) * 9) * .12 : 0.0;
  final pose = CastPose(
    armR: [filmLerp(.24, j.arm, up) + cheer, filmLerp(-.12, .35, up), 0],
    armL: t > _cheer ? [2.2 + cheer, .5, 0] : [.3, -.2, 0],
    headTilt: t > _cheer ? math.sin(t * 7) * .06 : 0,
    nod: drum,
    noShadow: true,
  );
  final gy =
      j.gy + bob - (t > _cheer ? (math.sin((t - _cheer) * 9)).abs() * 18 : 0);
  paintPuppet(g, name, t, pose, j.x, gy, j.k);
  if (up > 0) {
    final hand = castHandAt(name, pose, j.x, gy, j.k, 'R', 70);
    _scoreCard(
        g,
        hand[0],
        hand[1] - 6,
        filmLerp(.4, 1, _back((t - j.raise) / .4)),
        name == 'minnie' ? -.08 : .08);
  }
}

void _capy(FilmGfx g, double t) {
  final cheer = t >= _cheer ? t - _cheer : -1.0;
  final sign = filmClamp(_back((t - _capyRaise) / .4), 0, 1.15);
  final smug = t > _capyRaise + .1 && t < _cheer;
  final pose = CastPose(
    noShadow: true,
    jig: .05 * math.sin(t * 2.4) +
        (cheer >= 0 ? .16 * (math.sin(cheer * 9)).abs() : 0) +
        (t > 1 && t < 2.5 ? .03 * math.sin(t * 40) : 0),
    sign: sign,
    signText: '10',
    mouth: cheer >= 0
        ? .75 + .2 * math.sin(cheer * 9)
        : smug
            ? .35
            : 0,
    glint: smug ? filmClamp((t - _capyRaise - .15) / .45) : 0,
    headTilt: smug
        ? .08 * math.sin((t - _capyRaise) * 5)
        : cheer >= 0
            ? .1 * math.sin(cheer * 6)
            : .03 * math.sin(t * 1.7),
    nod: t > .5 && t < 2.5 ? math.sin(t * 22) * 3 : 0,
  );
  final hop = cheer >= 0
      ? (math.sin(cheer * 9)).abs() * 30 * math.max(.35, 1 - cheer / 2.5)
      : 0.0;
  paintPuppet(
      g, 'copy', t, pose, _capyX, _capyGy - hop + math.sin(t * 2.4) * 3, _capyK,
      daisyCopy: true);
}

void _desk(FilmGfx g, double t) {
  final dg = g.createLinearGradient(0, _deskTop, 0, _deskTop + 380)
    ..addColorStop(0, '#9B5B2C')
    ..addColorStop(1, '#5E3216');
  g.fillStyle = const Color(0xFFC07A3A);
  g.fillRect(60, _deskTop - 26, _w - 120, 34);
  g.fillStyle = dg;
  g.fillRect(80, _deskTop + 8, _w - 160, 380);
  g.fillStyle = const Color(0xFFF2B926);
  g.fillRect(80, _deskTop + 40, _w - 160, 10);
  g.fillRect(80, _deskTop + 330, _w - 160, 10);
  for (final (x, n) in const [
    (200.0, 'MINNIE'),
    (540.0, 'CAPY'),
    (880.0, 'BOGIE')
  ]) {
    g.fillStyle = const Color(0xFF2E211B);
    g.beginPath();
    g.roundRect(x - 110, _deskTop + 120, 220, 74, 14);
    g.fill();
    g.fillStyle = const Color(0xFFFFD43B);
    g.fillText(n, x, _deskTop + 158, size: 44);
  }
  if (t > .5 && t < 2.5) {
    final a = filmClamp((t - .5) / .3) * (1 - filmClamp((t - 2.2) / .3));
    g.save();
    g.globalAlpha = a;
    g.fillStyle = const Color(0xFFFFE9A8);
    g.fillText('ผลตัดสินจากกรรมการ…', _w / 2, 430 + math.sin(t * 30) * 2,
        family: 'Mitr', size: 58, weight: FontWeight.w600);
    g.restore();
  }
}

const _confettiColors = [
  Color(0xFFFFD43B),
  Color(0xFFFF6B8B),
  Color(0xFF5FD3F3),
  Color(0xFF8BE27A),
  Color(0xFFFFFFFF),
];

void _confetti(FilmGfx g, double t, double h) {
  if (t < _cheer) return;
  final k = t - _cheer;
  for (var i = 0; i < 90; i++) {
    final sx = (i * 137) % _w;
    final v = 380 + (i * 53) % 300;
    final x = sx + math.sin(k * 3 + i) * 40;
    final y = -40 + k * v + ((i * 71) % 400) - 400;
    if (y < -40 || y > h) continue;
    g.save();
    g.translate(x, y);
    g.rotate(k * 5 + i);
    g.fillStyle = _confettiColors[i % _confettiColors.length];
    g.fillRect(-9, -5, 18, 10);
    g.restore();
  }
}
