import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cast_rig.dart';
import 'film_gfx.dart';

typedef BodyAt = List<double> Function(double x, double y);

Path cloth(FilmGfx g, BodyAt body, List<List<num>> pts, Color color) {
  final path = peoplePath([
    for (final p in pts)
      [...body(p[0].toDouble(), p[1].toDouble()), if (p.length > 2) p[2]],
  ]);
  ink(g, () {
    g.fillStyle = color;
    g.fill(path);
  });
  return path;
}

void shade(FilmGfx g, BodyAt body, List<List<num>> clip, List<List<num>> pts,
    Color color) {
  g.save();
  g.clip(peoplePath([
    for (final p in clip) body(p[0].toDouble(), p[1].toDouble()),
  ]));
  g.fillStyle = color;
  g.fill(peoplePath([
    for (final p in pts) body(p[0].toDouble(), p[1].toDouble()),
  ]));
  g.restore();
}

void seam(FilmGfx g, List<List<double>> pts, double w, Color color) {
  g.beginPath();
  g.moveTo(pts[0][0], pts[0][1]);
  if (pts.length == 2) {
    g.lineTo(pts[1][0], pts[1][1]);
  } else {
    g.quadraticCurveTo(pts[1][0], pts[1][1], pts[2][0], pts[2][1]);
  }
  g.lineWidth = w;
  g.lineCap = 'round';
  g.strokeStyle = color;
  g.stroke();
}

void sneaker(
  FilmGfx g,
  List<double> ankle,
  double turn,
  double side,
  Color upper,
  Color sole, {
  double ankH = 50,
}) {
  g.save();
  g.translate(ankle[0], ankle[1]);
  g.scaleBy(side, 1);
  g.translate(0, ankH);
  g.rotate(turn * side);
  g.translate(0, -ankH);
  ink(g, () {
    g.fillStyle = upper;
    g.fill(peoplePath(const [
      [-38, 8],
      [-34, -8],
      [4, -12],
      [30, -6],
      [54, 10],
      [67, 30],
      [66, 46],
      [58, 50],
      [-32, 50],
      [-39, 46],
    ]));
  });
  g.fillStyle = sole;
  g.fill(peoplePath(const [
    [-38, 36],
    [67, 36],
    [66, 47],
    [58, 51],
    [-32, 51],
    [-39, 47],
  ]));
  g.restore();
}

void bareLeg(FilmGfx g, CastLeg leg, Color color,
    {double top = 86, double bot = 82}) {
  final shape = legShape(leg, top, bot);
  ink(g, () {
    g.fillStyle = color;
    g.fill(shape);
  });
}

/// Hips and both legs as one garment: ink runs around it, never across it.
/// [to] is how far down the legs it reaches.
void trousers(FilmGfx g, CastJoints j, BodyAt body, List<List<num>> hips,
    Color color,
    {double top = 86, double bot = 82, double to = 1}) {
  final shapes = [
    for (final leg in j.legs.values) legShape(leg, top, bot, k1: to),
    peoplePath([
      for (final p in hips) body(p[0].toDouble(), p[1].toDouble()),
    ]),
  ];
  ink(g, () {
    g.fillStyle = color;
    shapes.forEach(g.fill);
  });
}

void openHand(FilmGfx g, CastArm arm, Color skin, [double r = 22]) {
  g.save();
  g.translate(arm.wr[0], arm.wr[1]);
  g.rotate(-arm.a);
  g.scaleBy(arm.s, 1);
  ink(g, () {
    g.fillStyle = skin;
    g.strokeStyle = skin;
    g.lineCap = 'round';
    for (final finger in [
      [-.6, 1.12, -.34],
      [-.21, 1.42, -.11],
      [.21, 1.4, .12],
      [.62, 1.06, .38],
    ]) {
      g.lineWidth = r * .44;
      g.beginPath();
      g.moveTo(r * finger[0], r * .9);
      g.lineTo(
        r * (finger[0] + math.sin(finger[2]) * finger[1]),
        r * (.9 + math.cos(finger[2]) * finger[1]),
      );
      g.stroke();
    }
    g.beginPath();
    g.ellipse(0, r * .55, r * .98, r * 1.12, 0, 0, filmTau);
    g.fill();
    g.lineWidth = r * .52;
    g.beginPath();
    g.moveTo(-r * .5, r * .2);
    g.lineTo(-r * .98, r * .72);
    g.stroke();
  });
  g.restore();
}

List<double> _alongLeg(CastLeg leg, double k) {
  final a = leg.hip, b = leg.knee, c = leg.ank;
  final pts = <List<double>>[a];
  final cornerA = [filmLerp(b[0], a[0], .42), filmLerp(b[1], a[1], .42)];
  final cornerC = [filmLerp(b[0], c[0], .42), filmLerp(b[1], c[1], .42)];
  for (var i = 1; i < 6; i++) {
    pts.add(
        [filmLerp(a[0], cornerA[0], i / 6), filmLerp(a[1], cornerA[1], i / 6)]);
  }
  for (var i = 0; i <= 10; i++) {
    final u = i / 10, v = 1 - u;
    pts.add([
      v * v * cornerA[0] + 2 * u * v * b[0] + u * u * cornerC[0],
      v * v * cornerA[1] + 2 * u * v * b[1] + u * u * cornerC[1],
    ]);
  }
  for (var i = 1; i <= 6; i++) {
    pts.add(
        [filmLerp(cornerC[0], c[0], i / 6), filmLerp(cornerC[1], c[1], i / 6)]);
  }
  var length = 0.0;
  final dist = <double>[0];
  for (var i = 1; i < pts.length; i++) {
    final dx = pts[i][0] - pts[i - 1][0], dy = pts[i][1] - pts[i - 1][1];
    length += math.sqrt(dx * dx + dy * dy);
    dist.add(length);
  }
  final target = filmClamp(k) * length;
  var i = 1;
  while (i < dist.length - 1 && dist[i] < target) {
    i++;
  }
  final span = dist[i] - dist[i - 1];
  final u = span == 0 ? 0.0 : (target - dist[i - 1]) / span;
  return [
    filmLerp(pts[i - 1][0], pts[i][0], u),
    filmLerp(pts[i - 1][1], pts[i][1], u),
  ];
}

void drawFriendOutfit(
  FilmGfx g,
  String name,
  double t,
  CastPose pose,
  CastJoints j,
  BodyAt body,
  Color skin,
) {
  switch (name) {
    case 'nina':
      _nina(g, t, pose, j, body, skin);
    case 'minnie':
      _minnie(g, j, body, skin);
    case 'may':
      _may(g, j, body, skin);
    case 'john':
      _john(g, j, body, skin);
    case 'max':
      _max(g, pose, j, body, skin);
    case 'torto':
      _torto(g, pose, j, body, skin);
    default:
      _bogie(g, j, body, skin);
  }
}

void _nina(
    FilmGfx g, double t, CastPose pose, CastJoints j, BodyAt body, Color skin) {
  const pant = Color(0xFFF08AB8);
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    sneaker(g, j.legs[key]!.ank, j.legs[key]!.r, side, const Color(0xFF40363F),
        const Color(0xFFFFF6F2));
  }
  trousers(
      g,
      j,
      body,
      const [
        [1074, 640],
        [1124, 636],
        [1176, 640],
        [1198, 690],
        [1208, 742],
        [1166, 768],
        [1122, 772],
        [1080, 768],
        [1038, 742],
        [1048, 690]
      ],
      pant,
      top: 84,
      bot: 88);
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    final leg = j.legs[key]!;
    final x = filmLerp(leg.hip[0], leg.knee[0], .4);
    final y = filmLerp(leg.hip[1], leg.knee[1], .4);
    g.save();
    g.translate(x + side * 27, y);
    ink(g, () {
      g.fillStyle = pant;
      g.beginPath();
      g.roundRect(-23, -22, 46, 60, 8);
      g.fill();
    });
    ink(g, () {
      g.fillStyle = const Color(0xFFF7A8CB);
      g.beginPath();
      g.roundRect(-24, -29, 48, 22, 7);
      g.fill();
    });
    g.restore();
  }
  const tee = [
    [1096, 484],
    [1080, 496],
    [1082, 530],
    [1074, 560],
    [1076, 610],
    [1074, 655, 1],
    [1124, 661],
    [1176, 655, 1],
    [1174, 610],
    [1174, 560],
    [1168, 530],
    [1170, 496],
    [1154, 484]
  ];
  cloth(g, body, tee, const Color(0xFF3B323C));
  shade(
      g,
      body,
      tee,
      const [
        [1180, 490],
        [1156, 520],
        [1160, 600],
        [1160, 670],
        [1200, 670],
        [1200, 490]
      ],
      const Color(0xFF292229));
  final label = body(1124, 566);
  g.save();
  g.translate(label[0] - 2, label[1]);
  g.fillStyle = const Color(0xFFFFF6F2);
  g.fillText('ENGLISH', 0, 0, family: 'LilitaOne', size: 16);
  g.fillStyle = const Color(0xFFF7A0C6);
  g.fillText('IS FUN!', 0, 18, family: 'LilitaOne', size: 16);
  g.restore();
  cloth(
      g,
      body,
      const [
        [1072, 644, 1],
        [1124, 650],
        [1178, 644, 1],
        [1180, 662, 1],
        [1124, 668],
        [1070, 662, 1]
      ],
      const Color(0xFF2C2429));
  final buckle = body(1124, 658);
  g.fillStyle = const Color(0xFFD9D3DC);
  g.beginPath();
  g.roundRect(buckle[0] - 13, buckle[1] - 10, 26, 20, 5);
  g.fill();
}

void _minnie(FilmGfx g, CastJoints j, BodyAt body, Color skin) {
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    sneaker(g, j.legs[key]!.ank, j.legs[key]!.r, side, const Color(0xFF6B5560),
        const Color(0xFF4B3A45),
        ankH: 42);
    bareLeg(g, j.legs[key]!, skin, top: 72, bot: 62);
    final sockFrom = _alongLeg(j.legs[key]!, .72);
    ink(
        g,
        () => drawTube(
            g, sockFrom, j.legs[key]!.ank, 66, 58, const Color(0xFFFFF8F3),
            capStart: false, capEnd: false));
    final cuff = _alongLeg(j.legs[key]!, .755);
    drawTube(g, sockFrom, cuff, 61, 61, const Color(0xFFEADFE6),
        capStart: false, capEnd: false);
  }
  const skirt = [
    [384, 580],
    [494, 580],
    [506, 625],
    [526, 724],
    [488, 734],
    [446, 735, 1],
    [442, 716, 1],
    [436, 737, 1],
    [396, 738],
    [350, 728],
    [370, 625]
  ];
  cloth(g, body, skirt, const Color(0xFF3F6C9E));
  shade(
      g,
      body,
      skirt,
      const [
        [480, 590],
        [540, 590],
        [540, 750],
        [498, 750]
      ],
      const Color(0xFF325A88));
  cloth(
      g,
      body,
      const [
        [406, 476],
        [480, 476],
        [494, 520],
        [497, 582],
        [442, 588],
        [384, 582],
        [386, 520]
      ],
      const Color(0xFFFFFBF7));
  shade(
      g,
      body,
      skirt,
      const [
        [340, 590],
        [540, 590],
        [540, 612],
        [340, 612]
      ],
      const Color(0xFF2B4D77));
  seam(g, [body(442, 612), body(444, 680), body(441, 720)], 4,
      const Color(0xFF2F5581));
  seam(g, [body(402, 640), body(394, 690), body(388, 728)], 3.4,
      const Color(0xFF35608F));
  for (var i = -4; i <= 4; i++) {
    final bead = body(440 + i * 6, 487 - i * i * .9);
    g.fillStyle = const Color(0xFFFFFDF8);
    g.beginPath();
    g.ellipse(bead[0], bead[1], 3.7, 3.7, 0, 0, filmTau);
    g.fill();
  }
  j.addTop(cloth(
      g,
      body,
      const [
        [418, 468, 1],
        [398, 472],
        [380, 488],
        [376, 540],
        [374, 610],
        [362, 690],
        [370, 697],
        [410, 697],
        [418, 690],
        [427, 620],
        [434, 556],
        [430, 505]
      ],
      const Color(0xFF8DB9F5)));
  j.addTop(cloth(
      g,
      body,
      const [
        [466, 468, 1],
        [486, 472],
        [502, 488],
        [510, 540],
        [524, 610],
        [542, 688],
        [536, 696],
        [506, 698],
        [499, 690],
        [490, 620],
        [482, 556],
        [478, 505]
      ],
      const Color(0xFF8DB9F5)));
}

void _may(FilmGfx g, CastJoints j, BodyAt body, Color skin) {
  cloth(
      g,
      body,
      const [
        [404, 488],
        [440, 480],
        [500, 488],
        [528, 524],
        [534, 598],
        [520, 640],
        [440, 648],
        [360, 640],
        [346, 598],
        [352, 524],
        [380, 488]
      ],
      const Color(0xFFF59CAC));
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    sneaker(g, j.legs[key]!.ank, j.legs[key]!.r, side, const Color(0xFFFFFAF6),
        const Color(0xFFF9BFC8),
        ankH: 42);
    bareLeg(g, j.legs[key]!, skin, top: 70, bot: 60);
    final sockFrom = _alongLeg(j.legs[key]!, .8);
    ink(
        g,
        () => drawTube(
            g, sockFrom, j.legs[key]!.ank, 63, 63, const Color(0xFFFFFAF6),
            capStart: false, capEnd: false));
    final cuff = _alongLeg(j.legs[key]!, .835);
    drawTube(g, sockFrom, cuff, 58, 58, const Color(0xFFEADFE6),
        capStart: false, capEnd: false);
  }
  const skirt = [
    [392, 648],
    [488, 648],
    [508, 680],
    [530, 728, 1],
    [484, 742],
    [440, 746],
    [396, 742],
    [350, 728, 1],
    [372, 680]
  ];
  cloth(g, body, skirt, const Color(0xFF5F8FC2));
  shade(
      g,
      body,
      skirt,
      const [
        [484, 600],
        [550, 600],
        [560, 760],
        [500, 760]
      ],
      const Color(0xFF4A78AA));
  seam(g, [body(356, 716), body(440, 732), body(526, 716)], 3,
      const Color(0xFF8DB4DD));
  seam(g, [body(412, 668), body(407, 700), body(402, 740)], 3.4,
      const Color(0xFF4A78AA));
  seam(g, [body(468, 668), body(474, 700), body(480, 740)], 3.4,
      const Color(0xFF4A78AA));
  const top = [
    [418.4, 474.0],
    [398.5, 481.2],
    [386.9, 499.2],
    [386.9, 546.0],
    [386.1, 600.0],
    [381.9, 655.8, 1],
    [440.0, 664.8],
    [501.4, 655.8, 1],
    [497.3, 600.0],
    [496.4, 546.0],
    [496.4, 499.2],
    [484.8, 481.2],
    [463.2, 474.0]
  ];
  j.top = cloth(g, body, top, const Color(0xFFFFF3E2));
  shade(
      g,
      body,
      top,
      const [
        [501.4, 492.0],
        [479.8, 510.0],
        [476.5, 582.0],
        [483.2, 672.0],
        [519.7, 672.0],
        [519.7, 492.0]
      ],
      const Color(0xFFEBD8C6));
  cloth(
      g,
      body,
      const [
        [415.1, 457.8],
        [396.8, 466.8],
        [388.5, 483.0],
        [396.8, 499.2],
        [420.1, 511.8],
        [440.0, 528.0, 1],
        [463.2, 511.8],
        [486.5, 499.2],
        [494.8, 483.0],
        [486.5, 466.8],
        [468.2, 457.8],
        [463.2, 479.4],
        [441.7, 502.8, 1],
        [420.1, 479.4],
      ],
      const Color(0xFFFFF3E2));
  seam(g, [body(416.8, 468.6), body(425.1, 492.0), body(441.7, 508.2)], 9,
      const Color(0xFFEBD8C6));
  seam(g, [body(466.6, 468.6), body(458.3, 492.0), body(441.7, 508.2)], 9,
      const Color(0xFFEBD8C6));
  seam(g, [body(425, 520), body(425, 562)], 5, const Color(0xFFF59CAC));
  seam(g, [body(457, 520), body(457, 562)], 5, const Color(0xFFF59CAC));
}

void _john(FilmGfx g, CastJoints j, BodyAt body, Color skin) {
  cloth(
      g,
      body,
      const [
        [1082, 494],
        [1120, 486],
        [1196, 496],
        [1228, 536],
        [1234, 620],
        [1218, 664],
        [1124, 672],
        [1030, 664],
        [1016, 620],
        [1022, 536],
        [1052, 496]
      ],
      const Color(0xFF3C3A42));
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    sneaker(g, j.legs[key]!.ank, j.legs[key]!.r, side, const Color(0xFFFFFAF6),
        const Color(0xFFE4DFE4));
  }
  trousers(
      g,
      j,
      body,
      const [
        [1060, 655],
        [1124, 650],
        [1190, 655],
        [1199, 705],
        [1196, 742],
        [1160, 764],
        [1122, 772],
        [1086, 764],
        [1050, 742],
        [1047, 705]
      ],
      const Color(0xFFD6B88C));
  cloth(
      g,
      body,
      const [
        [1098, 480],
        [1086, 500],
        [1084, 600],
        [1084, 672, 1],
        [1124, 680],
        [1166, 672, 1],
        [1166, 600],
        [1164, 500],
        [1152, 480]
      ],
      const Color(0xFFFFF8F3));
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    final leg = j.legs[key]!;
    final x = filmLerp(leg.hip[0], leg.knee[0], .42);
    final y = filmLerp(leg.hip[1], leg.knee[1], .42);
    g.save();
    g.translate(x + side * 25, y);
    ink(g, () {
      g.fillStyle = const Color(0xFFD6B88C);
      g.beginPath();
      g.roundRect(-21, -22, 42, 56, 7);
      g.fill();
    });
    ink(g, () {
      g.fillStyle = const Color(0xFFE2C79F);
      g.beginPath();
      g.roundRect(-22, -28, 44, 20, 6);
      g.fill();
    });
    g.restore();
  }
  for (final side in [-1.0, 1.0]) {
    double x(double v) => 1125 + side * v;
    final panel = [
      [x(28), 478],
      [x(52), 487],
      [x(66), 508],
      [x(66), 560],
      [x(68), 620],
      [x(75), 690, 1],
      [x(50), 697],
      [x(27), 692, 1],
      [x(30), 600],
      [x(31), 530],
    ];
    j.addTop(cloth(g, body, panel, const Color(0xFF33507F)));
    if (side > 0) {
      shade(
          g,
          body,
          panel,
          const [
            [1182, 500],
            [1172, 600],
            [1176, 710],
            [1220, 710],
            [1220, 500]
          ],
          const Color(0xFF263D64));
    }
    for (final y in [572.0, 612.0, 652.0]) {
      final button = body(x(40), y);
      g.fillStyle = const Color(0xFFE9C27A);
      g.beginPath();
      g.ellipse(button[0], button[1], 3.4, 3.4, 0, 0, filmTau);
      g.fill();
    }
  }
}

void _max(FilmGfx g, CastPose pose, CastJoints j, BodyAt body, Color skin) {
  if (pose.pack) {
    cloth(
        g,
        body,
        const [
          [1082, 494],
          [1120, 486],
          [1196, 496],
          [1228, 536],
          [1234, 620],
          [1218, 664],
          [1124, 672],
          [1030, 664],
          [1016, 620],
          [1022, 536],
          [1052, 496]
        ],
        const Color(0xFF8A5738));
  }
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    sneaker(g, j.legs[key]!.ank, j.legs[key]!.r, side, const Color(0xFFFFFAF6),
        const Color(0xFFDCE3F2));
  }
  trousers(
      g,
      j,
      body,
      const [
        [1060, 655],
        [1124, 650],
        [1190, 655],
        [1199, 705],
        [1196, 742],
        [1160, 764],
        [1122, 772],
        [1086, 764],
        [1050, 742],
        [1047, 705]
      ],
      const Color(0xFFDDBB90));
  const top = [
    [1098, 480],
    [1074, 488],
    [1060, 508],
    [1060, 560],
    [1059, 620],
    [1054, 682, 1],
    [1124, 692],
    [1198, 682, 1],
    [1193, 620],
    [1192, 560],
    [1192, 508],
    [1178, 488],
    [1152, 480]
  ];
  j.top = cloth(g, body, top, const Color(0xFF3F74CC));
  shade(
      g,
      body,
      top,
      const [
        [1198, 500],
        [1172, 520],
        [1168, 600],
        [1176, 700],
        [1220, 700],
        [1220, 500]
      ],
      const Color(0xFF2F59A8));
  cloth(
      g,
      body,
      const [
        [1094, 462],
        [1072, 472],
        [1062, 490],
        [1072, 508],
        [1100, 522],
        [1124, 540, 1],
        [1152, 522],
        [1180, 508],
        [1190, 490],
        [1180, 472],
        [1158, 462],
        [1152, 486],
        [1126, 512, 1],
        [1100, 486]
      ],
      const Color(0xFF3F74CC));
}

void _bogie(FilmGfx g, CastJoints j, BodyAt body, Color skin) {
  cloth(
      g,
      body,
      const [
        [1140, 496],
        [1196, 504],
        [1226, 540],
        [1232, 620],
        [1216, 668],
        [1150, 672]
      ],
      const Color(0xFF8A5738));
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    sneaker(g, j.legs[key]!.ank, j.legs[key]!.r, side, const Color(0xFFFFFAF6),
        const Color(0xFFE9DDE4));
  }
  trousers(
      g,
      j,
      body,
      const [
        [1060, 655],
        [1124, 650],
        [1190, 655],
        [1199, 705],
        [1196, 742],
        [1160, 764],
        [1122, 772],
        [1086, 764],
        [1050, 742],
        [1047, 705]
      ],
      const Color(0xFF54505E));
  const top = [
    [1098, 480],
    [1074, 488],
    [1060, 508],
    [1062, 560],
    [1057, 620],
    [1046, 682, 1],
    [1124, 692],
    [1202, 682, 1],
    [1193, 620],
    [1190, 560],
    [1192, 508],
    [1178, 488],
    [1152, 480]
  ];
  j.top = cloth(g, body, top, const Color(0xFFFFF8F3));
  shade(
      g,
      body,
      top,
      const [
        [1196, 500],
        [1168, 520],
        [1164, 600],
        [1174, 700],
        [1220, 700],
        [1220, 500]
      ],
      const Color(0xFFE7DCE6));
}

void _torto(FilmGfx g, CastPose pose, CastJoints j, BodyAt body, Color skin) {
  cloth(
      g,
      body,
      const [
        [1124, 478],
        [1190, 486],
        [1236, 520],
        [1256, 590],
        [1240, 662],
        [1190, 694],
        [1124, 700],
        [1058, 694],
        [1008, 662],
        [992, 590],
        [1012, 520],
        [1058, 486]
      ],
      const Color(0xFF8A5738));
  cloth(
      g,
      body,
      const [
        [1124, 490],
        [1184, 498],
        [1224, 530],
        [1242, 590],
        [1228, 652],
        [1184, 682],
        [1124, 688],
        [1064, 682],
        [1020, 652],
        [1006, 590],
        [1024, 530],
        [1064, 498]
      ],
      const Color(0xFF5E8C46));
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    sneaker(g, j.legs[key]!.ank, j.legs[key]!.r, side, const Color(0xFF6B8A4A),
        const Color(0xFFFFF4E2));
    bareLeg(g, j.legs[key]!, skin, top: 64, bot: 60);
  }
  trousers(
      g,
      j,
      body,
      const [
        [1056, 655],
        [1124, 650],
        [1194, 655],
        [1201, 705],
        [1198, 742],
        [1160, 764],
        [1122, 772],
        [1086, 764],
        [1048, 742],
        [1045, 705]
      ],
      const Color(0xFFDDC199),
      bot: 92,
      to: .48);
  cloth(
      g,
      body,
      const [
        [1098, 480],
        [1080, 500],
        [1076, 600],
        [1076, 668, 1],
        [1124, 676],
        [1174, 668, 1],
        [1174, 600],
        [1170, 500],
        [1152, 480]
      ],
      const Color(0xFFFFF3DC));
  cloth(
      g,
      body,
      const [
        [1070, 660, 1],
        [1124, 667],
        [1180, 660, 1],
        [1180, 680, 1],
        [1124, 687],
        [1070, 680, 1]
      ],
      const Color(0xFF7A4B2C));
  for (final side in [-1.0, 1.0]) {
    double x(double v) => 1125 + side * v;
    final panel = [
      [x(26), 478],
      [x(54), 487],
      [x(71), 508],
      [x(71), 560],
      [x(74), 620],
      [x(82), 700, 1],
      [x(58), 707],
      [x(38), 702, 1],
      [x(38), 600],
      [x(36), 530],
    ];
    final front = cloth(g, body, panel, const Color(0xFF6B7344));
    if (side > 0) {
      shade(
          g,
          body,
          panel,
          const [
            [1186, 500],
            [1178, 600],
            [1184, 720],
            [1226, 720],
            [1226, 500]
          ],
          const Color(0xFF525A33));
    }
    final lapel = cloth(
        g,
        body,
        [
          [x(24), 476, 1],
          [x(50), 484],
          [x(60), 520, 1],
          [x(38), 556, 1],
          [x(30), 520],
        ],
        const Color(0xFF8A9160));
    // The lapel lies over the shoulder.
    j.addTop(Path.combine(PathOperation.difference, front, lapel));
  }
  final bow = body(1125, 506);
  g.save();
  g.translate(bow[0], bow[1]);
  ink(g, () {
    g.fillStyle = const Color(0xFFF5B82E);
    for (final side in [-1.0, 1.0]) {
      g.fill(peoplePath([
        [0, -5],
        [side * 16, -15],
        [side * 30, -13],
        [side * 31, 0],
        [side * 30, 13],
        [side * 16, 13],
        [0, 6],
      ]));
    }
  });
  g.fillStyle = const Color(0xFFE5A41F);
  g.beginPath();
  g.ellipse(0, 0, 7.5, 9, 0, 0, filmTau);
  g.fill();
  g.restore();
  final watch = body(1076 + pose.hair * 30, 742);
  seam(g, [body(1086, 682), watch], 3.4, const Color(0xFFD9A52F));
  g.fillStyle = const Color(0xFFF2C14A);
  g.beginPath();
  g.ellipse(watch[0], watch[1], 15, 15, 0, 0, filmTau);
  g.fill();
}

/// Capy's daisy-shirt body as the demo rig draws it: a pear that widens
/// toward the hips (and wobbles with [jig]), lower shading, leaf-print panels,
/// edge highlights and six daisies. The collar comes later ([drawCopyCollar]).
BodyAt copyBodyAt(BodyAt body, double jig) => (x, y) {
      final k = math.sin(filmClamp((y - 250) / 260) * math.pi);
      return body(
          222 + (x - 222) * (1.1 + .14 * k + jig * k), y + jig * 26 * k);
    };

void _petal(FilmGfx g, double r) {
  g.fillStyle = const Color(0xFFFFFFFF);
  for (var i = 0; i < 5; i++) {
    final a = -math.pi / 2 + i / 5 * filmTau;
    g.beginPath();
    g.ellipse(math.cos(a) * r * .58, math.sin(a) * r * .58, r * .42, r * .36, a,
        0, filmTau);
    g.fill();
  }
  g.fillStyle = const Color(0xFFF9D21B);
  g.beginPath();
  g.ellipse(0, 0, r * .28, r * .28, 0, 0, filmTau);
  g.fill();
}

void _drawDaisyCopyBody(FilmGfx g, CastJoints j, BodyAt body, double jig) {
  const gr = Color(0xFF86B548), gd = Color(0xFF5E8F38), gl = Color(0xFFA5CC68);
  final b = copyBodyAt(body, jig);
  final rc = j.hipR + j.bend;
  List<List<num>> w(List<List<num>> pts) => [
        for (final p in pts)
          [...b(p[0].toDouble(), p[1].toDouble()), if (p.length > 2) p[2]],
      ];
  const outline = [
    [150, 262],
    [112, 290],
    [82, 350],
    [66, 420],
    [80, 478],
    [130, 506],
    [222, 512],
    [314, 506],
    [364, 478],
    [378, 420],
    [362, 350],
    [332, 290],
    [294, 262],
  ];
  ink(g, () {
    g.fillStyle = const Color(0xFFBD7C40);
    g.fill(peoplePath(w(outline)));
  });
  g.fillStyle = const Color(0xFFCF9457);
  g.fill(peoplePath(w(const [
    [222, 300],
    [176, 330],
    [158, 400],
    [172, 468],
    [222, 488],
    [272, 468],
    [286, 400],
    [268, 330]
  ])));
  g.save();
  g.clip(peoplePath(w(outline)));
  g.fillStyle = const Color(0xFFA5672F);
  g.fill(peoplePath(w(const [
    [330, 440],
    [352, 470],
    [300, 494],
    [222, 500],
    [130, 496],
    [60, 470],
    [60, 540],
    [390, 540],
    [400, 420]
  ])));
  g.restore();
  for (final s in [-1.0, 1.0]) {
    final panel = peoplePath(w([
      [222 + s * 42, 258, 1],
      [222 + s * 96, 268],
      [222 + s * 126, 310],
      [222 + s * 146, 366],
      [222 + s * 157, 426],
      [222 + s * 146, 440, 1],
      [222 + s * 74, 448, 1],
      [222 + s * 62, 436, 1],
      [222 + s * 58, 370],
      [222 + s * 48, 310],
    ]));
    ink(g, () {
      g.fillStyle = gr;
      g.fill(panel);
    });
    j.addTop(panel);
    g.save();
    g.clip(panel);
    if (s > 0) {
      g.fillStyle = gd;
      g.fill(peoplePath(w(const [
        [346, 300],
        [350, 360],
        [356, 460],
        [400, 460],
        [400, 300]
      ])));
    }
    for (final leaf in const [
      [52.0, 326.0, .5],
      [78.0, 372.0, -.6],
      [66.0, 424.0, .8],
      [112.0, 378.0, .3],
      [134.0, 428.0, -.5],
      [98.0, 300.0, 1.0]
    ]) {
      final at = b(222 + s * leaf[0], leaf[1]);
      g.save();
      g.translate(at[0], at[1]);
      g.rotate(rc + leaf[2] * s);
      for (final u in [-.5, .5]) {
        g.save();
        g.rotate(u);
        g.fillStyle = gd;
        g.beginPath();
        g.ellipse(0, -9, 4.4, 10, 0, 0, filmTau);
        g.fill();
        g.restore();
      }
      g.restore();
    }
    g.restore();
    final edge = w([
      [222 + s * 50, 300],
      [222 + s * 61, 370],
      [222 + s * 66, 438]
    ]);
    g.beginPath();
    g.moveTo(edge[0][0].toDouble(), edge[0][1].toDouble());
    g.quadraticCurveTo(edge[1][0].toDouble(), edge[1][1].toDouble(),
        edge[2][0].toDouble(), edge[2][1].toDouble());
    g.lineWidth = 4;
    g.lineCap = 'round';
    g.strokeStyle = gl;
    g.stroke();
  }
  for (final f in const [
    [146.0, 340.0, 15.0],
    [138.0, 408.0, 18.0],
    [96.0, 424.0, 14.0],
    [298.0, 340.0, 15.0],
    [306.0, 408.0, 18.0],
    [348.0, 424.0, 14.0]
  ]) {
    final at = b(f[0], f[1]);
    g.save();
    g.translate(at[0], at[1]);
    g.rotate(rc + f[0]);
    _petal(g, f[2]);
    g.restore();
  }
}

/// The open collar, drawn over hanging arms like the demo.
void drawCopyCollar(FilmGfx g, BodyAt body, double jig) {
  final b = copyBodyAt(body, jig);
  for (final s in [-1.0, 1.0]) {
    final lapel = peoplePath([
      for (final (i, p) in [
        [222 + s * 34, 262.0],
        [222 + s * 92, 268.0],
        [222 + s * 104, 296.0],
        [222 + s * 66, 330.0],
        [222 + s * 46, 300.0],
      ].indexed)
        [...b(p[0], p[1]), if (i == 2 || i == 3) 1],
    ]);
    ink(g, () {
      g.fillStyle = const Color(0xFFA5CC68);
      g.fill(lapel);
    }, 3.4);
  }
}

void drawCopyBody(FilmGfx g, CastJoints j, BodyAt body,
    {required bool daisy, double jig = 0}) {
  if (daisy) {
    for (final key in ['L', 'R']) {
      final side = key == 'L' ? -1.0 : 1.0;
      ink(g, () {
        drawTube(g, j.legs[key]!.hip, j.legs[key]!.knee, 100, 88,
            const Color(0xFFAE7036));
        drawTube(g, j.legs[key]!.knee, j.legs[key]!.ank, 88, 78,
            const Color(0xFFAE7036));
      });
      g.save();
      g.translate(j.legs[key]!.ank[0], j.legs[key]!.ank[1]);
      g.scaleBy(side, 1);
      ink(g, () {
        g.fillStyle = const Color(0xFF5B3B2B);
        g.fill(peoplePath(const [
          [-40, 8],
          [-30, -6],
          [10, -10],
          [36, -2],
          [52, 14],
          [52, 27],
          [40, 31],
          [-34, 31],
          [-42, 24],
        ]));
      });
      g.restore();
    }
    _drawDaisyCopyBody(g, j, body, jig);
    return;
  }
  for (final key in ['L', 'R']) {
    final side = key == 'L' ? -1.0 : 1.0;
    ink(g, () {
      drawTube(g, j.legs[key]!.hip, j.legs[key]!.knee, 100, 88,
          const Color(0xFFAE7036));
      drawTube(g, j.legs[key]!.knee, j.legs[key]!.ank, 88, 78,
          const Color(0xFFAE7036));
    });
    g.save();
    g.translate(j.legs[key]!.ank[0], j.legs[key]!.ank[1]);
    g.scaleBy(side, 1);
    ink(g, () {
      g.fillStyle = const Color(0xFF5B3B2B);
      g.fill(peoplePath(const [
        [-40, 8],
        [-30, -6],
        [10, -10],
        [36, -2],
        [52, 14],
        [52, 27],
        [40, 31],
        [-34, 31],
        [-42, 24],
      ]));
    });
    g.restore();
  }
  cloth(
      g,
      body,
      const [
        [150, 262],
        [112, 290],
        [82, 350],
        [66, 420],
        [80, 478],
        [130, 506],
        [222, 512],
        [314, 506],
        [364, 478],
        [378, 420],
        [362, 350],
        [332, 290],
        [294, 262],
      ],
      const Color(0xFFBD7C40));
  g.fillStyle = const Color(0xFFCF9457);
  g.fill(peoplePath([
    for (final p in const [
      [222, 300],
      [176, 330],
      [158, 400],
      [172, 468],
      [222, 488],
      [272, 468],
      [286, 400],
      [268, 330]
    ])
      body(p[0].toDouble(), p[1].toDouble()),
  ]));
  final shirt = daisy ? const Color(0xFF86B548) : const Color(0xFF93BD52);
  for (final side in [-1.0, 1.0]) {
    final panel = [
      [222 + side * 42, 258],
      [222 + side * 96, 268],
      [222 + side * 126, 310],
      [222 + side * 146, 366],
      [222 + side * 157, 426],
      [222 + side * 146, 440, 1],
      [222 + side * 74, 448, 1],
      [222 + side * 62, 436, 1],
      [222 + side * 58, 370],
      [222 + side * 48, 310],
    ];
    j.addTop(cloth(g, body, panel, shirt));
    for (final flower in [
      [52.0, 326.0],
      [78.0, 372.0],
      [66.0, 424.0],
      [112.0, 378.0],
    ]) {
      final at = body(222 + side * flower[0], flower[1]);
      g.fillStyle = const Color(0xFFFFFFFF);
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + i * filmTau / 5;
        g.beginPath();
        g.ellipse(at[0] + math.cos(a) * 7, at[1] + math.sin(a) * 7, 5, 4.2, a,
            0, filmTau);
        g.fill();
      }
      g.fillStyle = const Color(0xFFF9D21B);
      g.beginPath();
      g.ellipse(at[0], at[1], 3.4, 3.4, 0, 0, filmTau);
      g.fill();
    }
  }
}
