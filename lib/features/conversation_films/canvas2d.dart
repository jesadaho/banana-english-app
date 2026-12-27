import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

// The part of the browser's Canvas 2D (and of JavaScript) that the scenes in
// art/ use. Those files are ported by tool/conversation_films/port.mjs and call
// everything here by its canvas name, so a drawing comes out as in the demo.

// ─── JavaScript values ──────────────────────────────────────────────────

bool tr(dynamic v) {
  if (v is bool) return v;
  if (v == null) return false;
  if (v is num) return v != 0 && !v.isNaN;
  if (v is String) return v.isNotEmpty;
  return true;
}

num b2n(bool v) => v ? 1 : 0;
dynamic or(dynamic a, dynamic Function() b) => tr(a) ? a : b();
dynamic and(dynamic a, dynamic Function() b) => tr(a) ? b() : a;
dynamic seq(List<dynamic> v) => v.last;

/// Text the way JavaScript joins it: a list becomes "1,2".
String s$(dynamic v) => v is List ? v.map(s$).join(',') : '$v';

dynamic gi(dynamic a, dynamic i) {
  if (a is List) {
    final n = (i as num).toInt();
    return n >= 0 && n < a.length ? a[n] : null;
  }
  return a is Map && i is num ? a['$i'] : a[i];
}

dynamic si(dynamic a, dynamic i, dynamic v) {
  if (a is List) {
    final n = (i as num).toInt();
    while (a.length <= n) {
      a.add(null);
    }
    return a[n] = v;
  }
  return a is Map && i is num ? a['$i'] = v : a[i] = v;
}

int len(dynamic v) => (v?.length ?? 0) as int;
Iterable<dynamic> it(dynamic v) => v is String ? v.split('') : v as Iterable;
List<dynamic> keysOf(dynamic v) => (v as Map).keys.toList();
List<dynamic> entriesOf(dynamic v) => [
      for (final e in (v as Map).entries) <dynamic>[e.key, e.value]
    ];
Map<String, dynamic> mp(dynamic v) => v == null
    ? <String, dynamic>{}
    : v is Map<String, dynamic>
        ? v
        : Map<String, dynamic>.from(v as Map);
Map<String, dynamic> omit(dynamic v, List<String> keys) =>
    {...mp(v)}..removeWhere((k, _) => keys.contains(k));
dynamic assign(List<dynamic> v) {
  for (final o in v.skip(1)) {
    if (o != null) (v.first as Map).addAll(o as Map);
  }
  return v.first;
}

Map<String, dynamic> withSelf(Map<String, dynamic> Function(dynamic) make) {
  final self = <String, dynamic>{};
  self.addAll(make(self));
  return self;
}

List<dynamic> restOf(List<dynamic> v) {
  final out = [...v];
  while (out.isNotEmpty && out.last == null) {
    out.removeLast();
  }
  return out;
}

Function wrap(dynamic f) => ([dynamic a, dynamic b]) => f(a);
List<dynamic> mapL(dynamic v, Function f) {
  final l = it(v).toList();
  return <dynamic>[for (var i = 0; i < l.length; i++) f(l[i], i)];
}

List<dynamic> flatMapL(dynamic v, Function f) => flatL(mapL(v, f));

dynamic forEachL(dynamic v, Function f) {
  mapL(v, f);
}

bool someL(dynamic v, Function f) => mapL(v, f).any(tr);
bool everyL(dynamic v, Function f) => mapL(v, f).every(tr);
dynamic findL(dynamic v, Function f) {
  for (final x in it(v)) {
    if (tr(f(x, 0))) return x;
  }
  return null;
}

List<dynamic> filterL(dynamic v, Function f) => <dynamic>[
      for (final x in it(v))
        if (tr(f(x, 0))) x
    ];
dynamic sortL(dynamic v, Function f) =>
    v..sort((dynamic a, dynamic b) => (f(a, b) as num).sign.toInt());
dynamic reduceL(dynamic v, Function f, [dynamic start]) {
  var a = start;
  var i = 0;
  for (final x in it(v)) {
    a = i == 0 && start == null ? x : f(a, x, i);
    i++;
  }
  return a;
}

dynamic pushL(dynamic v, List<dynamic> x) => (v as List).addAll(x);
List<dynamic> sliceL(dynamic v, [dynamic a, dynamic b]) {
  final l = v as List, n = l.length;
  int at(dynamic i, int d) =>
      i == null ? d : ((i as num) < 0 ? n + i.toInt() : i.toInt()).clamp(0, n);
  final from = at(a, 0), to = at(b, n);
  return to <= from ? <dynamic>[] : <dynamic>[...l.sublist(from, to)];
}

dynamic reverseL(dynamic v) {
  final l = v as List, r = l.reversed.toList();
  l.setAll(0, r);
  return l;
}

String joinL(dynamic v, [dynamic sep]) => it(v).map(s$).join('${sep ?? ','}');
List<dynamic> concatL(dynamic v, [dynamic a]) => <dynamic>[...v, ...a];
int indexOfL(dynamic v, dynamic x) => (v as List).indexOf(x);
List<dynamic> flatL(dynamic v) => <dynamic>[
      for (final x in v as List) ...(x is List ? x : [x])
    ];
String fixed(dynamic v, dynamic n) =>
    (v as num).toDouble().toStringAsFixed(n as int);

const mpi = math.pi;
double msin(dynamic a) => math.sin(a as num);
double mcos(dynamic a) => math.cos(a as num);
double matan2(dynamic a, dynamic b) => math.atan2(a as num, b as num);
double msqrt(dynamic a) => math.sqrt(a as num);
double mexp(dynamic a) => math.exp(a as num);
num mabs(dynamic a) => (a as num).abs();
num mfloor(dynamic a) => (a as num).floor();
num mceil(dynamic a) => (a as num).ceil();
num mround(dynamic a) => ((a as num) + .5).floor();
num msign(dynamic a) => (a as num).sign;
num mmin(dynamic a, dynamic b) => (a as num) < (b as num) ? a : b;
num mmax(dynamic a, dynamic b) => (a as num) > (b as num) ? a : b;
num mminAll(List<dynamic> v) => v.reduce(mmin) as num;
num mmaxAll(List<dynamic> v) => v.reduce(mmax) as num;
num mpow(dynamic a, dynamic b) => math.pow(a as num, b as num);
num jmod(dynamic a, dynamic b) => (a as num).remainder(b as num);
double mhypot(dynamic a, dynamic b) =>
    math.sqrt((a as num) * a + (b as num) * b);

double _d(dynamic v) => (v as num).toDouble();

// ─── Matrix ─────────────────────────────────────────────────────────────

/// a b c d e f, as in the browser. Methods return a new matrix.
class DOMMatrix {
  DOMMatrix([dynamic v])
      : m = v == null
            ? const [1, 0, 0, 1, 0, 0]
            : [for (final x in v as List) _d(x)];

  final List<double> m;

  dynamic operator [](String k) => m['abcdef'.indexOf(k)];

  DOMMatrix times(List<double> n) => DOMMatrix(<double>[
        m[0] * n[0] + m[2] * n[1],
        m[1] * n[0] + m[3] * n[1],
        m[0] * n[2] + m[2] * n[3],
        m[1] * n[2] + m[3] * n[3],
        m[0] * n[4] + m[2] * n[5] + m[4],
        m[1] * n[4] + m[3] * n[5] + m[5],
      ]);

  DOMMatrix translate(dynamic x, dynamic y) =>
      times([1, 0, 0, 1, _d(x), _d(y)]);
  DOMMatrix scale(dynamic x, [dynamic y]) =>
      times([_d(x), 0, 0, _d(y ?? x), 0, 0]);
  DOMMatrix rotate(dynamic degrees) => turn(_d(degrees) * math.pi / 180);
  DOMMatrix turn(double a) =>
      times([math.cos(a), math.sin(a), -math.sin(a), math.cos(a), 0, 0]);
  DOMPoint transformPoint(dynamic p) => DOMPoint(
        m[0] * p['x'] + m[2] * p['y'] + m[4],
        m[1] * p['x'] + m[3] * p['y'] + m[5],
      );

  double get det => m[0] * m[3] - m[1] * m[2];

  DOMMatrix? inverse() {
    final k = det;
    if (k.abs() < 1e-12) return null;
    return DOMMatrix(<double>[
      m[3] / k,
      -m[1] / k,
      -m[2] / k,
      m[0] / k,
      (m[2] * m[5] - m[3] * m[4]) / k,
      (m[1] * m[4] - m[0] * m[5]) / k,
    ]);
  }

  Float64List get storage => Float64List.fromList(
      [m[0], m[1], 0, 0, m[2], m[3], 0, 0, 0, 0, 1, 0, m[4], m[5], 0, 1]);
}

class DOMPoint {
  DOMPoint(this.x, this.y);
  final dynamic x, y;
  dynamic operator [](String k) => k == 'x' ? x : y;
}

// ─── Paths ──────────────────────────────────────────────────────────────

class Path2D {
  Path2D([dynamic from]) : p = ui.Path() {
    if (from is Path2D) {
      p.addPath(from.p, ui.Offset.zero);
      _open = from._open;
      _x = from._x;
      _y = from._y;
    }
  }
  Path2D.of(this.p);

  final ui.Path p;
  bool _open = false;
  double _x = 0, _y = 0;

  dynamic moveTo(dynamic x, dynamic y) {
    _open = true;
    p.moveTo(_x = _d(x), _y = _d(y));
  }

  dynamic lineTo(dynamic x, dynamic y) {
    if (!_open) return moveTo(x, y);
    p.lineTo(_x = _d(x), _y = _d(y));
  }

  dynamic quadraticCurveTo(dynamic a, dynamic b, dynamic x, dynamic y) {
    if (!_open) moveTo(a, b);
    p.quadraticBezierTo(_d(a), _d(b), _x = _d(x), _y = _d(y));
  }

  dynamic bezierCurveTo(
      dynamic a, dynamic b, dynamic c, dynamic d, dynamic x, dynamic y) {
    if (!_open) moveTo(a, b);
    p.cubicTo(_d(a), _d(b), _d(c), _d(d), _x = _d(x), _y = _d(y));
  }

  dynamic closePath() => p.close();

  dynamic rect(dynamic x, dynamic y, dynamic w, dynamic h) {
    p.addRect(_rect(x, y, w, h));
  }

  dynamic roundRect(dynamic x, dynamic y, dynamic w, dynamic h, dynamic r) {
    final box = _rect(x, y, w, h);
    final k = math.min(_d(r is List ? r.first : r), box.shortestSide / 2);
    p.addRRect(ui.RRect.fromRectAndRadius(box, ui.Radius.circular(k)));
  }

  dynamic arc(dynamic x, dynamic y, dynamic r, dynamic a0, dynamic a1,
          [dynamic ccw]) =>
      ellipse(x, y, r, r, 0, a0, a1, ccw);

  dynamic ellipse(dynamic x, dynamic y, dynamic rx, dynamic ry, dynamic rot,
      dynamic a0, dynamic a1,
      [dynamic ccw]) {
    final box = ui.Rect.fromCenter(
        center: ui.Offset.zero, width: _d(rx) * 2, height: _d(ry) * 2);
    final m = DOMMatrix().translate(x, y).turn(_d(rot));
    var sweep = _d(a1) - _d(a0);
    if (sweep.abs() >= math.pi * 2 - 1e-6) {
      p.addPath((ui.Path()..addOval(box)).transform(m.storage), ui.Offset.zero);
      return;
    }
    if (tr(ccw)) {
      if (sweep > 0) sweep -= math.pi * 2;
    } else if (sweep < 0) {
      sweep += math.pi * 2;
    }
    final arc = (ui.Path()..addArc(box, _d(a0), sweep)).transform(m.storage);
    if (_open) {
      p.extendWithPath(arc, ui.Offset.zero);
    } else {
      p.addPath(arc, ui.Offset.zero);
    }
    _open = true;
    final end = m.transformPoint(DOMPoint(
        _d(rx) * math.cos(_d(a0) + sweep), _d(ry) * math.sin(_d(a0) + sweep)));
    _x = _d(end.x);
    _y = _d(end.y);
  }

  dynamic arcTo(dynamic x1, dynamic y1, dynamic x2, dynamic y2, dynamic r) {
    final cx = _d(x1), cy = _d(y1);
    if (!_open) return moveTo(x1, y1);
    final ax = _x - cx, ay = _y - cy, bx = _d(x2) - cx, by = _d(y2) - cy;
    final la = math.sqrt(ax * ax + ay * ay), lb = math.sqrt(bx * bx + by * by);
    if (la < 1e-6 || lb < 1e-6) return lineTo(x1, y1);
    final cosA = ((ax * bx + ay * by) / (la * lb)).clamp(-1.0, 1.0);
    final half = math.acos(cosA) / 2, cross = ax * by - ay * bx;
    if (cross.abs() < 1e-9) return lineTo(x1, y1);
    final d = _d(r) / math.tan(half);
    lineTo(cx + ax / la * d, cy + ay / la * d);
    _x = cx + bx / lb * d;
    _y = cy + by / lb * d;
    p.arcToPoint(ui.Offset(_x, _y),
        radius: ui.Radius.circular(_d(r)), clockwise: cross < 0);
  }

  dynamic addPath(dynamic o, [dynamic m]) {
    final q = (o as Path2D).p;
    p.addPath(
        m == null ? q : q.transform((m as DOMMatrix).storage), ui.Offset.zero);
  }
}

ui.Rect _rect(dynamic x, dynamic y, dynamic w, dynamic h) => ui.Rect.fromPoints(
    ui.Offset(_d(x), _d(y)), ui.Offset(_d(x) + _d(w), _d(y) + _d(h)));

final _paths = <String, Path2D>{};

/// A path written out in the scene: parsed once.
Path2D svgPath(String d) => _paths[d] ??= svgPathDyn(d);

final _token = RegExp(r'([MmLlHhVvCcQqTtSsAaZz])|(-?\d*\.?\d+(?:e[-+]?\d+)?)');

Path2D svgPathDyn(dynamic from) {
  if (from is Path2D) return Path2D(from);
  final out = ui.Path();
  final t = _token.allMatches(from as String).toList();
  var i = 0;
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0, qx = 0.0, qy = 0.0;
  var cmd = '', last = '';
  double n() => double.parse(t[i++][0]!);
  while (i < t.length) {
    if (t[i][1] != null) cmd = t[i++][1]!;
    final up = cmd.toUpperCase();
    final rel = up != cmd;
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    switch (up) {
      case 'M':
        x = ox + n();
        y = oy + n();
        out.moveTo(sx = x, sy = y);
        cmd = rel ? 'l' : 'L';
      case 'L':
        x = ox + n();
        y = oy + n();
        out.lineTo(x, y);
      case 'H':
        out.lineTo(x = ox + n(), y);
      case 'V':
        out.lineTo(x, y = oy + n());
      case 'C':
        final a = ox + n(), b = oy + n();
        qx = ox + n();
        qy = oy + n();
        x = ox + n();
        y = oy + n();
        out.cubicTo(a, b, qx, qy, x, y);
      case 'S':
        final a = last == 'C' || last == 'S' ? 2 * x - qx : x;
        final b = last == 'C' || last == 'S' ? 2 * y - qy : y;
        qx = ox + n();
        qy = oy + n();
        x = ox + n();
        y = oy + n();
        out.cubicTo(a, b, qx, qy, x, y);
      case 'Q':
        qx = ox + n();
        qy = oy + n();
        x = ox + n();
        y = oy + n();
        out.quadraticBezierTo(qx, qy, x, y);
      case 'T':
        qx = last == 'Q' || last == 'T' ? 2 * x - qx : x;
        qy = last == 'Q' || last == 'T' ? 2 * y - qy : y;
        x = ox + n();
        y = oy + n();
        out.quadraticBezierTo(qx, qy, x, y);
      case 'A':
        final rx = n(), ry = n(), rot = n(), large = n() != 0, sweep = n() != 0;
        x = ox + n();
        y = oy + n();
        out.arcToPoint(ui.Offset(x, y),
            radius: ui.Radius.elliptical(rx, ry),
            rotation: rot,
            largeArc: large,
            clockwise: sweep);
      case 'Z':
        out.close();
        x = sx;
        y = sy;
      default:
        throw FormatException('Path: $from');
    }
    last = up;
  }
  return Path2D.of(out);
}

// ─── Colours and gradients ──────────────────────────────────────────────

final _colors = <String, ui.Color>{};

ui.Color _color(String raw) {
  final known = _colors[raw];
  if (known != null) return known;
  if (_colors.length > 3000) _colors.clear();
  return _colors[raw] = _parseColor(raw);
}

ui.Color _parseColor(String c) {
  if (c.startsWith('#')) {
    var h = c.substring(1);
    if (h.length == 3) h = h.split('').map((x) => '$x$x').join();
    return ui.Color(0xFF000000 | int.parse(h.substring(0, 6), radix: 16));
  }
  final p = c
      .substring(c.indexOf('(') + 1, c.length - 1)
      .split(',')
      .map((x) => double.parse(x.trim()))
      .toList();
  return ui.Color.fromRGBO(p[0].round(), p[1].round(), p[2].round(),
      p.length > 3 ? p[3].clamp(0.0, 1.0) : 1);
}

class _Gradient {
  _Gradient(this.make);
  final ui.Gradient Function(List<ui.Color>, List<double>) make;
  final _stops = <(double, ui.Color)>[];
  ui.Gradient? _shader;
  dynamic addColorStop(dynamic at, dynamic color) {
    _stops.add((_d(at), _color(color as String)));
    _shader = null;
  }

  ui.Gradient get shader => _shader ??=
      make([for (final s in _stops) s.$2], [for (final s in _stops) s.$1]);
}

// ─── Ink: the outline round a whole drawing ─────────────────────────────

double _inkScale = 1;
bool _soft = false;
final _tones = <String, String>{};

dynamic setSoft(dynamic v) => _soft = v as bool;
dynamic inkScale(dynamic v) => _inkScale = _d(v);

/// The outline colour of a filled shape: its own colour, darker and warmer.
String tone(dynamic raw) => raw is! String || !RegExp(r'^#\w{6}').hasMatch(raw)
    ? '#5A3A28'
    : _tones[raw] ??= () {
        final c = _color(raw);
        final r = (c.r * 255).round(),
            g = (c.g * 255).round(),
            b = (c.b * 255).round();
        if (r > 225 && g > 215 && b > 200) return '#6B4A38';
        if (r > 200 && g > 150 && b < 110) return '#95580F';
        return 'rgb(${(r * .5 + 8).round()},${(g * .47).round()},${(b * .48 + 4).round()})';
      }();

/// Draws [fn] twice: first as thick dark strokes, then normally on top, so only
/// the outside of the whole drawing keeps its line.
dynamic ink(dynamic g, dynamic fn, [dynamic w, dynamic col]) {
  final c = g as FilmCanvas;
  if (c._inking) return fn();
  c
    .._inking = true
    .._inkWidth = _d(w ?? 4.2)
    .._inkColor = col as String?;
  c._s.clips = 0;
  try {
    fn();
  } finally {
    c._inking = false;
  }
  return fn();
}

dynamic minor(dynamic g, dynamic fn, [dynamic w]) =>
    _soft ? fn() : ink(g, fn, w);

/// How far cards at the top move down, in scene units, to clear a notch.
double _top = 0;
double filmTop() => _top;
void setFilmTop(double v) => _top = v;

// ─── The canvas ─────────────────────────────────────────────────────────

class _State {
  double alpha = 1, lineWidth = 1;
  ui.BlendMode blend = ui.BlendMode.srcOver;
  dynamic fill = '#000000', stroke = '#000000';
  String cap = 'butt', join = 'miter', align = 'left', baseline = 'alphabetic';
  String font = '400 10px Mitr';
  double blur = 0;
  List<double> dash = const [];
  DOMMatrix m = DOMMatrix();
  int clips = 0;

  _State copy() => _State()
    ..alpha = alpha
    ..lineWidth = lineWidth
    ..blend = blend
    ..fill = fill
    ..stroke = stroke
    ..cap = cap
    ..join = join
    ..align = align
    ..baseline = baseline
    ..font = font
    ..blur = blur
    ..dash = dash
    ..m = m
    ..clips = clips;
}

class FilmCanvas extends Path2D {
  FilmCanvas(this._target);

  ui.Canvas? _target;
  final _stack = <_State>[_State()];
  Path2D _path = Path2D();
  bool _inking = false;
  double _inkWidth = 4.2;
  String? _inkColor;

  _State get _s => _stack.last;
  ui.Canvas get _c => _target!;

  dynamic get canvas => this;

  // styles
  dynamic get fillStyle => _s.fill;
  set fillStyle(dynamic v) => _s.fill = v;
  dynamic get strokeStyle => _s.stroke;
  set strokeStyle(dynamic v) => _s.stroke = v;
  dynamic get lineWidth => _s.lineWidth;
  set lineWidth(dynamic v) {
    if (_d(v) > 0) _s.lineWidth = _d(v);
  }

  dynamic get lineCap => _s.cap;
  set lineCap(dynamic v) => _s.cap = v as String;
  dynamic get lineJoin => _s.join;
  set lineJoin(dynamic v) => _s.join = v as String;
  dynamic get globalAlpha => _s.alpha;
  set globalAlpha(dynamic v) {
    if (_d(v) >= 0 && _d(v) <= 1) _s.alpha = _d(v);
  }

  dynamic get textAlign => _s.align;
  set textAlign(dynamic v) => _s.align = v as String;
  dynamic get textBaseline => _s.baseline;
  set textBaseline(dynamic v) => _s.baseline = v as String;
  dynamic get font => _s.font;
  set font(dynamic v) => _s.font = v as String;
  dynamic get imageSmoothingQuality => 'high';
  set imageSmoothingQuality(dynamic v) {}
  dynamic get filter => 'none';
  set filter(dynamic v) => _s.blur = v == 'none'
      ? 0
      : double.parse(RegExp(r'[\d.]+').firstMatch(v as String)![0]!);
  dynamic get globalCompositeOperation => _s.blend;
  set globalCompositeOperation(dynamic v) => _s.blend = switch (v) {
        'source-over' => ui.BlendMode.srcOver,
        'source-atop' => ui.BlendMode.srcATop,
        'source-in' => ui.BlendMode.srcIn,
        'destination-out' => ui.BlendMode.dstOut,
        'copy' => ui.BlendMode.src,
        'screen' => ui.BlendMode.screen,
        'multiply' => ui.BlendMode.multiply,
        'lighter' => ui.BlendMode.plus,
        _ => throw ArgumentError('globalCompositeOperation $v'),
      };

  // state and transform
  dynamic save() {
    _stack.add(_s.copy());
    _target?.save();
  }

  dynamic restore() {
    if (_stack.length < 2) return;
    _stack.removeLast();
    _target?.restore();
  }

  void _by(List<double> n) {
    _s.m = _s.m.times(n);
    _target?.transform(DOMMatrix(n).storage);
  }

  dynamic translate(dynamic x, dynamic y) => _by([1, 0, 0, 1, _d(x), _d(y)]);
  dynamic scale(dynamic x, [dynamic y]) => _by([_d(x), 0, 0, _d(y ?? x), 0, 0]);
  dynamic rotate(dynamic a) {
    final c = math.cos(_d(a)), s = math.sin(_d(a));
    _by([c, s, -s, c, 0, 0]);
  }

  dynamic transform(
          dynamic a, dynamic b, dynamic c, dynamic d, dynamic e, dynamic f) =>
      _by([_d(a), _d(b), _d(c), _d(d), _d(e), _d(f)]);
  dynamic setTransform(
      dynamic a, dynamic b, dynamic c, dynamic d, dynamic e, dynamic f) {
    final want = DOMMatrix(<dynamic>[a, b, c, d, e, f]);
    final back = _s.m.inverse();
    if (back != null) _target?.transform(back.times(want.m).storage);
    _s.m = want;
  }

  dynamic getTransform() => _s.m;

  double get _scale {
    final k = math.sqrt(_s.m.det.abs());
    return k == 0 ? 1 : k;
  }

  // the current path
  dynamic beginPath() => _path = Path2D();
  @override
  dynamic moveTo(dynamic x, dynamic y) => _path.moveTo(x, y);
  @override
  dynamic lineTo(dynamic x, dynamic y) => _path.lineTo(x, y);
  @override
  dynamic quadraticCurveTo(dynamic a, dynamic b, dynamic x, dynamic y) =>
      _path.quadraticCurveTo(a, b, x, y);
  @override
  dynamic bezierCurveTo(
          dynamic a, dynamic b, dynamic c, dynamic d, dynamic x, dynamic y) =>
      _path.bezierCurveTo(a, b, c, d, x, y);
  @override
  dynamic closePath() => _path.closePath();
  @override
  dynamic rect(dynamic x, dynamic y, dynamic w, dynamic h) =>
      _path.rect(x, y, w, h);
  @override
  dynamic roundRect(dynamic x, dynamic y, dynamic w, dynamic h, dynamic r) =>
      _path.roundRect(x, y, w, h, r);
  @override
  dynamic ellipse(dynamic x, dynamic y, dynamic rx, dynamic ry, dynamic rot,
          dynamic a0, dynamic a1,
          [dynamic ccw]) =>
      _path.ellipse(x, y, rx, ry, rot, a0, a1, ccw);
  @override
  dynamic arc(dynamic x, dynamic y, dynamic r, dynamic a0, dynamic a1,
          [dynamic ccw]) =>
      _path.ellipse(x, y, r, r, 0, a0, a1, ccw);
  @override
  dynamic arcTo(dynamic x1, dynamic y1, dynamic x2, dynamic y2, dynamic r) =>
      _path.arcTo(x1, y1, x2, y2, r);

  // drawing
  ui.Paint _paint(dynamic style) {
    final p = ui.Paint()..blendMode = _s.blend;
    if (style is _Gradient) {
      p
        ..shader = style.shader
        ..color = ui.Color.fromRGBO(255, 255, 255, _s.alpha);
    } else {
      final c = _color(style as String);
      p.color = c.withValues(alpha: c.a * _s.alpha);
    }
    return p;
  }

  ui.Paint _pen(dynamic style, double width) => _paint(style)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeMiterLimit = 10
    ..strokeCap = switch (_s.cap) {
      'round' => ui.StrokeCap.round,
      'square' => ui.StrokeCap.square,
      _ => ui.StrokeCap.butt,
    }
    ..strokeJoin = switch (_s.join) {
      'round' => ui.StrokeJoin.round,
      'bevel' => ui.StrokeJoin.bevel,
      _ => ui.StrokeJoin.miter,
    };

  /// The browser blurs in canvas pixels, whatever the scale.
  void _blurred(void Function() draw) {
    if (_s.blur <= 0) return draw();
    final k = _s.blur / _scale;
    _c.saveLayer(
        null,
        ui.Paint()
          ..imageFilter = ui.ImageFilter.blur(
              sigmaX: k, sigmaY: k, tileMode: ui.TileMode.decal));
    draw();
    _c.restore();
  }

  void _inkLine(ui.Path p, double base) {
    if (_s.clips > 0) return;
    final style = base > 0 ? _s.stroke : _s.fill;
    if (_s.fill is String && (_s.fill as String).contains('rgba(0,0,0,0)')) {
      return;
    }
    final color = _inkColor ?? (_soft ? tone(style) : '#2B2420');
    final keep = _s.alpha;
    _s.alpha = 1;
    final pen = _pen(color, base + 2 * _inkWidth * _inkScale / _scale)
      ..strokeJoin = ui.StrokeJoin.round;
    if (base == 0) pen.strokeCap = ui.StrokeCap.round;
    _s.alpha = keep;
    _c.drawPath(p, pen);
  }

  dynamic fill([dynamic a, dynamic rule]) {
    final p = (a is Path2D ? a : _path).p;
    if (_inking) return _inkLine(p, 0);
    final odd = a == 'evenodd' || rule == 'evenodd';
    p.fillType = odd ? ui.PathFillType.evenOdd : ui.PathFillType.nonZero;
    _blurred(() => _c.drawPath(p, _paint(_s.fill)));
  }

  dynamic stroke([dynamic a]) {
    var p = (a is Path2D ? a : _path).p;
    if (_inking) return _inkLine(p, _s.lineWidth);
    if (_s.dash.isNotEmpty) p = _dashed(p, _s.dash);
    _blurred(() => _c.drawPath(p, _pen(_s.stroke, _s.lineWidth)));
  }

  static ui.Path _dashed(ui.Path p, List<double> dash) {
    final out = ui.Path();
    for (final m in p.computeMetrics()) {
      var at = 0.0;
      for (var i = 0; at < m.length; i++) {
        final n = dash[i % dash.length];
        if (i.isEven) out.addPath(m.extractPath(at, at + n), ui.Offset.zero);
        at += math.max(n, .1);
      }
    }
    return out;
  }

  dynamic setLineDash(dynamic v) =>
      _s.dash = [for (final x in v as List) _d(x)];

  dynamic clip([dynamic a, dynamic rule]) {
    final p = (a is Path2D ? a : _path).p;
    p.fillType = a == 'evenodd' || rule == 'evenodd'
        ? ui.PathFillType.evenOdd
        : ui.PathFillType.nonZero;
    _c.clipPath(p);
    _s.clips++;
  }

  dynamic fillRect(dynamic x, dynamic y, dynamic w, dynamic h) {
    final box = _rect(x, y, w, h);
    if (_inking) return _inkLine(ui.Path()..addRect(box), 0);
    _blurred(() => _c.drawRect(box, _paint(_s.fill)));
  }

  dynamic clearRect(dynamic x, dynamic y, dynamic w, dynamic h) {
    _c.drawRect(_rect(x, y, w, h), ui.Paint()..blendMode = ui.BlendMode.clear);
  }

  dynamic createLinearGradient(dynamic a, dynamic b, dynamic c, dynamic d) =>
      _Gradient((colors, stops) => ui.Gradient.linear(
          ui.Offset(_d(a), _d(b)), ui.Offset(_d(c), _d(d)), colors, stops));

  dynamic createRadialGradient(dynamic x0, dynamic y0, dynamic r0, dynamic x,
          dynamic y, dynamic r) =>
      _Gradient((colors, stops) {
        final from = _d(r0) / _d(r);
        return ui.Gradient.radial(ui.Offset(_d(x), _d(y)), _d(r), colors,
            [for (final s in stops) from + s * (1 - from)]);
      });

  // drawImage(image, x, y) / (image, x, y, w, h) / (image, from…, to…)
  dynamic drawImage(dynamic from, dynamic a, dynamic b,
      [dynamic c, dynamic d, dynamic e, dynamic f, dynamic g, dynamic h]) {
    final src = from as OffscreenFilmCanvas;
    final all = ui.Rect.fromLTWH(0, 0, src.width, src.height);
    final ui.Rect part, to;
    if (e != null) {
      part = _rect(a, b, c, d);
      to = _rect(e, f, g, h);
    } else {
      part = all;
      to = _rect(a, b, c ?? src.width, d ?? src.height);
    }
    final image = src.image;
    if (image == null) return;
    final r = src.ratio;
    final px = ui.Rect.fromLTWH(
        part.left * r, part.top * r, part.width * r, part.height * r);
    _blurred(() => _c.drawImageRect(
        image,
        px,
        to,
        ui.Paint()
          ..blendMode = _s.blend
          ..filterQuality = ui.FilterQuality.medium
          ..color = ui.Color.fromRGBO(0, 0, 0, _s.alpha)));
  }

  // text
  static final _fontParts = RegExp(r'(\d+) (\d+)px');
  double get _size => double.parse(_fontParts.firstMatch(_s.font)![2]!);
  TextPainter _text(String text, {bool outline = false}) {
    final f = _fontParts.firstMatch(_s.font)!;
    final fill = _s.fill;
    final color = fill is String ? _color(fill) : const ui.Color(0xFF000000);
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: _s.font.contains('Lilita') ? 'LilitaOne' : 'Mitr',
          fontSize: double.parse(f[2]!),
          fontWeight:
              int.parse(f[1]!) >= 600 ? ui.FontWeight.w600 : ui.FontWeight.w500,
          color: outline ? null : color.withValues(alpha: color.a * _s.alpha),
          foreground: outline ? _pen(_s.stroke, _s.lineWidth) : null,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
  }

  dynamic measureText(dynamic text) {
    final p = _text(text as String), w = p.width;
    p.dispose();
    return <String, dynamic>{'width': w};
  }

  dynamic fillText(dynamic text, dynamic x, dynamic y) =>
      _write(text as String, x, y, outline: false);

  dynamic strokeText(dynamic text, dynamic x, dynamic y) =>
      _write(text as String, x, y, outline: true);

  void _write(String text, dynamic x, dynamic y, {required bool outline}) {
    if (_inking) return;
    final p = _text(text, outline: outline);
    final line = p.computeLineMetrics().first;
    final left = switch (_s.align) {
      'center' => _d(x) - p.width / 2,
      'right' => _d(x) - p.width,
      _ => _d(x),
    };
    final base = _s.baseline == 'middle'
        // The browser centres the letters' own square, not the line.
        ? _d(y) +
            (line.ascent - line.descent) /
                2 *
                _size /
                (line.ascent + line.descent)
        : _d(y);
    p.paint(_c, ui.Offset(left, base - line.baseline));
    p.dispose();
  }
}

dynamic callM(dynamic o, dynamic name, List<dynamic> a) {
  final Function f = switch (name) {
    'moveTo' => o.moveTo,
    'lineTo' => o.lineTo,
    'quadraticCurveTo' => o.quadraticCurveTo,
    'bezierCurveTo' => o.bezierCurveTo,
    'translate' => o.translate,
    'arcTo' => o.arcTo,
    'ellipse' => o.ellipse,
    'arc' => o.arc,
    'scale' => o.scale,
    'transform' => o.transform,
    'rotate' => o.rotate,
    _ => throw ArgumentError('$name'),
  };
  return Function.apply(f, a);
}

/// Pixels per scene unit of the offscreen canvases. Set before the first frame.
double filmRaster = 1;

final _offscreen = <WeakReference<OffscreenFilmCanvas>>[];

/// Frees every offscreen picture. Only while no scene is on screen, and only
/// together with the pictures the scenes keep (see conversation_film.dart).
void releaseFilmCanvases() {
  for (final c in _offscreen) {
    c.target?._drop();
  }
  _offscreen.removeWhere((c) => c.target == null);
}

dynamic makeCanvas(dynamic w, dynamic h, [bool roundLines = false]) {
  final c = OffscreenFilmCanvas(_d(w), _d(h));
  if (roundLines) c.lineCap = c.lineJoin = 'round';
  _offscreen.add(WeakReference(c));
  return c;
}

/// A canvas that is drawn on, then used as a picture, over and over.
class OffscreenFilmCanvas extends FilmCanvas {
  OffscreenFilmCanvas(this.width, this.height) : super(null);

  final double width, height;
  dynamic operator [](String k) => k == 'width' ? width : height;
  double ratio = filmRaster;
  ui.PictureRecorder? _recorder;
  ui.Image? _image;

  void _drop() {
    _recorder?.endRecording().dispose();
    _recorder = null;
    _target = null;
    _image?.dispose();
    _image = null;
    ratio = filmRaster;
  }

  /// Empty, and with a new canvas's settings.
  void _reset() {
    _drop();
    _stack
      ..clear()
      ..add(_State());
  }

  @override
  ui.Canvas get _c {
    if (_target == null) {
      final recorder = _recorder = ui.PictureRecorder();
      final c = _target = ui.Canvas(recorder);
      c.scale(ratio);
      final before = _image;
      if (before != null) {
        c.save();
        c.scale(1 / ratio);
        c.drawImage(before, ui.Offset.zero, ui.Paint());
        c.restore();
      }
      // Put the open saves and the transform back on the new recording.
      for (var i = 0; i < _stack.length; i++) {
        final was = i == 0 ? DOMMatrix() : _stack[i - 1].m;
        final back = was.inverse();
        if (i > 0) c.save();
        if (back != null) c.transform(back.times(_stack[i].m.m).storage);
      }
    }
    return _target!;
  }

  /// Everything drawn so far.
  ui.Image? get image {
    final recorder = _recorder;
    if (recorder != null) {
      final picture = recorder.endRecording();
      final next =
          picture.toImageSync((width * ratio).ceil(), (height * ratio).ceil());
      picture.dispose();
      _image?.dispose();
      _image = next;
      _recorder = null;
      _target = null;
    }
    return _image;
  }

  @override
  dynamic clearRect(dynamic x, dynamic y, dynamic w, dynamic h) {
    if (_stack.length == 1 && _d(w) >= width && _d(h) >= height) {
      _drop();
      return;
    }
    super.clearRect(x, y, w, h);
  }

  @override
  dynamic drawImage(dynamic from, dynamic a, dynamic b,
      [dynamic c, dynamic d, dynamic e, dynamic f, dynamic g, dynamic h]) {
    if (_s.blend != ui.BlendMode.src) {
      return super.drawImage(from, a, b, c, d, e, f, g, h);
    }
    // 'copy' replaces the whole canvas.
    (from as OffscreenFilmCanvas).image;
    _drop();
    _s.blend = ui.BlendMode.srcOver;
    super.drawImage(from, a, b, c, d, e, f, g, h);
    _s.blend = ui.BlendMode.src;
  }
}

// ─── The light over a finished figure (light.js) ────────────────────────

const _litPad = 72.0;
OffscreenFilmCanvas? _litFigure;

/// light.js `lit`, with the same steps and numbers, but composited in layers:
/// the demo's way needs six full-size pictures a frame, this needs one.
dynamic filmLit(dynamic g, dynamic fn, dynamic options) {
  final o = mp(options), out = g as FilmCanvas;
  final z = _d(o['z'] ?? 1), dir = _d(o['dir'] ?? 1);
  final r = _d(o['r'] ?? 5), s = _d(o['s'] ?? 20);
  final a = _litFigure ??=
      makeCanvas(1080 + 2 * _litPad, 1920 + 2 * _litPad) as OffscreenFilmCanvas;
  a._reset();
  final m = (out.getTransform() as DOMMatrix).m;
  a.setTransform(m[0], m[1], m[2], m[3], m[4] + _litPad, m[5] + _litPad);
  fn(a);
  final figure = a.image;
  if (figure == null) return;

  final c = out._c;
  final frame = ui.Rect.fromLTWH(-_litPad, -_litPad, a.width, a.height);
  void draw(double dx, double dy, [ui.BlendMode mode = ui.BlendMode.srcOver]) =>
      c.drawImageRect(
          figure,
          ui.Rect.fromLTWH(
              0, 0, figure.width.toDouble(), figure.height.toDouble()),
          frame.shift(ui.Offset(dx, dy)),
          ui.Paint()
            ..blendMode = mode
            ..filterQuality = ui.FilterQuality.medium);
  void edge(double dx, double dy, String color, double alpha, double i) {
    c.saveLayer(
        frame,
        ui.Paint()
          ..blendMode = ui.BlendMode.srcATop
          ..color = ui.Color.fromRGBO(0, 0, 0, alpha));
    draw(i * dir, i * .8);
    draw(dx, dy, ui.BlendMode.dstOut);
    c.drawRect(
        frame,
        ui.Paint()
          ..blendMode = ui.BlendMode.srcIn
          ..color = _color(color));
    c.restore();
  }

  out.save();
  out.setTransform(1, 0, 0, 1, 0, 0);
  c.saveLayer(frame, ui.Paint());
  draw(0, 0);
  edge(-s * z * dir, 0, (o['shade'] ?? '#6A3F86') as String, _d(o['sa'] ?? .2),
      0);
  edge((r * z + 5) * dir, (r * z + 5) * .8, (o['rim'] ?? '#FFE9B0') as String,
      _d(o['ra'] ?? .75), 5);
  if (o['wash'] != null) {
    c.drawRect(
        frame,
        ui.Paint()
          ..blendMode = ui.BlendMode.srcATop
          ..shader = (o['wash'](out) as _Gradient).shader);
  }
  c.restore();
  out.restore();
}
