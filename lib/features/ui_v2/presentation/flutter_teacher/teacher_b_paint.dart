import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'svg_path.dart';

const _tau = math.pi * 2;
const _mx = 645.0;
const _ink = Color(0xFF2A1E17);
const _lw = 18.0;
const _th = 14.0;
const _fr = Color(0xFF241C18);
const _sk = Color(0xFFFFDA32);
const _sk2 = Color(0xFFFCC728);
const _sk3 = Color(0xFFFFEA80);
const _shirt = Color(0xFF1594EC);
const _shirt2 = Color(0xFF0F82D6);

double _clamp(double v, [double a = 0, double b = 1]) => math.max(a, math.min(b, v));
double _lerp(double a, double b, double k) => a + (b - a) * k;
double _ss(double k) {
  k = _clamp(k);
  return k * k * (3 - 2 * k);
}

double _back(double k) {
  k = _clamp(k) - 1;
  return 1 + k * k * (3.4 * k + 2.4);
}

class TeacherBPose {
  const TeacherBPose({
    required this.mood,
    required this.age,
    required this.time,
    required this.crouch,
    required this.hipX,
    required this.bend,
    required this.headTilt,
    required this.lookX,
    required this.lookY,
    required this.happy,
    required this.armL,
    required this.armR,
    required this.mouth,
    required this.blink,
    required this.handL,
    required this.handR,
  });

  final String mood;
  final double age;
  final double time;
  final double crouch;
  final double hipX;
  final double bend;
  final double headTilt;
  final double lookX;
  final double lookY;
  final double happy;
  final List<double> armL;
  final List<double> armR;
  final double mouth;
  final double blink;
  final String handL;
  final String handR;
}

final _body = parseSvgPath(
  'M404,394 C398,470 330,540 284,650 C236,770 220,960 212,1200 L200,2600 L1090,2600 L1074,1200 C1068,1010 1052,850 1004,700 C958,560 850,440 818,326 C690,290 520,310 404,394 Z',
);
final _bodyS = parseSvgPath(
  'M760,300 C800,460 950,610 972,840 C984,980 978,1120 970,1500 L1300,1500 L1300,260 Z',
);
final _hi1 = parseSvgPath('M444,488 C392,560 342,640 320,730');
final _hi2 = parseSvgPath('M306,800 L304,824');
final _stem = parseSvgPath(
  'M404,394 C390,330 368,268 350,212 C342,184 352,164 376,146 C460,88 570,58 690,58 C768,58 796,82 800,118 L818,326 C690,306 530,322 404,394 Z',
);
final _stemS = parseSvgPath('M720,40 L900,40 L900,360 L736,360 C744,240 742,140 720,40 Z');
final _stemH = parseSvgPath('M404,186 C480,136 580,108 686,104');
final _shirtPath = parseSvgPath(
  'M206,1200 L648,1472 L1084,1200 L1118,1271 C1130,1380 1090,1440 1070,1536 C1090,1640 1100,1740 1110,1817 L1150,2600 L140,2600 L176,1817 C190,1720 206,1620 220,1540 C200,1440 160,1380 172,1271 Z',
);
final _shirtS = parseSvgPath(
  'M1010,1300 L1300,1300 L1300,2660 L1066,2660 C1060,2000 1040,1600 1010,1300 Z',
);
final _sideL = parseSvgPath('M220,1540 C206,1620 190,1720 176,1817 L140,2600');
final _sideR = parseSvgPath('M1070,1540 C1084,1620 1100,1720 1112,1817 L1150,2600');
final _placket = parseSvgPath('M648,1472 C622,1488 620,1508 620,1540 L622,2600');
final _strap = parseSvgPath('M960,1380 C880,1500 700,1660 478,1818 L160,2040');
final _collar = parseSvgPath(
  'M206,1200 C190,1212 168,1256 174,1276 C214,1344 270,1416 322,1468 Q338,1484 356,1470 C410,1424 456,1418 520,1428 C580,1436 610,1456 648,1472 Z',
);
final _collarLine = parseSvgPath(
  'M648,1472 L222,1204 Q206,1194 198,1212 C184,1240 170,1262 178,1280 C214,1344 270,1416 322,1468 Q338,1484 356,1470 C410,1424 456,1418 520,1428',
);
final _smile = parseSvgPath(
  'M-136,14 C-138,-8 -118,-14 -94,-8 C-34,8 34,8 94,-8 C118,-14 138,-8 136,14 C126,112 76,178 0,178 C-76,178 -126,112 -136,14 Z',
);
final _grin = parseSvgPath(
  'M-168,8 C-170,-18 -148,-26 -120,-20 C-44,2 44,2 120,-20 C148,-26 170,-18 168,8 C158,140 96,222 0,222 C-96,222 -158,140 -168,8 Z',
);

class _Cap {
  const _Cap(this.x0, this.y0, this.x1, this.y1, this.w);
  final double x0, y0, x1, y1, w;
}

class _Hand {
  const _Hand({
    required this.blobs,
    this.fingers = const [],
    this.thumb = const [],
    this.lines = const [],
  });
  final List<_Cap> blobs;
  final List<_Cap> fingers;
  final List<_Cap> thumb;
  final List<List<Offset>> lines;
}

const _mitt = _Hand(blobs: [_Cap(0, -40, 0, -78, 190)], thumb: [_Cap(70, -20, 84, -78, 74)], lines: [
  [Offset(40, -6), Offset(62, -40), Offset(56, -82)],
]);

final _hands4 = <String, _Hand>{
  'mitt': _mitt,
  'open': const _Hand(
    blobs: [_Cap(0, -52, 0, -70, 192)],
    fingers: [
      _Cap(-62, -104, -108, -196, 78),
      _Cap(-2, -126, -8, -248, 80),
      _Cap(58, -100, 100, -194, 76),
    ],
    thumb: [_Cap(66, -32, 160, -70, 70)],
  ),
  'up': const _Hand(
    blobs: [_Cap(-34, -66, 14, -66, 186)],
    fingers: [
      _Cap(20, -124, 88, -124, 62),
      _Cap(20, -68, 98, -68, 62),
      _Cap(20, -12, 86, -12, 60),
    ],
    thumb: [_Cap(-44, -110, -78, -226, 98)],
    lines: [
      [Offset(34, -96), Offset(80, -95), Offset(124, -97)],
      [Offset(34, -40), Offset(80, -39), Offset(124, -40)],
      [Offset(34, -96), Offset(12, -66), Offset(34, -40)],
    ],
  ),
  'point': const _Hand(
    blobs: [_Cap(-24, -58, 22, -58, 184)],
    fingers: [
      _Cap(-72, -98, -76, -132, 66),
      _Cap(-8, -112, -8, -152, 68),
      _Cap(62, -100, 78, -296, 80),
    ],
    lines: [
      [Offset(104, -36), Offset(40, -84), Offset(-36, -62)],
      [Offset(-36, -62), Offset(-58, -38), Offset(-24, -24)],
      [Offset(-42, -156), Offset(-38, -124), Offset(-44, -92)],
      [Offset(30, -160), Offset(34, -126), Offset(26, -94)],
    ],
  ),
};

Paint _stroke(double w, Color c, {StrokeCap cap = StrokeCap.round}) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = cap
  ..strokeJoin = StrokeJoin.round
  ..color = c;

void _fill(Canvas canvas, Path path, Color color) {
  canvas.drawPath(path, Paint()..color = color);
}

void _strokePath(Canvas canvas, Path path, [double w = _lw, Color c = _ink]) {
  canvas.drawPath(path, _stroke(w, c));
}

void _part(Canvas canvas, Path path, Color color, [void Function()? inner]) {
  _fill(canvas, path, color);
  if (inner != null) {
    canvas.save();
    canvas.clipPath(path);
    inner();
    canvas.restore();
  }
  _strokePath(canvas, path);
}

void _ellipse(Canvas canvas, double x, double y, double a, double b, Color color, [double r = 0]) {
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(r);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: math.max(0, a) * 2, height: math.max(0, b) * 2),
    Paint()..color = color,
  );
  canvas.restore();
}

void _curve(Canvas canvas, Offset a, Offset q, Offset b, double w, Color c) {
  canvas.drawPath(
    Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(q.dx, q.dy, b.dx, b.dy),
    _stroke(w, c),
  );
}

void _star4(Canvas canvas, double x, double y, double r, Color color, [double a = 0]) {
  if (r <= 0) return;
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(a);
  final path = Path()..moveTo(0, -r);
  var px = 0.0;
  var py = -r;
  for (var i = 0; i < 4; i++) {
    final nx = -py;
    final ny = px;
    path.quadraticBezierTo(0, 0, nx, ny);
    px = nx;
    py = ny;
  }
  path.close();
  canvas.drawPath(path, Paint()..color = color);
  canvas.restore();
}

void _flower(Canvas canvas, double x, double y, double r, [double a = 0]) {
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(a);
  for (var i = 0; i < 5; i++) {
    canvas.save();
    canvas.rotate(i * _tau / 5);
    _ellipse(canvas, 0, -r * 0.62, r * 0.36, r * 0.40, Colors.white);
    canvas.restore();
  }
  _ellipse(canvas, 0, 0, r * 0.44, r * 0.44, Colors.white);
  _ellipse(canvas, 0, 0, r * 0.29, r * 0.29, const Color(0xFFFFC51C));
  canvas.restore();
}

List<double> _openUp(List<double> arm) {
  final a0 = arm[0];
  final a1 = arm[1];
  final a2 = arm.length > 2 ? arm[2] : 0.0;
  final h = 1 - _ss((a0 - 0.2) / 0.4);
  return [a0 + 0.23 * h, a1 - 0.16 * h, a2];
}

void _drawCap(Canvas canvas, _Cap q, double w, Color c, [double dx = 0, double dy = 0]) {
  canvas.drawLine(
    Offset(q.x0 + dx, q.y0 + dy),
    Offset(q.x1 + dx + 0.01, q.y1 + dy),
    _stroke(w, c),
  );
}

void _arm(Canvas canvas, double sx, double sy, double s, List<double> arm, String handName) {
  const upLen = 296.0;
  const fo = 236.0;
  const aw = 176.0;
  final opened = _openUp(arm);
  final u = opened[0] * s;
  final f = u + opened[1] * s;
  final elbow = Offset(sx + math.sin(u) * upLen, sy + math.cos(u) * upLen);
  final wrist = Offset(elbow.dx + math.sin(f) * fo, elbow.dy + math.cos(f) * fo);
  final hand = _hands4[handName] ?? _mitt;
  final up = handName == 'up';
  const k = 0.46;
  final bone = Path()
    ..moveTo(sx, sy)
    ..lineTo(_lerp(elbow.dx, sx, k), _lerp(elbow.dy, sy, k))
    ..quadraticBezierTo(elbow.dx, elbow.dy, _lerp(elbow.dx, wrist.dx, k), _lerp(elbow.dy, wrist.dy, k))
    ..lineTo(wrist.dx, wrist.dy);
  final ang = up ? (opened[0] * 0.06) * s : math.pi - (f + opened[2] * s);
  final parts = [...hand.blobs, ...hand.fingers, ...hand.thumb];

  void handSpace(void Function() draw) {
    canvas.save();
    canvas.translate(wrist.dx, wrist.dy);
    canvas.rotate(ang);
    canvas.scale(s > 0 ? -1.12 : 1.12, 1.12);
    draw();
    canvas.restore();
  }

  _strokePath(canvas, bone, aw + _lw);
  handSpace(() {
    for (final q in parts) {
      _drawCap(canvas, q, q.w + _lw, _ink);
    }
  });
  _strokePath(canvas, bone, aw - _lw, _sk2);
  handSpace(() {
    for (final q in parts) {
      _drawCap(canvas, q, q.w - _lw, _sk2);
    }
  });
  canvas.save();
  canvas.translate(-13, -10);
  _strokePath(canvas, bone, aw - _lw - 34, _sk);
  canvas.restore();
  final lx = s > 0 ? 8.0 : -8.0;
  handSpace(() {
    for (final q in parts) {
      _drawCap(canvas, q, q.w - _lw - 22, _sk, math.cos(ang) * lx, -6);
    }
  });
  handSpace(() {
    for (final line in hand.lines) {
      _curve(canvas, line[0], line[1], line[2], _th, _ink);
    }
  });
}

void _sleeve(Canvas canvas, double sx, double sy, double s, List<double> arm) {
  final u = _openUp(arm)[0] * s;
  final d = Offset(math.sin(u), math.cos(u));
  final n = Offset(d.dy * s, -d.dx * s);
  Offset w(double a, double o) => Offset(sx + d.dx * a + n.dx * o, sy + d.dy * a + n.dy * o);
  double x(double value) => _mx + s * (value - _mx);
  final q = Offset(x(1116), 1284);
  final pit = Offset(x(1070), 1544);
  final c1 = w(60, 134);
  final c2 = w(150, 146);
  final hO = w(246, 124);
  final hO2 = w(254, 104);
  final hI = w(244, -104);
  final m = w(150, -84);
  final rest = math.cos(u) > 0.7;
  final outline = Path()
    ..moveTo(q.dx, q.dy)
    ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, hO.dx, hO.dy)
    ..quadraticBezierTo(w(256, 120).dx, w(256, 120).dy, hO2.dx, hO2.dy)
    ..lineTo(hI.dx, hI.dy);
  if (rest) {
    outline.lineTo(w(246, -104).dx, w(246, -104).dy);
  } else {
    outline.quadraticBezierTo(m.dx, m.dy, pit.dx, pit.dy);
  }
  final fill = Path.from(outline);
  if (rest) fill.lineTo(pit.dx, pit.dy);
  fill
    ..lineTo(x(1000), 1500)
    ..lineTo(x(1000), 1330)
    ..close();
  _fill(canvas, fill, _shirt);
  canvas.save();
  canvas.clipPath(fill);
  final flowerAt = w(106, 4);
  _flower(canvas, flowerAt.dx, flowerAt.dy, 102, u + 0.25 * s);
  canvas.restore();
  _strokePath(canvas, outline);
  if (rest) {
    _strokePath(
      canvas,
      Path()
        ..moveTo(pit.dx, pit.dy)
        ..lineTo(hI.dx, hI.dy),
    );
  }
}

Path _mouthPath(Path source, double sx, double sy) {
  final matrix = Matrix4.identity()
    ..translate(_mx, 1034)
    ..scale(sx, sy);
  return source.transform(matrix.storage);
}

void _face(Canvas canvas, TeacherBPose pose) {
  final mood = pose.mood;
  final age = pose.age;
  final t = pose.time;
  final lx = pose.lookX;
  final ly = pose.lookY;
  final blink = pose.blink;
  final open = _clamp(pose.mouth);
  final joy = mood == 'yay' || (pose.happy > 0.5 && mood != 'thumb');
  final blush = const {'yay': 0.85, 'thumb': 0.7, 'kind': 0.7}[mood] ?? 0.55;
  final blushPaint = Paint()..color = const Color(0xFFFF9A2E).withValues(alpha: blush);
  canvas.drawOval(Rect.fromCenter(center: const Offset(_mx - 252, 1042), width: 114, height: 72), blushPaint);
  canvas.drawOval(Rect.fromCenter(center: const Offset(_mx + 252, 1042), width: 114, height: 72), blushPaint);

  for (final eye in [
    [_mx - 158, 855.0, 110.0, 122.0, 24.0, 4.0, -1.0],
    [_mx + 158, 855.0, 110.0, 122.0, -24.0, 4.0, 1.0],
  ]) {
    final x = eye[0];
    final y = eye[1];
    final rx = eye[2];
    final ry = eye[3];
    final dx = eye[4];
    final dy = eye[5];
    final side = eye[6];
    final wink = mood == 'thumb' && side > 0;
    if (joy || wink) {
      _curve(canvas, Offset(x - 76, y + 28), Offset(x, y - 112), Offset(x + 76, y + 28), 34, const Color(0xFF33201A));
      continue;
    }
    final lid = math.max(blink, mood == 'think' ? 0.1 : 0.0);
    if (lid > 0.9) {
      _curve(canvas, Offset(x - 78, y + 8), Offset(x, y + 74), Offset(x + 78, y + 8), 30, const Color(0xFF33201A));
      continue;
    }
    canvas.save();
    canvas.translate(x, y);
    final eyePath = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2));
    _fill(canvas, eyePath, Colors.white);
    canvas.save();
    canvas.clipPath(eyePath);
    canvas.drawPath(
      Path()
        ..moveTo(-200, -240)
        ..lineTo(200, -240)
        ..lineTo(200, -ry * 0.62)
        ..quadraticBezierTo(0, -ry * 0.86, -200, -ry * 0.62)
        ..close(),
      Paint()..color = const Color(0x4DE6D3DA),
    );
    final pr = mood == 'kind' ? 1.08 : 1.0;
    final px = dx + lx * 30;
    final py = dy + ly * 38;
    _ellipse(canvas, px, py, 49 * pr, 69 * pr, const Color(0xFF241C18));
    _ellipse(canvas, px - 9 * pr, py - 27 * pr, 19 * pr, 20 * pr, Colors.white);
    if (lid > 0.02) {
      final lidY = -ry + ry * 2 * lid;
      canvas.drawPath(
        Path()
          ..moveTo(-200, -300)
          ..lineTo(200, -300)
          ..lineTo(200, lidY)
          ..quadraticBezierTo(0, lidY + 14, -200, lidY)
          ..close(),
        Paint()..color = const Color(0xFFFBC220),
      );
      _curve(canvas, Offset(-160, lidY), Offset(0, lidY + 12), Offset(160, lidY), 20, const Color(0xFF33201A));
    }
    canvas.restore();
    canvas.restore();
  }

  canvas.drawOval(
    Rect.fromCenter(center: const Offset(_mx - 178, 851), width: 306, height: 306),
    _stroke(35, _fr),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(_mx + 178, 851), width: 306, height: 306),
    _stroke(35, _fr),
  );
  _curve(canvas, const Offset(_mx - 42, 838), const Offset(_mx, 826), const Offset(_mx + 42, 838), 50, _fr);

  final brows = switch (mood) {
    'yay' => [20.0, 20.0, 0.0],
    'thumb' => [6.0, 26.0, 0.0],
    'kind' => [8.0, 8.0, -0.16],
    'think' => [-4.0, 44.0, 0.0],
    'ask' => [4.0, 40.0, 0.0],
    _ => [0.0, 0.0, 0.0],
  };
  for (final brow in [
    [_mx - 168, 598.0, -62.0, 24.0, -14.0, -48.0, 64.0, 0.0, 0.0],
    [_mx + 168, 598.0, 62.0, 24.0, 14.0, -48.0, -64.0, 0.0, 1.0],
  ]) {
    final i = brow[8].toInt();
    canvas.save();
    canvas.translate(brow[0], brow[1] - brows[i]);
    canvas.rotate((i == 1 ? -1 : 1) * brows[2]);
    _curve(
      canvas,
      Offset(brow[2], brow[3]),
      Offset(brow[4], brow[5]),
      Offset(brow[6], brow[7]),
      37,
      _fr,
    );
    canvas.restore();
  }

  void openMouth(Path source, double sx, double sy, {bool teeth = false}) {
    final path = _mouthPath(source, sx, sy);
    _part(canvas, path, const Color(0xFF5E2A22), () {
      if (teeth) {
        canvas.drawPath(
          Path()
            ..moveTo(_mx - 200, 944)
            ..lineTo(_mx + 200, 944)
            ..lineTo(_mx + 200, 1044)
            ..quadraticBezierTo(_mx, 1100, _mx - 200, 1044)
            ..close(),
          Paint()..color = const Color(0xFFFFFDF8),
        );
      }
      _ellipse(canvas, _mx, 1034 + (identical(source, _grin) ? 216 : 176) * sy, 122, 30 + 50 * sy, const Color(0xFFFA6A61));
    });
  }

  if (open >= 0.07) {
    openMouth(_smile, 0.96, 0.26 + open * 0.86);
  } else if (mood == 'yay') {
    openMouth(_grin, 1, 1, teeth: true);
  } else if (mood == 'thumb') {
    openMouth(_smile, 1, 0.9);
  } else if (mood == 'think') {
    _curve(canvas, const Offset(_mx - 70, 1090), const Offset(_mx + 14, 1116), const Offset(_mx + 74, 1070), 24, _ink);
  } else {
    canvas.drawPath(
      Path()
        ..moveTo(_mx - 102, 1058)
        ..cubicTo(_mx - 62, 1120, _mx + 62, 1120, _mx + 102, 1058),
      _stroke(23, _ink),
    );
  }

  if (mood == 'think') {
    final a = _clamp((age - 0.3) / 0.2);
    final y = 560 + 110 * _ss((age - 0.5) / 1.6);
    if (a > 0) {
      canvas.save();
      canvas.translate(1120, y - 90);
      final drop = thinkSweatDropPath();
      canvas.drawPath(drop, Paint()..color = const Color(0xFF8CC4F2).withValues(alpha: a));
      canvas.drawPath(drop, _stroke(_lw, _ink)..color = _ink.withValues(alpha: a));
      _ellipse(canvas, -18, 36, 12, 20, const Color(0xFFE6F5FF).withValues(alpha: a), 0.3);
      canvas.restore();
    }
  }
  if (mood == 'yay') {
    for (final star in [
      [10.0, 620.0, 88.0, 0.0],
      [1230.0, 760.0, 74.0, 0.1],
      [-20.0, 1010.0, 54.0, 0.2],
      [1290.0, 1060.0, 52.0, 0.05],
    ]) {
      _star4(
        canvas,
        star[0],
        star[1],
        star[2] * _back((age - star[3]) / 0.25) * (0.75 + 0.25 * math.sin(t * 8 + star[0])),
        Colors.white,
        0.2,
      );
    }
  }
  if (mood == 'thumb') {
    _star4(canvas, _mx + 280, 1030, 84 * math.sin(_clamp((age - 0.25) / 0.5) * math.pi), Colors.white, age * 2);
  }
  if (mood == 'listen') {
    for (var i = 0; i < 3; i++) {
      final u = (t * 0.9 + i / 3) % 1;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(20 - 130 * (1 - u), 900), radius: 56 + 80 * (1 - u)),
        -0.8,
        1.6,
        false,
        _stroke(24, const Color(0xFF4E7FC4))..color = const Color(0xFF4E7FC4).withValues(alpha: math.sin(u * math.pi)),
      );
    }
  }
}

/// Think-pose sweat drop. The SVG arc sweeps clockwise so the belly is below.
Path thinkSweatDropPath() => Path()
  ..moveTo(0, -88)
  ..cubicTo(22, -30, 54, -8, 54, 32)
  ..arcToPoint(const Offset(-54, 32), radius: const Radius.circular(54), clockwise: true)
  ..cubicTo(-54, -8, -22, -30, 0, -88)
  ..close();

/// Draws the classroom Teacher B used by the lesson WebView.
void paintTeacherB(Canvas canvas, TeacherBPose pose, {double x = 544, double top = 110, double k = 0.302}) {
  canvas.save();
  canvas.translate(x + pose.hipX * 0.8, top + pose.crouch);
  canvas.scale(k, k);
  canvas.translate(-_mx, -58);
  final tilt = pose.bend * 0.8 + pose.headTilt * 0.30;
  canvas.translate(_mx, 2300);
  canvas.rotate(tilt);
  canvas.translate(-_mx, -2300);

  var armR = List<double>.from(pose.armR);
  if (pose.mood == 'wave') {
    armR = [armR[0], armR[1] - 0.30 * _clamp(armR[1]), armR.length > 2 ? armR[2] : 0];
  }
  const sx = 205.0;
  const sy = 1400.0;
  _arm(canvas, sx, sy, -1, pose.armL, pose.handL);
  _arm(canvas, _mx * 2 - sx, sy, 1, armR, pose.handR);

  _part(canvas, _body, _sk, () {
    _fill(canvas, _bodyS, _sk2);
    _strokePath(canvas, _hi1, 30, _sk3);
    _strokePath(canvas, _hi2, 28, _sk3);
  });
  canvas.save();
  canvas.translate(610, 340);
  canvas.translate(-610, -340);
  _part(canvas, _stem, const Color(0xFF8B4F24), () {
    _fill(canvas, _stemS, const Color(0xFF7A4219));
    _strokePath(canvas, _stemH, 24, const Color(0xFFA8683A));
  });
  canvas.restore();

  _fill(canvas, _shirtPath, _shirt);
  canvas.save();
  canvas.clipPath(_shirtPath);
  _fill(canvas, _shirtS, _shirt2);
  _flower(canvas, 415, 1640, 120);
  _flower(canvas, 921, 1726, 120, 0.1);
  _flower(canvas, 800, 2160, 116, 0.3);
  _flower(canvas, 250, 2180, 116);
  _strokePath(canvas, _placket, _th);
  for (final y in [1552.0, 1782.0, 2012.0]) {
    _ellipse(canvas, 668, y, 37, 37, _ink);
    _ellipse(canvas, 668, y, 27, 27, Colors.white);
  }
  canvas.drawPath(_strap, _stroke(124, _ink, cap: StrokeCap.butt));
  canvas.drawPath(_strap, _stroke(90, const Color(0xFF8B4F24), cap: StrokeCap.butt));
  canvas.restore();
  _strokePath(canvas, _sideL);
  _strokePath(canvas, _sideR);

  _sleeve(canvas, sx, sy, -1, pose.armL);
  _sleeve(canvas, _mx * 2 - sx, sy, 1, armR);
  for (final side in [1.0, -1.0]) {
    canvas.save();
    canvas.translate(_mx + 2, 0);
    canvas.scale(side, 1);
    canvas.translate(-_mx - 2, 0);
    _fill(canvas, _collar, _shirt);
    _strokePath(canvas, _collarLine);
    canvas.restore();
  }

  canvas.save();
  canvas.translate(_mx + pose.lookX * 16, 900 + pose.lookY * 12);
  canvas.rotate(pose.headTilt * 0.12);
  canvas.translate(-_mx, -900);
  for (final side in [-1.0, 1.0]) {
    canvas.drawLine(
      Offset(_mx + side * 318, 846),
      Offset(_mx + side * 424, 868),
      _stroke(40, _fr),
    );
  }
  canvas.restore();

  canvas.save();
  canvas.translate(_mx + pose.lookX * 16, 900 + pose.lookY * 12);
  canvas.rotate(pose.headTilt * 0.12);
  canvas.translate(-_mx, -900);
  _face(canvas, pose);
  canvas.restore();
  canvas.restore();
}

void paintLessonMarks(Canvas canvas, String mood, double age, double time) {
  if (mood == 'ask' || mood == 'think') {
    for (final mark in [
      [318.0, 250.0, 92.0, 0.0, -0.22],
      [272.0, 346.0, 62.0, 0.14, -0.4],
    ]) {
      if (age < 0.1 + mark[3]) continue;
      final q = _back((age - 0.1 - mark[3]) / 0.25);
      final text = TextPainter(
        text: TextSpan(
          text: '?',
          style: TextStyle(
            fontFamily: 'LilitaOne',
            fontSize: mark[2],
            color: const Color(0xFF2F8FD0),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(mark[0], mark[1] + 5 * math.sin(time * 4 + mark[0]));
      canvas.rotate(mark[4]);
      canvas.scale(q, q);
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      canvas.restore();
    }
  }
  final word = switch (mood) {
    'yay' => ('YAY!', 206.0, 318.0, -0.16, Colors.white, const Color(0xFFF0604A)),
    'thumb' => ('NICE!', 206.0, 318.0, -0.12, const Color(0xFFFFE27A), const Color(0xFF2A4C9A)),
    _ => null,
  };
  if (word == null || age < 0.06) return;
  final k = _back((age - 0.06) / 0.22);
  final out = 1 - _ss((age - 1.7) / 0.3);
  if (out <= 0) return;
  final text = TextPainter(
    text: TextSpan(
      text: word.$1,
      style: TextStyle(fontFamily: 'LilitaOne', fontSize: 88, color: word.$5.withValues(alpha: out)),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  canvas.save();
  canvas.translate(word.$2, word.$3);
  canvas.rotate(word.$4);
  canvas.scale(k, k);
  text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
  canvas.restore();
}