import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'cast_outfits.dart';
import 'cast_people.dart';
import 'film_gfx.dart';

class CastPose {
  CastPose({
    this.dx = 0,
    this.crouch = 0,
    this.hipX = 0,
    this.hipR = 0,
    this.bend = 0,
    this.headTilt = 0,
    this.nod = 0,
    this.hair = 0,
    this.air = 0,
    List<double>? armL,
    List<double>? armR,
    List<double>? footL,
    List<double>? footR,
    this.handL = 'open',
    this.handR = 'open',
    this.look = const [0, 0],
    this.eyes = 'open',
    this.mouth = 0,
    this.smile = 'smile',
    this.brows = 1,
    this.blush = 0,
    this.noShadow = false,
    this.jig = 0,
    this.glint = 0,
    this.sign = 0,
    this.signText = '10',
    this.pack = true,
  })  : armL = armL ?? const [.24, -.12, 0],
        armR = armR ?? const [.24, -.12, 0],
        footL = footL ?? const [0, 0, 0],
        footR = footR ?? const [0, 0, 0];

  double dx, crouch, hipX, hipR, bend, headTilt, nod, hair, air;
  List<double> armL, armR, footL, footR, look;
  String handL, handR, eyes, smile;
  double mouth, brows, blush, jig, glint;
  bool noShadow;

  /// Copy only: 0 = arms down, 1 = a wooden sign held up at the chest.
  double sign;
  String signText;

  /// Max only: his backpack.
  bool pack;
}

class _Cast {
  const _Cast(this.g, this.cx, this.hipY, this.hipGap, this.shX, this.shY,
      this.shGap, this.ankH, this.ankGap, this.arm, this.skin, this.skinD);
  final double g, cx, hipY, hipGap, shX, shY, shGap, ankH, ankGap;
  final List<double> arm;
  final Color skin, skinD;
  double get reach {
    final d =
        math.sqrt(math.pow(ankH - hipY, 2) + math.pow(g - ankH - hipY, 2));
    return d;
  }
}

const _cast = <String, _Cast>{
  'nina': _Cast(940, 1122, 700, 38, 1124, 516, 50, 50, 54, [78, 72, 38, 34, 23],
      Color(0xFFF0A871), Color(0xFFDB8E58)),
  'may': _Cast(925, 428, 690, 38, 438, 499, 63, 42, 54, [72, 66, 42, 36, 22],
      Color(0xFFFFCFAA), Color(0xFFF6B08C)),
  'minnie': _Cast(925, 428, 690, 38, 438, 499, 63, 42, 54, [72, 66, 42, 36, 22],
      Color(0xFFFDB67C), Color(0xFFFBA365)),
  'john': _Cast(940, 1122, 700, 38, 1118, 512, 69, 50, 54, [80, 72, 46, 42, 24],
      Color(0xFFFFCCA3), Color(0xFFF3A67C)),
  'bogie': _Cast(940, 1122, 700, 38, 1118, 512, 69, 50, 54,
      [80, 72, 46, 42, 24], Color(0xFFFDB880), Color(0xFFF9A268)),
  'max': _Cast(940, 1122, 700, 38, 1118, 512, 69, 50, 54, [80, 72, 46, 42, 24],
      Color(0xFFFDB880), Color(0xFFF9A268)),
  'torto': _Cast(940, 1122, 700, 38, 1118, 514, 74, 50, 54,
      [80, 72, 46, 42, 24], Color(0xFFFDB880), Color(0xFFF9A268)),
  'copy': _Cast(540, 222, 458, 66, 222, 296, 128, 30, 84, [58, 46, 66, 54, 25],
      Color(0xFFBD7C40), Color(0xFFA5672F)),
};

const _heads = <String, List<num>>{
  'bogie': [6.7, -1, 1134, 467],
  'max': [6.7, -1, 1134, 467],
  'minnie': [6.15, 1, 434, 452],
  'nina': [6.7, 1, 1118, 467],
  'may': [6.15, -1, 434, 452],
  'john': [6.7, -1, 1134, 467],
  'torto': [6.7, -1, 1134, 467],
};

class CastLeg {
  CastLeg(this.hip, this.knee, this.ank, this.r);
  final List<double> hip, knee, ank;
  final double r;
}

class CastArm {
  CastArm(this.sh, this.el, this.wr, this.a, this.s);
  final List<double> sh, el, wr;
  final double a, s;
}

class CastJoints {
  CastJoints(this.bend, this.hipR, this.legs, this.arms, this.body);
  final double bend, hipR;
  final Map<String, CastLeg> legs;
  final Map<String, CastArm> arms;
  final List<double> Function(double x, double y) body;

  /// The garment the sleeves grow out of; no ink where they meet.
  Path? top;

  void addTop(Path panel) => top = Path()
    ..addPath(top ?? Path(), Offset.zero)
    ..addPath(panel, Offset.zero);
}

List<double> _rot(double x, double y, double a) =>
    [x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)];

List<double> _ik(
    List<double> h, List<double> f, double l1, double l2, double side) {
  final dx = f[0] - h[0], dy = f[1] - h[1];
  final raw = math.sqrt(dx * dx + dy * dy);
  final d = math.min(raw, (l1 + l2) * .9995);
  final a = (l1 * l1 - l2 * l2 + d * d) / (2 * d);
  final q = math.sqrt(math.max(0, l1 * l1 - a * a));
  final dist = raw == 0 ? 1.0 : raw;
  return [
    h[0] + dx / dist * a + dy / dist * q * side,
    h[1] + dy / dist * a - dx / dist * q * side
  ];
}

CastJoints _solve(_Cast c, CastPose o) {
  final h0 = [c.cx, c.hipY];
  final s0 = [c.shX, c.shY];
  final hip = [h0[0] + o.hipX, h0[1] + o.crouch - o.air];
  final rc = o.hipR + o.bend;
  final v = _rot(s0[0] - h0[0], s0[1] - h0[1], o.hipR + o.bend * .5);
  final shoulder = [hip[0] + v[0], hip[1] + v[1]];
  List<double> pel(double x, double y) {
    final q = _rot(x - h0[0], y - h0[1], o.hipR);
    return [hip[0] + q[0], hip[1] + q[1]];
  }

  List<double> che(double x, double y) {
    final q = _rot(x - s0[0], y - s0[1], rc);
    return [shoulder[0] + q[0], shoulder[1] + q[1]];
  }

  List<double> body(double x, double y) {
    var k = filmClamp((h0[1] - y) / (h0[1] - s0[1]));
    k = k * k * (3 - 2 * k);
    final a = pel(x, y), b = che(x, y);
    return [filmLerp(a[0], b[0], k), filmLerp(a[1], b[1], k)];
  }

  final span = math.sqrt(
      math.pow(c.ankGap - c.hipGap, 2) + math.pow(c.g - c.ankH - c.hipY, 2));
  final l1 = span * .507, l2 = span * .4945;
  final legs = <String, CastLeg>{};
  final arms = <String, CastArm>{};
  for (final side in [
    ['L', -1.0],
    ['R', 1.0],
  ]) {
    final key = side[0] as String;
    final s = side[1] as double;
    final foot = key == 'L' ? o.footL : o.footR;
    final ank = [
      c.cx + s * (c.ankGap + foot[0]),
      c.g - c.ankH - foot[1] - o.air
    ];
    final hipJ = pel(c.cx + s * c.hipGap, c.hipY);
    legs[key] = CastLeg(hipJ, _ik(hipJ, ank, l1, l2, s), ank, foot[2] * s);
    final arm = key == 'L' ? o.armL : o.armR;
    final sh = che(c.shX + s * c.shGap, c.shY);
    final a1 = arm[0] * s + rc;
    final a2 = a1 + arm[1] * s;
    final a3 = a2 + arm[2] * s;
    final up = 1 + .34 * filmClamp((arm[0] - 1.4) / .8);
    final len1 = c.arm[0] * up, len2 = c.arm[1] * up;
    final el = [sh[0] + math.sin(a1) * len1, sh[1] + math.cos(a1) * len1];
    final wr = [el[0] + math.sin(a2) * len2, el[1] + math.cos(a2) * len2];
    arms[key] = CastArm(sh, el, wr, a3, s);
  }
  return CastJoints(o.bend, o.hipR, legs, arms, body);
}

void drawTube(
  FilmGfx g,
  List<double> a,
  List<double> b,
  double w0,
  double w1,
  Color color, {
  bool capStart = true,
  bool capEnd = true,
}) {
  final dx = b[0] - a[0], dy = b[1] - a[1];
  final len = math.sqrt(dx * dx + dy * dy);
  final nx = len == 0 ? 0.0 : -dy / len, ny = len == 0 ? 1.0 : dx / len;
  g.beginPath();
  g.moveTo(a[0] + nx * w0 / 2, a[1] + ny * w0 / 2);
  g.lineTo(b[0] + nx * w1 / 2, b[1] + ny * w1 / 2);
  g.lineTo(b[0] - nx * w1 / 2, b[1] - ny * w1 / 2);
  g.lineTo(a[0] - nx * w0 / 2, a[1] - ny * w0 / 2);
  g.closePath();
  g.fillStyle = color;
  g.fill();
  if (capStart) {
    g.beginPath();
    g.ellipse(a[0], a[1], w0 / 2, w0 / 2, 0, 0, filmTau);
    g.fill();
  }
  if (capEnd) {
    g.beginPath();
    g.ellipse(b[0], b[1], w1 / 2, w1 / 2, 0, 0, filmTau);
    g.fill();
  }
}

// ---------- limbs: one tube along shoulder-elbow-wrist with a soft elbow ----------
class _Chain {
  _Chain(this.p, this.s);
  final List<List<double>> p;
  final List<double> s;

  /// Point and direction at k (0..1 along the length).
  List<double> at(double k) {
    var i = 1;
    while (i < s.length - 1 && s[i] < k) {
      i++;
    }
    final span = s[i] - s[i - 1];
    final u = filmClamp((k - s[i - 1]) / (span == 0 ? 1 : span));
    final a = p[i - 1], b = p[i];
    return [
      filmLerp(a[0], b[0], u),
      filmLerp(a[1], b[1], u),
      math.atan2(b[1] - a[1], b[0] - a[0]),
    ];
  }
}

_Chain _chain(List<double> a, List<double> b, List<double> c, [double r = .4]) {
  final p = <List<double>>[a];
  final ca = [filmLerp(b[0], a[0], r), filmLerp(b[1], a[1], r)];
  final cc = [filmLerp(b[0], c[0], r), filmLerp(b[1], c[1], r)];
  for (var i = 1; i < 6; i++) {
    p.add([filmLerp(a[0], ca[0], i / 6), filmLerp(a[1], ca[1], i / 6)]);
  }
  for (var i = 0; i <= 10; i++) {
    final u = i / 10, v = 1 - u;
    p.add([
      v * v * ca[0] + 2 * u * v * b[0] + u * u * cc[0],
      v * v * ca[1] + 2 * u * v * b[1] + u * u * cc[1],
    ]);
  }
  for (var i = 1; i <= 6; i++) {
    p.add([filmLerp(cc[0], c[0], i / 6), filmLerp(cc[1], c[1], i / 6)]);
  }
  var len = 0.0;
  final s = <double>[0];
  for (var i = 1; i < p.length; i++) {
    len += math.sqrt(math.pow(p[i][0] - p[i - 1][0], 2) +
        math.pow(p[i][1] - p[i - 1][1], 2));
    s.add(len);
  }
  return _Chain(p, [for (final v in s) len == 0 ? 0 : v / len]);
}

/// A leg as one shape with a soft knee, from [k0] to [k1] of its length.
Path legShape(CastLeg leg, double top, double bot,
        {double k0 = 0, double k1 = 1}) =>
    _chainShape(_chain(leg.hip, leg.knee, leg.ank),
        (k) => filmLerp(top, bot, (k - k0) / (k1 - k0)),
        k0: k0, k1: k1, capStart: k0 == 0);

Path _chainShape(_Chain ch, double Function(double k) w,
    {double k0 = 0, double k1 = 1, bool capStart = true, bool capEnd = false}) {
  const n = 26;
  final l = <List<double>>[], r = <List<double>>[];
  for (var i = 0; i <= n; i++) {
    final k = filmLerp(k0, k1, i / n), h = w(k) / 2, q = ch.at(k);
    l.add([q[0] - math.sin(q[2]) * h, q[1] + math.cos(q[2]) * h]);
    r.add([q[0] + math.sin(q[2]) * h, q[1] - math.cos(q[2]) * h]);
  }
  // One outline for tube and round ends, so the ink never rings the joints.
  var shape = Path()..moveTo(l[0][0], l[0][1]);
  for (final v in l.skip(1)) {
    shape.lineTo(v[0], v[1]);
  }
  for (final v in r.reversed) {
    shape.lineTo(v[0], v[1]);
  }
  shape.close();
  // Sampled quads can fold on a tight bend; union with itself cleans that up.
  shape = Path.combine(PathOperation.union, shape, Path());
  for (final (on, k) in [(capStart, k0), (capEnd, k1)]) {
    if (!on) continue;
    final q = ch.at(k);
    shape = Path.combine(
        PathOperation.union,
        shape,
        Path()
          ..addOval(
              Rect.fromCircle(center: Offset(q[0], q[1]), radius: w(k) / 2)));
  }
  return shape;
}

void _armDraw(
  FilmGfx g,
  CastArm arm,
  Color skin,
  Color? sleeve,
  double sleeveLen, {
  String hand = 'open',
  double upper = 42,
  double wrist = 34,
  double handR = 22,
  Path? top,
}) {
  final ch = _chain(arm.sh, arm.el, arm.wr);
  final start = sleeve != null ? math.min(sleeveLen, 1.0) * .6 : 0.0;
  final bare = _chainShape(ch, (k) => filmLerp(upper, wrist, k),
      k0: start, capStart: sleeve == null, capEnd: true);
  ink(g, () {
    g.fillStyle = skin;
    g.fill(bare);
  });
  if (hand == 'open') {
    openHand(g, arm, skin, handR);
  } else {
    ink(g, () {
      g.fillStyle = skin;
      g.fill(Path()
        ..addOval(Rect.fromCenter(
            center: Offset(arm.wr[0], arm.wr[1] + handR * .4),
            width: handR * 2,
            height: handR * 2.3)));
    });
  }
  // The arm runs into the hand: no ring at the wrist.
  g.fillStyle = skin;
  g.fill(bare);
  if (sleeve == null) return;
  final along = sleeveLen <= 1 ? sleeveLen : 1.0;
  final cloth = _chainShape(
      ch, (k) => filmLerp(upper + 8, upper + 16, k / along),
      k1: along);
  ink(g, () {
    g.fillStyle = sleeve;
    g.fill(cloth);
  });
  if (top == null) return;
  // The shoulder is part of the shirt: wipe the sleeve's ink off its front.
  g.save();
  g.clip(top);
  g.fillStyle = sleeve;
  g.fill(Path()
    ..addOval(Rect.fromCircle(
        center: Offset(arm.sh[0], arm.sh[1]), radius: (upper + 8) / 2 + 6)));
  g.restore();
}

void _head(FilmGfx g, double t, CastPose o, CastJoints j, String name) {
  final h = _heads[name]!;
  final at = j.body(h[2].toDouble(), h[3].toDouble());
  g.save();
  g.translate(at[0], at[1] + o.nod);
  g.rotate(j.bend * .55 + o.headTilt);
  g.scaleBy((h[0] * h[1]).toDouble(), h[0].toDouble());
  g.translate(-1, 63.5);
  paintCastHead(
      g,
      t,
      {
        'look': o.look,
        'eyes': o.eyes,
        'mouth': o.mouth,
        'smile': o.smile,
        'brows': o.brows,
        'blush': o.blush,
      },
      name);
  if (name == 'may') paintMayFlower(g);
  if (name == 'minnie') {
    void star(double x, double y, double r) {
      g.beginPath();
      for (var i = 0; i < 10; i++) {
        final a = -math.pi / 2 - .2 + i * math.pi / 5;
        final q = i.isOdd ? r * .5 : r;
        if (i == 0) {
          g.moveTo(x + math.cos(a) * q, y + math.sin(a) * q);
        } else {
          g.lineTo(x + math.cos(a) * q, y + math.sin(a) * q);
        }
      }
      g.closePath();
    }

    g.lineJoin = 'round';
    ink(g, () {
      star(-4.25, -90.36, 4.5);
      g.fillStyle = const Color(0xFFFFCB2E);
      g.strokeStyle = const Color(0xFFFFCB2E);
      g.lineWidth = 1.3;
      g.fill();
      g.stroke();
    }, 3);
    star(-4.6, -90.86, 2.6);
    g.fillStyle = const Color(0xFFFFE27A);
    g.fill();
  }
  g.restore();
}

void _friend(
    FilmGfx g, double t, CastPose o, _Cast c, CastJoints j, String name) {
  if (name == 'minnie' || name == 'may' || name == 'nina') {
    final h = _heads[name]!;
    final at = j.body(h[2].toDouble(), h[3].toDouble());
    g.save();
    g.translate(at[0], at[1] + o.nod);
    g.rotate(j.bend * .55 + o.headTilt);
    g.scaleBy((h[0] * h[1]).toDouble(), h[0].toDouble());
    g.translate(-1, 63.5);
    if (name == 'nina') paintPony(g, o.hair);
    if (name == 'may') paintBun(g, o.hair);
    if (name == 'minnie') paintHairBack(g);
    g.restore();
  }
  final neck = j.body(c.shX, c.shY - 20);
  g.fillStyle = c.skinD;
  g.fillRect(neck[0] - 18, neck[1], 36, 28);
  drawFriendOutfit(g, name, t, o, j, j.body, c.skin);
  final sleeve = switch (name) {
    'nina' => null, // bare arms, no cuff
    'minnie' => const Color(0xFF8DB9F5),
    'may' => const Color(0xFFFFF3E2),
    'john' => const Color(0xFF33507F),
    'max' => const Color(0xFF3F74CC),
    'torto' => const Color(0xFF6B7344),
    _ => const Color(0xFFFFF8F3),
  };
  final sleeveLen = switch (name) {
    'minnie' => .58,
    'may' => .9,
    'john' => .7,
    'max' => .9,
    'bogie' => .44,
    'torto' => .76,
    _ => .55,
  };
  for (final key in ['L', 'R']) {
    final hand = key == 'L' ? o.handL : o.handR;
    _armDraw(
      g,
      j.arms[key]!,
      c.skin,
      sleeve,
      sleeveLen,
      hand: hand,
      upper: c.arm[2] + (sleeve == null ? 8 : 0),
      wrist: c.arm[3] + (sleeve == null ? 4 : 0),
      handR: c.arm[4],
      top: j.top,
    );
  }
  _head(g, t, o, j, name);
  if (name == 'john') {
    for (final side in [-1.0, 1.0]) {
      final ear = j.body(1125 + side * 47, 486);
      g.save();
      g.translate(ear[0], ear[1]);
      g.rotate(j.bend + side * .16);
      g.scaleBy(side, 1);
      ink(g, () {
        g.fillStyle = const Color(0xFF2F2C36);
        g.beginPath();
        g.ellipse(-3, 0, 22, 31, 0, 0, filmTau);
        g.fill();
      });
      g.fillStyle = const Color(0xFFC9CBD8);
      g.beginPath();
      g.ellipse(7, 0, 18, 27, 0, 0, filmTau);
      g.fill();
      g.fillStyle = const Color(0xFFE9EAF2);
      g.beginPath();
      g.ellipse(9, 0, 10, 17, 0, 0, filmTau);
      g.fill();
      g.restore();
    }
  }
}

void _copy(FilmGfx g, double t, CastPose o, _Cast c, CastJoints j,
    {required bool daisy}) {
  drawCopyBody(g, j, j.body, daisy: daisy, jig: o.jig);
  final shirt = daisy ? const Color(0xFF86B548) : const Color(0xFF93BD52);
  final k = o.sign;
  // With a sign, both hands grip its edges, so the arms go on after the head.
  final signAt = j.body(222, filmLerp(470, 372, filmClamp(k)));
  final tilt = -.06 * k;
  final arms = <String, CastArm>{
    for (final key in ['L', 'R'])
      key: k <= 0
          ? j.arms[key]!
          : () {
              final a = j.arms[key]!, s = a.s;
              final w = _rot(s * 98, 14, tilt);
              final reach = filmClamp(k * 1.5);
              final target = [
                filmLerp(a.wr[0], signAt[0] + w[0], reach),
                filmLerp(a.wr[1], signAt[1] + w[1], reach),
              ];
              return CastArm(a.sh, _ik(a.sh, target, 62, 58, -s), target,
                  filmLerp(a.a, -s * .9, k), s);
            }(),
  };
  void drawArms() {
    for (final key in ['L', 'R']) {
      _armDraw(
        g,
        arms[key]!,
        const Color(0xFF6B4633),
        shirt,
        .5,
        hand: 'mitt',
        upper: c.arm[2],
        wrist: c.arm[3],
        handR: c.arm[4],
        top: j.top,
      );
    }
  }

  if (k <= 0) drawArms();
  if (daisy) drawCopyCollar(g, j.body, o.jig);
  final hp = j.body(222, 268);
  g.save();
  g.translate(hp[0], hp[1] + o.nod);
  g.rotate(j.bend * .6 + o.headTilt);
  g.scaleBy(1.1, .98);
  g.translate(-222, -268);
  ink(g, () {
    g.fillStyle = const Color(0xFFA96C33);
    g.beginPath();
    g.ellipse(146, 74, 27, 23, -.5, 0, filmTau);
    g.fill();
    g.beginPath();
    g.ellipse(298, 74, 27, 23, .5, 0, filmTau);
    g.fill();
  });
  ink(
      g,
      () => splineFill(
          g,
          const [
            [222, 50],
            [172, 56],
            [132, 82],
            [112, 128],
            [98, 184],
            [100, 232],
            [130, 264],
            [176, 278],
            [222, 281],
            [268, 278],
            [314, 264],
            [344, 232],
            [346, 184],
            [332, 128],
            [312, 82],
            [272, 56],
          ],
          '#BD7C40'));
  // shade down the right cheek, a shine on the crown, and pink cheeks (as in the demo)
  final skull = peoplePath(const [
    [222, 50],
    [172, 56],
    [132, 82],
    [112, 128],
    [98, 184],
    [100, 232],
    [130, 264],
    [176, 278],
    [222, 281],
    [268, 278],
    [314, 264],
    [344, 232],
    [346, 184],
    [332, 128],
    [312, 82],
    [272, 56],
  ]);
  g.save();
  g.clip(skull);
  g.fillStyle = const Color(0xFFA8692F);
  g.fill(peoplePath(const [
    [322, 120],
    [326, 190],
    [312, 240],
    [250, 272],
    [150, 268],
    [90, 240],
    [90, 300],
    [360, 300],
    [370, 120],
  ]));
  g.beginPath();
  g.moveTo(150, 84);
  g.quadraticCurveTo(176, 66, 214, 62);
  g.lineWidth = 7;
  g.lineCap = 'round';
  g.strokeStyle = const Color(0xFFD59A5C);
  g.stroke();
  g.restore();
  for (final x in const [128.0, 316.0]) {
    g.fillStyle = const Color.fromRGBO(240, 120, 80, .38);
    g.beginPath();
    g.ellipse(x, 190, 21, 12, 0, 0, filmTau);
    g.fill();
  }
  splineFill(
      g,
      const [
        [222, 134],
        [180, 142],
        [162, 180],
        [156, 222],
        [172, 252],
        [222, 262],
        [272, 252],
        [288, 222],
        [282, 180],
        [264, 142],
      ],
      '#CF9457');
  ink(
      g,
      () => splineFill(
          g,
          const [
            [222, 148],
            [190, 152],
            [178, 168],
            [188, 188],
            [222, 197],
            [256, 188],
            [266, 168],
            [254, 152],
          ],
          '#6B4633'));
  g.beginPath();
  g.moveTo(196, 160);
  g.quadraticCurveTo(212, 154, 232, 155);
  g.lineWidth = 5;
  g.lineCap = 'round';
  g.strokeStyle = const Color(0xFF93674F);
  g.stroke();
  g.fillStyle = const Color(0xFF3D261B);
  g.beginPath();
  g.ellipse(206, 173, 6.5, 8.5, .3, 0, filmTau);
  g.fill();
  g.beginPath();
  g.ellipse(238, 173, 6.5, 8.5, -.3, 0, filmTau);
  g.fill();
  g.lineWidth = 5;
  g.lineCap = 'round';
  g.strokeStyle = const Color(0xFF6B4633);
  g.beginPath();
  g.moveTo(222, 197);
  g.lineTo(222, 216);
  g.moveTo(194, 219);
  g.quadraticCurveTo(210, 231, 222, 216);
  g.quadraticCurveTo(234, 231, 250, 219);
  g.stroke();
  if (o.mouth > .05) {
    final h = 8 + o.mouth * 24;
    final m = Path()
      ..moveTo(203, 224)
      ..quadraticBezierTo(213, 226, 222, 220)
      ..quadraticBezierTo(231, 226, 241, 224)
      ..quadraticBezierTo(238, 224 + h * .8, 222, 226 + h)
      ..quadraticBezierTo(206, 224 + h * .8, 203, 224)
      ..close();
    g.fillStyle = const Color(0xFF6A2B2B);
    g.fill(m);
    g.save();
    g.clip(m);
    g.fillStyle = const Color(0xFFF4736B);
    g.beginPath();
    g.ellipse(222, 228 + h, 13, h * .5, 0, 0, filmTau);
    g.fill();
    g.restore();
    g.lineWidth = 4;
    g.strokeStyle = const Color(0xFF6B4633);
    g.stroke(m);
  }
  Path lensPath(double side) {
    final q = [
      [222 + side * 12, 94.0],
      [222 + side * 90, 90.0],
      [222 + side * 93, 102.0],
      [222 + side * 90, 134.0],
      [222 + side * 72, 146.0],
      [222 + side * 38, 146.0],
      [222 + side * 20, 134.0],
    ];
    // Each corner rounded with radius ~11, like the demo's canvas arcTo.
    final lens = Path();
    for (var i = 0; i < 7; i++) {
      final p = q[(i + 6) % 7], c = q[i], n = q[(i + 1) % 7];
      List<double> toward(List<double> o) {
        final dx = o[0] - c[0], dy = o[1] - c[1];
        final len = math.sqrt(dx * dx + dy * dy);
        final d = math.min(11.0, len / 2);
        return [c[0] + dx / len * d, c[1] + dy / len * d];
      }

      final a = toward(p), b = toward(n);
      if (i == 0) {
        lens.moveTo(a[0], a[1]);
      } else {
        lens.lineTo(a[0], a[1]);
      }
      lens.quadraticBezierTo(c[0], c[1], b[0], b[1]);
    }
    return lens..close();
  }

  for (final side in [-1.0, 1.0]) {
    final lens = lensPath(side);
    g.fillStyle = const Color(0xFF1C191B);
    g.fill(lens);
    g.lineWidth = 6;
    g.strokeStyle = const Color(0xFF1C191B);
    g.stroke(lens);
    g.save();
    g.clip(lens);
    g.fillStyle = const Color(0xFF37363F);
    g.beginPath();
    g.moveTo(222 + side * 58 - 14, 86);
    g.lineTo(222 + side * 58 + 8, 86);
    g.lineTo(222 + side * 58 - 20, 150);
    g.lineTo(222 + side * 58 - 42, 150);
    g.closePath();
    g.fill();
    if (o.glint > 0 && o.glint < 1) {
      final x = filmLerp(100, 390, o.glint);
      g.fillStyle = const Color(0xE6FFFFFF);
      g.beginPath();
      g.moveTo(x, 86);
      g.lineTo(x + 26, 86);
      g.lineTo(x - 4, 150);
      g.lineTo(x - 30, 150);
      g.closePath();
      g.fill();
    }
    g.restore();
    g.lineWidth = 10;
    g.lineCap = 'round';
    g.strokeStyle = const Color(0xFF1C191B);
    g.beginPath();
    g.moveTo(222 + side * 88, 97);
    g.lineTo(222 + side * 103, 104);
    g.stroke();
  }
  g.lineWidth = 10;
  g.strokeStyle = const Color(0xFF1C191B);
  g.beginPath();
  g.moveTo(205, 99);
  g.lineTo(239, 99);
  g.stroke();
  if (o.glint > 0 && o.glint < 1) {
    final r = 34 * math.sin(o.glint * math.pi);
    g.save();
    g.translate(316, 92);
    g.rotate(o.glint * 1.2);
    g.fillStyle = const Color(0xFFFFFFFF);
    g.beginPath();
    for (var i = 0; i < 8; i++) {
      final q = i.isOdd ? r * .2 : r;
      final a = i * math.pi / 4;
      g.lineTo(math.cos(a) * q, math.sin(a) * q);
    }
    g.fill();
    g.restore();
  }
  g.restore();
  if (k > 0) {
    drawArms();
    _copySign(g, signAt, tilt, k, o.signText);
    for (final key in ['L', 'R']) {
      final a = arms[key]!;
      for (final d in [-11.0, 0.0, 11.0]) {
        g.lineWidth = 11;
        g.lineCap = 'round';
        g.strokeStyle = const Color(0xFF6B4633);
        g.beginPath();
        g.moveTo(a.wr[0], a.wr[1] + d);
        g.lineTo(a.wr[0] - a.s * 17, a.wr[1] + d);
        g.stroke();
      }
    }
  }
}

void _copySign(FilmGfx g, List<double> at, double tilt, double k, String text) {
  final grow = math.min(1.0, .3 + k * .7);
  g.save();
  g.translate(at[0], at[1]);
  g.rotate(tilt);
  g.scaleBy(grow, grow);
  ink(g, () {
    g.beginPath();
    g.roundRect(-100, -58, 200, 120, 9);
    g.fillStyle = const Color(0xFFC99F6B);
    g.fill();
  });
  g.beginPath();
  g.roundRect(-100, -60, 200, 114, 9);
  g.fillStyle = const Color(0xFFF6DDB8);
  g.fill();
  g.fillStyle = const Color(0xFFC08A3E);
  for (final p in const [
    [-88.0, -49.0],
    [88.0, -49.0],
    [-88.0, 43.0],
    [88.0, 43.0]
  ]) {
    g.beginPath();
    g.ellipse(p[0], p[1], 4, 4, 0, 0, filmTau);
    g.fill();
  }
  g.fillStyle = const Color(0xFF4A2C1E);
  g.fillText(text, 0, 0, family: 'Mitr', size: 76, weight: FontWeight.w600);
  g.restore();
}

/// Draws one celebration friend, or Copy when [name] is `copy`.
void paintPuppet(
  FilmGfx g,
  String name,
  double t,
  CastPose pose,
  double x,
  double gy,
  double k, {
  bool daisyCopy = false,
}) {
  final c = _cast[name]!;
  final j = _solve(c, pose);
  g.save();
  g.translate(x + pose.dx * k, gy);
  g.scaleBy(k, k);
  g.translate(-c.cx, -c.g);
  if (!pose.noShadow) {
    g.fillStyle = const Color(0x4D5F4669);
    g.beginPath();
    g.ellipse(c.cx, c.g - 2, 110, 15, 0, 0, filmTau);
    g.fill();
  }
  if (name == 'copy') {
    _copy(g, t, pose, c, j, daisy: daisyCopy);
  } else {
    _friend(g, t, pose, c, j, name);
  }
  g.restore();
}

/// Where a hand is on screen (for things held up in it), like the demo's handAt.
List<double> castHandAt(
    String name, CastPose pose, double x, double gy, double k, String key,
    [double d = 58]) {
  final c = _cast[name]!;
  final a = _solve(c, pose).arms[key]!;
  return [
    x + pose.dx * k + (a.wr[0] + math.sin(a.a) * d - c.cx) * k,
    gy + (a.wr[1] + math.cos(a.a) * d - c.g) * k,
  ];
}
