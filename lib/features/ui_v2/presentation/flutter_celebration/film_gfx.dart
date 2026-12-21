import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

const filmTau = math.pi * 2;

double filmClamp(double v, [double a = 0, double b = 1]) =>
    math.max(a, math.min(b, v));

double filmLerp(double a, double b, double k) => a + (b - a) * k;

double filmSs(double k) {
  k = filmClamp(k);
  return k * k * (3 - 2 * k);
}

double filmRnd(num i, [num k = 1]) {
  final v = math.sin(i * 127.1 + k * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

// The original Perfect and moon films use the same seed for their scenery.
double filmSceneryRnd(int index) {
  final v = math.sin(index * 127.1 + 11.7) * 43758.5453;
  return v - v.floorToDouble();
}

Color filmColor(String raw, [double alpha = 1]) {
  final c = raw.trim();
  if (c.startsWith('#')) {
    final hex = c.substring(1);
    final v = int.parse(
        hex.length == 3 ? hex.split('').map((ch) => '$ch$ch').join() : hex,
        radix: 16);
    return Color(0xFF000000 | v).withValues(alpha: alpha);
  }
  final m = RegExp(r'rgba?\(([^)]+)\)').firstMatch(c);
  if (m != null) {
    final p = m.group(1)!.split(',').map((s) => s.trim()).toList();
    final a = p.length > 3 ? double.parse(p[3]) : 1.0;
    return Color.fromRGBO(
      double.parse(p[0]).round(),
      double.parse(p[1]).round(),
      double.parse(p[2]).round(),
      a * alpha,
    );
  }
  return const Color(0xFF000000).withValues(alpha: alpha);
}

class FilmStop {
  const FilmStop(this.t, this.color);
  final double t;
  final Color color;
}

class FilmGradient {
  FilmGradient.linear(this.x0, this.y0, this.x1, this.y1)
      : radial = false,
        r0 = 0,
        r1 = 0;
  FilmGradient.radial(this.x0, this.y0, this.r0, this.x1, this.y1, this.r1)
      : radial = true;

  final bool radial;
  final double x0, y0, x1, y1, r0, r1;
  final List<FilmStop> stops = [];

  void addColorStop(double t, String color) =>
      stops.add(FilmStop(t, filmColor(color)));

  Shader shader() {
    final colors = stops.map((s) => s.color).toList();
    final ts = stops.map((s) => s.t).toList();
    if (radial) {
      return ui.Gradient.radial(
        Offset(x1, y1),
        r1,
        colors,
        ts,
        TileMode.clamp,
        null,
        Offset(x0, y0),
        r0,
      );
    }
    return ui.Gradient.linear(Offset(x0, y0), Offset(x1, y1), colors, ts);
  }
}

class _GfxState {
  _GfxState();
  double alpha = 1;
  BlendMode blend = BlendMode.srcOver;
  Object? fill;
  Object? stroke;
  double lineWidth = 1;
  StrokeCap cap = StrokeCap.butt;
  StrokeJoin join = StrokeJoin.miter;
  double scale = 1;
  int clips = 0;
}

/// Canvas 2D subset used by the celebration films.
class FilmGfx {
  FilmGfx(this.canvas);

  final Canvas canvas;
  Path path = Path();
  final List<_GfxState> _stack = [_GfxState()];
  bool inking = false;

  _GfxState get _s => _stack.last;

  double get globalAlpha => _s.alpha;
  set globalAlpha(double v) => _s.alpha = v;

  set globalCompositeOperation(String v) {
    _s.blend = v == 'lighter'
        ? BlendMode.plus
        : v == 'source-atop'
            ? BlendMode.srcATop
            : BlendMode.srcOver;
  }

  set fillStyle(Object v) => _s.fill = v;
  Object get fillStyle => _s.fill ?? '#000000';
  set strokeStyle(Object v) => _s.stroke = v;
  Object get strokeStyle => _s.stroke ?? '#000000';
  double get lineWidth => _s.lineWidth;
  set lineWidth(double v) => _s.lineWidth = v;
  set lineCap(String v) => _s.cap = v == 'round'
      ? StrokeCap.round
      : v == 'square'
          ? StrokeCap.square
          : StrokeCap.butt;
  set lineJoin(String v) => _s.join = v == 'round'
      ? StrokeJoin.round
      : v == 'bevel'
          ? StrokeJoin.bevel
          : StrokeJoin.miter;

  double get scale => _s.scale;

  void save() {
    canvas.save();
    final n = _GfxState()
      ..alpha = _s.alpha
      ..blend = _s.blend
      ..fill = _s.fill
      ..stroke = _s.stroke
      ..lineWidth = _s.lineWidth
      ..cap = _s.cap
      ..join = _s.join
      ..scale = _s.scale
      ..clips = _s.clips;
    _stack.add(n);
  }

  void restore() {
    if (_stack.length < 2) return;
    canvas.restore();
    _stack.removeLast();
  }

  void translate(double x, double y) => canvas.translate(x, y);
  void rotate(double a) => canvas.rotate(a);
  void scaleBy(double x, [double? y]) {
    canvas.scale(x, y ?? x);
    _s.scale *= math.sqrt((x * (y ?? x)).abs());
  }

  void setTransformIdentity() {
    // Films reset the transform on an offscreen layer. The Flutter painter
    // starts each layer from identity, so callers save/restore instead.
  }

  void beginPath() => path = Path();
  void moveTo(double x, double y) => path.moveTo(x, y);
  void lineTo(double x, double y) => path.lineTo(x, y);
  void quadraticCurveTo(double x1, double y1, double x, double y) =>
      path.quadraticBezierTo(x1, y1, x, y);
  void bezierCurveTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x,
    double y,
  ) =>
      path.cubicTo(x1, y1, x2, y2, x, y);
  void closePath() => path.close();
  void rect(double x, double y, double w, double h) =>
      path.addRect(Rect.fromLTWH(x, y, w, h));
  void arc(double x, double y, double r, double a0, double a1,
      [bool ccw = false]) {
    var sweep = a1 - a0;
    if (ccw && sweep > 0) sweep -= filmTau;
    if (!ccw && sweep < 0) sweep += filmTau;
    path.arcTo(
        Rect.fromCircle(center: Offset(x, y), radius: r), a0, sweep, false);
  }

  void ellipse(double x, double y, double rx, double ry, double rot, double a0,
      double a1) {
    final p = Path()
      ..addOval(Rect.fromCenter(
        center: Offset.zero,
        width: rx * 2,
        height: ry * 2,
      ));
    final m = Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..rotateZ(rot);
    path.addPath(p.transform(m.storage), Offset.zero);
  }

  void arcTo(double x1, double y1, double x2, double y2, double r) {
    path.arcToPoint(Offset(x2, y2), radius: Radius.circular(r));
  }

  void roundRect(double x, double y, double w, double h, Object r) {
    final radius =
        r is List ? (r.first as num).toDouble() : (r as num).toDouble();
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, w, h),
      Radius.circular(radius),
    ));
  }

  Paint _paint(Object? style, PaintingStyle mode) {
    final paint = Paint()
      ..style = mode
      ..blendMode = _s.blend
      ..strokeWidth = _s.lineWidth
      ..strokeCap = _s.cap
      ..strokeJoin = _s.join
      ..isAntiAlias = true;
    if (style is FilmGradient) {
      paint.shader = style.shader();
      paint.color = Colors.white.withValues(alpha: _s.alpha);
    } else {
      final color = style is Color
          ? style
          : filmColor(style is String ? style : '#000000');
      paint.color = color.withValues(alpha: color.a * _s.alpha);
    }
    return paint;
  }

  void fill([Path? p]) {
    final target = p ?? path;
    if (inking) {
      _inkStroke(target, 0);
      return;
    }
    canvas.drawPath(target, _paint(_s.fill, PaintingStyle.fill));
  }

  void stroke([Path? p]) {
    final target = p ?? path;
    if (inking) {
      _inkStroke(target, _s.lineWidth);
      return;
    }
    canvas.drawPath(target, _paint(_s.stroke, PaintingStyle.stroke));
  }

  void _inkStroke(Path target, double base) {
    if (_s.clips > 0) return;
    final style = base > 0 ? _s.stroke : _s.fill;
    if (style is String && style.contains('rgba(0,0,0,0)')) return;
    final s = _s.scale == 0 ? 1.0 : _s.scale;
    final paint = _paint(inkTone(style), PaintingStyle.stroke)
      ..strokeWidth = base + 2 * inkWidth * inkScale / s
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = base > 0 ? _s.cap : StrokeCap.round
      ..color = inkTone(style).withValues(alpha: 1);
    canvas.drawPath(target, paint);
  }

  void fillRect(double x, double y, double w, double h) {
    if (inking) {
      _inkStroke(Path()..addRect(Rect.fromLTWH(x, y, w, h)), 0);
      return;
    }
    canvas.drawRect(
        Rect.fromLTWH(x, y, w, h), _paint(_s.fill, PaintingStyle.fill));
  }

  void clip([Path? p]) {
    canvas.clipPath(p ?? path);
    _s.clips++;
  }

  void clearRect(double x, double y, double w, double h) {
    canvas.drawRect(
      Rect.fromLTWH(x, y, w, h),
      Paint()..blendMode = BlendMode.clear,
    );
  }

  FilmGradient createLinearGradient(
          double x0, double y0, double x1, double y1) =>
      FilmGradient.linear(x0, y0, x1, y1);

  FilmGradient createRadialGradient(
    double x0,
    double y0,
    double r0,
    double x1,
    double y1,
    double r1,
  ) =>
      FilmGradient.radial(x0, y0, r0, x1, y1, r1);

  void fillText(String text, double x, double y,
      {String family = 'LilitaOne',
      double size = 40,
      FontWeight weight = FontWeight.w400,
      TextAlign align = TextAlign.center}) {
    if (inking) return;
    final color = _s.fill is Color
        ? _s.fill as Color
        : filmColor(_s.fill is String ? _s.fill as String : '#000000');
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: size,
          fontWeight: weight,
          color: color.withValues(alpha: color.a * _s.alpha),
          height: 1,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = align == TextAlign.center
        ? x - painter.width / 2
        : align == TextAlign.right
            ? x - painter.width
            : x;
    painter.paint(canvas, Offset(dx, y - painter.height / 2));
  }

  void strokeText(String text, double x, double y,
      {String family = 'LilitaOne', double size = 200}) {
    final color = _s.stroke is Color
        ? _s.stroke as Color
        : filmColor(_s.stroke is String ? _s.stroke as String : '#000000');
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: size,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _s.lineWidth
            ..strokeJoin = StrokeJoin.round
            ..color = color.withValues(alpha: color.a * _s.alpha),
          height: 1,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, Offset(x - painter.width / 2, y - painter.height / 2));
  }
}

double inkScale = 1;
double inkWidth = 4.2;
bool softInk = true;

Color inkTone(Object? style) {
  final c =
      style is Color ? style : filmColor(style is String ? style : '#5A3A28');
  if (!softInk) return const Color(0xFF2B2420);
  final r = (c.r * 255).round(),
      g = (c.g * 255).round(),
      b = (c.b * 255).round();
  if (r > 225 && g > 215 && b > 200) return const Color(0xFF6B4A38);
  if (r > 200 && g > 150 && b < 110) return const Color(0xFF95580F);
  return Color.fromRGBO(
    (r * .5 + 8).round(),
    (g * .5 * .94).round(),
    (b * .5 * .96 + 4).round(),
    1,
  );
}

void ink(FilmGfx g, void Function() fn, [double w = 4.2]) {
  if (g.inking) {
    fn();
    return;
  }
  final prev = inkWidth;
  inkWidth = w;
  g.inking = true;
  try {
    fn();
  } finally {
    g.inking = false;
    inkWidth = prev;
  }
  fn();
}

Path peoplePath(List<List<num>> pts) {
  final n = pts.length;
  List<num> at(int i) => pts[(i + n) % n];
  List<double> tangent(int i, int side) {
    final a = at(i - 1), b = at(i), c = at(i + 1);
    if (b.length > 2 && b[2] != 0) {
      return side > 0
          ? [(c[0] - b[0]) * .9, (c[1] - b[1]) * .9]
          : [(b[0] - a[0]) * .9, (b[1] - a[1]) * .9];
    }
    return [(c[0] - a[0]) / 2, (c[1] - a[1]) / 2];
  }

  final p = Path()..moveTo(pts[0][0].toDouble(), pts[0][1].toDouble());
  for (var i = 0; i < n; i++) {
    final a = at(i), b = at(i + 1), u = tangent(i, 1), v = tangent(i + 1, -1);
    p.cubicTo(
      a[0] + u[0] / 3,
      a[1] + u[1] / 3,
      b[0] - v[0] / 3,
      b[1] - v[1] / 3,
      b[0].toDouble(),
      b[1].toDouble(),
    );
  }
  p.close();
  return p;
}

void splineFill(FilmGfx g, List<List<num>> pts, String color) {
  final n = pts.length;
  List<num> q(int i) => pts[(i + n) % n];
  g.beginPath();
  g.moveTo(pts[0][0].toDouble(), pts[0][1].toDouble());
  for (var i = 0; i < n; i++) {
    final p0 = q(i - 1), p1 = q(i), p2 = q(i + 1), p3 = q(i + 2);
    g.bezierCurveTo(
      p1[0] + (p2[0] - p0[0]) / 6,
      p1[1] + (p2[1] - p0[1]) / 6,
      p2[0] - (p3[0] - p1[0]) / 6,
      p2[1] - (p3[1] - p1[1]) / 6,
      p2[0].toDouble(),
      p2[1].toDouble(),
    );
  }
  g.closePath();
  g.fillStyle = color;
  g.fill();
  g.lineWidth = .45;
  g.strokeStyle = color;
  g.lineJoin = 'round';
  g.stroke();
}
