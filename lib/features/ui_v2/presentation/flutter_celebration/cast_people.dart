import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'film_gfx.dart';

class _Head {
  _Head({
    required this.hair,
    required this.dark,
    required this.light,
    required this.brow,
    required this.face,
    required this.cap,
    required this.eyes,
    required this.browAt,
    required this.mouth,
    this.skin = const Color(0xFFFDB880),
    this.skinD = const Color(0xFFF59C66),
    this.bw = 2.05,
    this.lash = false,
    this.shade = false,
    this.goatee = false,
    this.deadpan = false,
    this.flat = false,
    this.side = false,
    this.mw,
    this.lid = 0,
    this.rk = .76,
    this.rm = 3.72,
    this.freck = false,
    this.rosy = 0,
    this.cool = false,
  });

  final Color hair, dark, light, brow, skin, skinD;
  final List<List<num>> face, cap;
  final List<List<double>> eyes, browAt;
  final List<double> mouth;
  final double bw, lid, rk, rm, rosy;
  final double? mw;
  final bool lash, shade, goatee, deadpan, flat, side, freck, cool;
}

List<List<num>> _curls(List<List<num>> joints, double b) {
  final out = <List<num>>[];
  for (var i = 0; i < joints.length; i++) {
    final x = joints[i][0].toDouble(), y = joints[i][1].toDouble();
    final h = joints[i].length > 2 ? joints[i][2].toDouble() : b;
    final next = joints[(i + 1) % joints.length];
    final dx = next[0] - x, dy = next[1] - y;
    final l = math.sqrt(dx * dx + dy * dy);
    final nx = -dy / (l == 0 ? 1 : l) * h, ny = dx / (l == 0 ? 1 : l) * h;
    out.addAll([
      [x, y, 1],
      [x + dx * .2 + nx * .85, y + dy * .2 + ny * .85],
      [x + dx * .5 + nx * 1.15, y + dy * .5 + ny * 1.15],
      [x + dx * .8 + nx * .85, y + dy * .8 + ny * .85],
    ]);
  }
  return out;
}

final _heads = <String, _Head>{
  'bogie': _Head(
    hair: const Color(0xFF5E4136),
    dark: const Color(0xFF47302A),
    light: const Color(0xFF7D5848),
    brow: const Color(0xFF33241F),
    face: const [
      [-5, -88],
      [5, -90],
      [14, -87],
      [15.2, -80],
      [15.7, -72.5],
      [14.4, -67],
      [10.4, -63.9],
      [4.6, -63.1],
      [-1.4, -64.2],
      [-5.4, -67.6],
      [-7, -74]
    ],
    cap: const [
      [6.4, -100.7],
      [9.8, -100.4],
      [12.4, -99],
      [12.2, -97.5],
      [10.7, -95.7, 1],
      [15.2, -96.1],
      [19.1, -95.2],
      [20.8, -93.2],
      [19.8, -91.1],
      [17.1, -89.1, 1],
      [19.2, -86.9],
      [20, -84.2],
      [18.8, -82.1],
      [16.9, -82.3, 1],
      [16.7, -79.6],
      [15.4, -76.4, 1],
      [15, -80.6],
      [14.2, -84.2, 1],
      [11.4, -86.4],
      [8.1, -88, 1],
      [8.8, -86.2],
      [9.5, -84.2, 1],
      [5.6, -84.7],
      [1.4, -86.8],
      [-3.8, -87.4, 1],
      [-3.6, -84],
      [-5, -80.2],
      [-4.8, -76.6],
      [-5.9, -74.2, 1],
      [-7.8, -77.4],
      [-10.3, -78.4],
      [-12.6, -76.6, 1],
      [-13.7, -79.4],
      [-13.9, -82.3, 1],
      [-15.7, -83.6],
      [-15.7, -86.9],
      [-13.4, -90.4],
      [-9, -92.3, 1],
      [-9.1, -95.4],
      [-7.2, -97.9],
      [-4.6, -99.2],
      [-3.5, -98.1],
      [-3.9, -95.9, 1],
      [-1.2, -98.3],
      [2.4, -100]
    ],
    eyes: const [
      [1.0, -76.9, 5.1],
      [9.1, -76.9, 4.95]
    ],
    browAt: const [
      [.3, -84.2],
      [10.7, -83.8]
    ],
    mouth: const [4.8, -68.9],
  ),
  'minnie': _Head(
    hair: const Color(0xFF4E372D),
    dark: const Color(0xFF392720),
    light: const Color(0xFF6E5041),
    brow: const Color(0xFF33241F),
    skin: const Color(0xFFFDB880),
    face: const [
      [-5, -88],
      [6, -91],
      [14, -87],
      [15.6, -80],
      [15.6, -72.8],
      [13.8, -67.4],
      [10, -64.1],
      [5.2, -63.2],
      [-.4, -64.7],
      [-4.6, -68],
      [-6.4, -74]
    ],
    cap: const [
      [-15.4, -78],
      [-15.3, -85],
      [-12.7, -92.8],
      [-7, -98.3],
      [1.2, -100.8],
      [8.2, -99.5],
      [14, -95.8],
      [17.8, -90],
      [19.5, -83],
      [19.7, -74],
      [19.3, -66],
      [18.4, -60.5, 1],
      [16.2, -64.5],
      [15.4, -69],
      [15.9, -75],
      [15.6, -81],
      [13.7, -86.7],
      [10.8, -91.1, 1],
      [10.2, -88],
      [7.9, -85],
      [4.2, -83, 1],
      [5.2, -86.2],
      [5.5, -89.8, 1],
      [3, -86.1],
      [-.4, -83.1],
      [-4.1, -81.2],
      [-4.1, -78.4],
      [-4.9, -75.2, 1],
      [-6.6, -79.2],
      [-9.6, -80.6],
      [-13, -78.8]
    ],
    eyes: const [
      [2.1, -76.6, 4.95],
      [10, -76.6, 4.85]
    ],
    browAt: const [
      [1.8, -83.5],
      [11.8, -83.6]
    ],
    mouth: const [6.1, -69.3],
    bw: 1.45,
    lash: true,
  ),
  'max': _Head(
    hair: const Color(0xFF7A4E36),
    dark: const Color(0xFF5C3826),
    light: const Color(0xFFA0704E),
    brow: const Color(0xFF43291D),
    face: const [
      [-5, -88],
      [5, -90],
      [14, -87],
      [15.3, -80],
      [15.6, -73],
      [13.8, -67.2],
      [9.8, -63.7],
      [4.8, -62.6],
      [-.4, -63.7],
      [-4.8, -67.2],
      [-6.8, -74]
    ],
    cap: _curls(const [
      [15.6, -77.6, 1.5],
      [17.6, -85, 2.2],
      [16.2, -92.6, 2.6],
      [9.6, -97.2, 2.5],
      [1.6, -98.2, 2.5],
      [-6, -95.8, 2.5],
      [-11.8, -90.2, 2.2],
      [-13.6, -83, 1.6],
      [-11.6, -77.2, .9],
      [-6, -75.4, -.5],
      [-4.8, -82.6, 1.1],
      [.6, -87.2, 1.5],
      [7.4, -87.4, 1.4],
      [13.6, -86, .6]
    ], 2),
    eyes: const [
      [.7, -76.3, 4.75],
      [9.6, -76.3, 4.65]
    ],
    browAt: const [
      [.1, -83.4],
      [10.6, -83.2]
    ],
    mouth: const [5, -68.4],
    bw: 1.45,
    rk: .86,
    rm: 4.1,
    mw: 1.2,
    freck: true,
  ),
  'john': _Head(
    hair: const Color(0xFFD9A672),
    dark: const Color(0xFFC68F5A),
    light: const Color(0xFFEDC799),
    brow: const Color(0xFF75492A),
    skin: const Color(0xFFFFCCA3),
    skinD: const Color(0xFFF3A67C),
    face: const [
      [-5, -88],
      [5, -90],
      [14, -87],
      [15, -80],
      [15.2, -71.4],
      [13.6, -65.4],
      [9.4, -61.4],
      [5, -60.6],
      [.4, -61.6],
      [-4.6, -66],
      [-6.8, -74]
    ],
    cap: const [
      [2, -99.6],
      [6.6, -102],
      [11.8, -101],
      [15.2, -98.2],
      [14.8, -96.8, 1],
      [18.8, -95.6],
      [20.6, -91.8],
      [19, -88.8, 1],
      [20.4, -85.8],
      [19.4, -82.2],
      [16.2, -78.6, 1],
      [15, -81.6],
      [14.2, -84.6],
      [12.8, -87, 1],
      [11.8, -85.2],
      [8.6, -84.2],
      [5.4, -84.8, 1],
      [6.5, -86.4],
      [6.8, -88.4, 1],
      [3.8, -85.6],
      [.4, -84],
      [-3.4, -83.4, 1],
      [-3.4, -80.2],
      [-4.6, -76.8],
      [-6, -74.4, 1],
      [-7.2, -76.6],
      [-9.2, -77.2],
      [-11.6, -76.2],
      [-13.3, -73.4, 1],
      [-14.6, -76.4],
      [-15, -78.6, 1],
      [-16.4, -80],
      [-17.4, -82.4, 1],
      [-16.6, -84.6],
      [-17.6, -88.6],
      [-14.8, -92, 1],
      [-14.6, -95.6],
      [-11, -98.2],
      [-7.2, -97.6, 1],
      [-5.2, -100.4],
      [-1.6, -101.2]
    ],
    eyes: const [
      [1.2, -76.6, 4.45],
      [9.2, -76.6, 4.3]
    ],
    browAt: const [
      [.6, -82.9],
      [10.4, -82.9]
    ],
    mouth: const [5, -67.4],
    bw: 2,
    lid: .2,
    rk: .74,
    flat: true,
    side: true,
  ),
  'nina': _Head(
    hair: const Color(0xFF3E2C35),
    dark: const Color(0xFF2C1E27),
    light: const Color(0xFF6A4C5C),
    brow: const Color(0xFF2B1D23),
    skin: const Color(0xFFF0A871),
    skinD: const Color(0xFFD98A55),
    face: const [
      [-5, -88],
      [7, -94],
      [14, -88],
      [15.5, -80],
      [15.5, -72.8],
      [13.6, -67],
      [10, -63.8],
      [5.2, -62.8],
      [-.2, -64],
      [-4.6, -67.6],
      [-6.4, -74]
    ],
    cap: const [
      [-13.8, -77, 1],
      [-15.8, -83.4],
      [-14.6, -91],
      [-9.4, -97.6],
      [-.6, -100.6],
      [8.4, -99.4],
      [14.8, -95],
      [18.6, -88],
      [19, -79.6],
      [18, -72],
      [19.4, -65],
      [17.8, -60.6, 1],
      [15.2, -66.4],
      [14.8, -73.4],
      [14.9, -80.4],
      [12.6, -86.6],
      [8, -91.8, 1],
      [5.6, -87.4],
      [1, -84],
      [-3.8, -81.6],
      [-4.8, -77],
      [-6.6, -70.6],
      [-5.6, -64.6, 1],
      [-8.8, -69.6],
      [-9, -76],
      [-11, -78.4]
    ],
    eyes: const [
      [1.9, -76, 4.7],
      [10.2, -76, 4.55]
    ],
    browAt: const [
      [1.5, -82],
      [11, -82.4]
    ],
    mouth: const [6.2, -68.4],
    bw: 1.25,
    lash: true,
    deadpan: true,
    cool: true,
    lid: .42,
    rk: .85,
  ),
  'may': _Head(
    hair: const Color(0xFF8A5A40),
    dark: const Color(0xFF6C432E),
    light: const Color(0xFFB37F5E),
    brow: const Color(0xFF553220),
    skin: const Color(0xFFFFCFAA),
    skinD: const Color(0xFFF4A985),
    face: const [
      [-5, -88],
      [6, -91],
      [14, -87],
      [15.6, -80],
      [15.8, -72.8],
      [14, -67],
      [10.2, -63.8],
      [5.2, -62.9],
      [-.4, -64],
      [-4.9, -67.4],
      [-6.6, -74]
    ],
    cap: const [
      [-14, -76.4, 1],
      [-16.6, -83],
      [-15, -91],
      [-9, -97.4],
      [-.6, -99.8],
      [8, -98.6],
      [14.4, -94.4],
      [18.2, -87.4],
      [18.6, -79],
      [17.6, -72],
      [18.8, -66.4, 1],
      [15.8, -69.6],
      [15.2, -75.4],
      [14.8, -81.6, 1],
      [12.4, -84.2],
      [11, -88.2, 1],
      [9.2, -84.2],
      [5.2, -82.4],
      [5, -87, 1],
      [2, -83.2],
      [-3, -81.6],
      [-4.8, -77.6],
      [-6.2, -71],
      [-5, -65.8, 1],
      [-8.6, -70],
      [-9, -76.4],
      [-11.6, -78.6]
    ],
    eyes: const [
      [1.6, -75.4, 4.75],
      [10.2, -75.4, 4.65]
    ],
    browAt: const [
      [1.3, -82.6],
      [11, -82.7]
    ],
    mouth: const [5.9, -68.3],
    bw: 1.15,
    lash: true,
    rk: .84,
    rm: 4.1,
    mw: 1,
    rosy: .22,
  ),
  'torto': _Head(
    hair: const Color(0xFFF4EEE6),
    dark: const Color(0xFFD8CEC8),
    light: const Color(0xFFFFFFFF),
    brow: const Color(0xFFFBF7F0),
    face: const [
      [-5, -88],
      [5, -90],
      [14, -87],
      [15.3, -80],
      [15.9, -72.4],
      [14.2, -66.4],
      [10, -63],
      [4.8, -62.2],
      [-1, -63.4],
      [-5.4, -67.2],
      [-7, -74]
    ],
    cap: const [
      [5.6, -102.4],
      [11.4, -102.6],
      [16, -99.6],
      [15.4, -97, 1],
      [20, -95],
      [21.2, -90.4],
      [18.4, -87.2, 1],
      [19.8, -84],
      [18.6, -79.8],
      [16.2, -76.6, 1],
      [15.2, -81.4],
      [13.6, -86, 1],
      [10, -89],
      [4.4, -89.8],
      [-.6, -88.6],
      [-4, -85, 1],
      [-4.6, -80],
      [-6, -75, 1],
      [-8, -78.2],
      [-10.6, -79],
      [-13, -77, 1],
      [-15.6, -80.2],
      [-16.2, -84, 1],
      [-18.2, -88],
      [-16.8, -92.4],
      [-14, -93.4, 1],
      [-13.6, -97.6],
      [-9.4, -100.4],
      [-5.6, -99, 1],
      [-3, -102.8],
      [1.2, -103.4]
    ],
    eyes: const [
      [1.0, -76.9, 5.1],
      [9.1, -76.9, 4.95]
    ],
    browAt: const [
      [.3, -84.4],
      [10.4, -84.2]
    ],
    mouth: const [5, -68.2],
    bw: 1.9,
    shade: true,
    goatee: true,
    mw: 1.25,
  ),
};

void _el(FilmGfx g, double x, double y, double a, double b, Color c) {
  g.fillStyle = c;
  g.beginPath();
  g.ellipse(x, y, math.max(.01, a), math.max(.01, b), 0, 0, filmTau);
  g.fill();
}

void _strokePts(FilmGfx g, List<List<double>> pts, double w, Color c) {
  g.beginPath();
  g.moveTo(pts[0][0], pts[0][1]);
  if (pts.length == 3) {
    g.quadraticCurveTo(pts[1][0], pts[1][1], pts[2][0], pts[2][1]);
  } else if (pts.length == 4) {
    g.bezierCurveTo(
        pts[1][0], pts[1][1], pts[2][0], pts[2][1], pts[3][0], pts[3][1]);
  } else {
    g.lineTo(pts[1][0], pts[1][1]);
  }
  g.lineWidth = w;
  g.lineCap = 'round';
  g.strokeStyle = c;
  g.stroke();
}

void paintCastHead(FilmGfx g, double t, Map<String, Object?> o, String name) {
  final d = _heads[name]!;
  final look = (o['look'] as List?)?.cast<num>() ?? const [0, 0];
  final smile = o['smile'] as String? ?? 'smile';
  final mouth = (o['mouth'] as num?)?.toDouble() ?? 0;
  final face = peoplePath(d.face);
  final cap = peoplePath(d.cap);
  ink(g, () {
    g.fillStyle = d.skin;
    g.fill(face);
    _el(g, -9.4, -73, 4.4, 4.6, d.skin);
  });
  g.save();
  g.clip(face);
  g.fillStyle = d.skinD;
  g.fill(peoplePath(d.cap
      .map((p) => [p[0] + .2, p[1] + 1.5, if (p.length > 2) p[2]])
      .toList()));
  g.restore();
  final blush = math.max((o['blush'] as num?)?.toDouble() ?? 0, d.rosy);
  for (var k = 0; k < d.eyes.length; k++) {
    final e = d.eyes[k];
    g.save();
    g.globalAlpha *= .30 + .62 * blush;
    _el(g, e[0] + (k == 1 ? 1.9 : -1.9), e[1] + e[2] + 2, 2.9, 1.7,
        const Color(0xFFFF8E74));
    g.restore();
  }
  ink(g, () {
    g.fillStyle = d.hair;
    g.fill(cap);
  });
  final blink = o['noBlink'] != true &&
      ((t + ((o['blinkOff'] as num?)?.toDouble() ?? 0)) % 3.7) < .12;
  final eyes = blink ? 'shut' : (o['eyes'] as String? ?? 'open');
  if (!d.shade) {
    for (var k = 0; k < d.eyes.length; k++) {
      final x = d.eyes[k][0], y = d.eyes[k][1], r0 = d.eyes[k][2];
      final big = eyes == 'wide' ? 1.07 : 1.0;
      final ry = r0 * big;
      final rx = math.min(d.rm, r0 * d.rk) * big * (k == 1 ? .97 : 1);
      final out = k == 1 ? 1.0 : -1.0;
      final girl = name == 'minnie';
      const lidInk = Color(0xFF3B2822);
      if (eyes == 'happy' || eyes == 'shut') {
        _strokePts(
          g,
          eyes == 'happy'
              ? [
                  [x - 3, y + 1.6],
                  [x - 1.6, y - 3.4],
                  [x + 1.6, y - 3.4],
                  [x + 3, y + 1.6]
                ]
              : [
                  [x - 3.1, y + .4],
                  [x - 1.6, y + 2.9],
                  [x + 1.6, y + 2.9],
                  [x + 3.1, y + .4]
                ],
          eyes == 'happy' ? 1.35 : 1.3,
          lidInk,
        );
        if (girl) {
          final s = eyes == 'happy' ? 1.5 : .6;
          _strokePts(
              g,
              [
                [x + out * 3, y + s],
                [x + out * 4.3, y + s - 1]
              ],
              .8,
              lidInk);
        }
        continue;
      }
      final white = Path()
        ..addOval(Rect.fromCenter(
            center: Offset(x, y), width: rx * 2, height: ry * 2));
      g.fillStyle = const Color(0xFFFFFDFA);
      g.fill(white);
      g.save();
      g.clip(white);
      // soft shadow under the upper lid, then pupil, warm lower iris, two lights
      _el(g, x, y - ry * 1.02, rx * 1.2, ry * .42,
          const Color.fromRGBO(190, 150, 170, .34));
      final px = rx * .52, py = ry * .62;
      final X = x + filmClamp(look[0] * .85 + .1, -1, 1) * (rx - px - .25);
      final Y = y + .2 + filmClamp(look[1].toDouble(), -1, 1) * (ry - py - .35);
      _el(g, X, Y, px, py, const Color(0xFF2A2024));
      _el(g, X, Y + py * .52, px * .62, py * .3, const Color(0xFF5B4148));
      _el(g, X + px * .34, Y - py * .46, .82, .95, const Color(0xFFFFFFFF));
      _el(g, X - px * .34, Y + py * .3, .36, .4, const Color(0xFFFFFFFF));
      final lidded = d.lid > 0 && eyes == 'open';
      if (lidded) {
        g.fillStyle = d.skin;
        g.fillRect(x - rx - 1, y - ry - 1, rx * 2 + 2, ry * d.lid + 1);
      }
      g.restore();
      // a hairline round the white, and a dark lash line only along the top
      g.lineWidth = .34;
      g.strokeStyle = const Color(0xFFB5734C);
      if (lidded) {
        g.save();
        g.beginPath();
        g.rect(x - 9, y - ry * (1 - d.lid), 18, 20);
        g.clip();
        g.stroke(white);
        g.restore();
      } else {
        g.stroke(white);
      }
      g.beginPath();
      if (lidded) {
        final ly = y - ry * (1 - d.lid);
        final q = rx * math.sqrt(1 - math.pow(1 - d.lid, 2));
        g.moveTo(x - q - .5, ly + .5);
        g.quadraticCurveTo(x, ly - .9, x + q + .5, ly + .5);
      } else {
        final a0 = math.pi * (k == 1 ? 1.24 : 1.08);
        final a1 = math.pi * (k == 1 ? 1.92 : 1.76);
        g.path.arcTo(
            Rect.fromCenter(
                center: Offset(x, y), width: rx * 2, height: ry * 2),
            a0,
            a1 - a0,
            true);
      }
      g.lineWidth = 1.0;
      g.lineCap = 'round';
      g.strokeStyle = lidInk;
      g.stroke();
      if (girl) {
        final a = [x + out * rx * .93, y - ry * .42];
        _strokePts(
            g,
            [
              a,
              [a[0] + out * 1.35, a[1] - 1.05]
            ],
            .85,
            lidInk);
        _strokePts(
            g,
            [
              [a[0] - out * .5, a[1] - 1.3],
              [a[0] + out * .6, a[1] - 2.6]
            ],
            .8,
            lidInk);
      }
    }
  } else {
    for (final e in d.eyes) {
      final lens = Path()
        ..addOval(
            Rect.fromCenter(center: Offset(e[0], e[1]), width: 9, height: 9.2));
      g.fillStyle = const Color(0xFF3A3038);
      g.fill(lens);
      g.lineWidth = 1.15;
      g.strokeStyle = const Color(0xFF2A2226);
      g.stroke(lens);
    }
  }
  if (d.goatee) {
    final q = mouth * 1.6 + (smile == 'grin' ? 1 : 0);
    ink(g, () {
      g.fillStyle = d.hair;
      g.fill(peoplePath([
        [2.2, -64.6 + q * .5],
        [5, -65.2 + q * .6],
        [8, -64.8 + q * .5],
        [8.3, -61.6 + q * .4],
        [5.6, -58.6 + q * .5, 1],
        [2.4, -61.2 + q * .4],
      ]));
    });
  }
  final br = (o['brows'] as num?)?.toDouble() ?? 0;
  for (var k = 0; k < d.browAt.length; k++) {
    final x = d.browAt[k][0], y = d.browAt[k][1];
    g.save();
    g.translate(x, y - br * .95);
    final w = d.lash ? 2.7 : 3.0;
    _strokePts(
        g,
        [
          [-w, .9],
          [-w * .3, -1.15 - .2 * br],
          [w, k == 1 ? .9 : .2]
        ],
        d.bw,
        d.brow);
    g.restore();
  }
  final mx = d.mouth[0], my = d.mouth[1];
  if (mouth > .05 || smile == 'grin' || smile == 'o') {
    final w = smile == 'o'
        ? 1.5 + mouth * .4
        : 2.5 + mouth * .75 + (smile == 'grin' ? .7 : 0);
    final h =
        smile == 'o' ? 2 + mouth : (smile == 'grin' ? 2.7 : 1.1) + mouth * 2.5;
    final open = Path();
    if (smile == 'o') {
      open.addOval(Rect.fromCenter(
          center: Offset(mx, my + 1), width: w * 2, height: h * 2));
    } else {
      open.moveTo(mx - w, my - .2);
      open.quadraticBezierTo(mx, my + .55, mx + w, my - .5);
      open.cubicTo(mx + w * .95, my + h * .9, mx + w * .45, my + h * 1.22, mx,
          my + h * 1.2);
      open.cubicTo(mx - w * .5, my + h * 1.18, mx - w * .95, my + h * .8,
          mx - w, my - .2);
      open.close();
    }
    g.fillStyle = const Color(0xFF7C2C30);
    g.fill(open);
    g.save();
    g.clip(open);
    if (smile != 'o' && h > 2) {
      g.fillStyle = const Color(0xFFFFFDFA);
      g.beginPath();
      g.moveTo(mx - w, my - 1);
      g.lineTo(mx + w, my - 1);
      g.quadraticCurveTo(mx + w * .7, my + 1.15, mx, my + 1.2);
      g.quadraticCurveTo(mx - w * .7, my + 1.15, mx - w, my - 1);
      g.closePath();
      g.fill();
    }
    _el(g, mx + .3, my + h * 1.25, w * .72, h * .5, const Color(0xFFF4736B));
    g.restore();
    g.lineWidth = .42;
    g.strokeStyle = const Color(0xFF8A3B33);
    g.stroke(open);
  } else if (d.deadpan) {
    _strokePts(
        g,
        [
          [mx - 2.3, my + .75],
          [mx + .9, my + .75],
          [mx + 2.6, my + .1]
        ],
        1,
        const Color(0xFFA23A58));
  } else if (d.side) {
    _strokePts(
        g,
        [
          [mx - 2.5, my + .7],
          [mx + 1.5, my + 1.2],
          [mx + 3, my - .9]
        ],
        1.05,
        const Color(0xFF8A3B33));
  } else {
    final q = d.mw ?? 1;
    _strokePts(
        g,
        [
          [mx - 2.5 * q, my - .1],
          [mx, my + 1.9],
          [mx + 2.6 * q, my - .4]
        ],
        1.05,
        const Color(0xFF8A3B33));
  }
}

void paintPony(FilmGfx g, double swing) {
  g.save();
  g.translate(-8, -97);
  g.rotate(swing);
  g.translate(8, 97);
  ink(g, () {
    g.fillStyle = const Color(0xFF3E2C35);
    g.fill(peoplePath(const [
      [-3, -97, 1],
      [-6, -104],
      [-13.6, -107.4],
      [-21.6, -104.6],
      [-26.4, -97],
      [-26.6, -87],
      [-24.6, -77],
      [-27.6, -66],
      [-26, -56],
      [-28, -48, 1],
      [-21, -51],
      [-16.4, -58.6],
      [-15.4, -68],
      [-16.6, -78],
      [-14.4, -88],
      [-10, -94],
    ]));
  });
  g.restore();
}

void paintBun(FilmGfx g, double swing) {
  g.save();
  g.translate(-3, -98);
  g.rotate(swing * .5);
  g.translate(3, 98);
  ink(g, () {
    g.fillStyle = const Color(0xFF8A5A40);
    g.fill(peoplePath(_curls(const [
      [4.4, -98],
      [6.2, -105],
      [1.4, -111],
      [-6, -112],
      [-12, -107.4],
      [-12.4, -100],
      [-7.6, -95.4, .4],
      [-1, -95, .4]
    ], 1.8)));
  });
  g.restore();
}

void paintHairBack(FilmGfx g) {
  ink(g, () {
    g.fillStyle = const Color(0xFF4E372D);
    g.fill(peoplePath(const [
      [-15.2, -84],
      [-16.6, -68],
      [-19.6, -50],
      [-22.6, -35],
      [-20.5, -27.4],
      [-12, -26.2],
      [-2, -28, 1],
      [4, -26.6],
      [13, -26.4],
      [20.6, -28],
      [22.6, -36],
      [21.3, -54],
      [19.6, -74],
      [17, -90],
      [4, -97],
      [-10, -94],
    ]));
  });
}

void paintMayFlower(FilmGfx g) {
  ink(g, () {
    for (var i = 0; i < 5; i++) {
      final a = i / 5 * filmTau - 1.57;
      _el(g, -8.6 + math.cos(a) * 3.7 * .56, -87.4 + math.sin(a) * 3.7 * .56,
          3.7 * .48, 3.7 * .48, const Color(0xFFFFFDF8));
    }
  }, 2.6);
  _el(g, -8.6, -87.4, 3.7 * .32, 3.7 * .32, const Color(0xFFFFC93B));
}
