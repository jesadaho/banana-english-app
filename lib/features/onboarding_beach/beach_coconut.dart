import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'beach_stage.dart';

enum CocoPhase { none, drop, hold, fly, wait, burst }

/// The coconut Teacher Bee throws at the learner. Caught, it bursts: its water
/// covers the screen, and runs down again over the chat.
class BeachCoco {
  BeachCoco._();
  static final instance = BeachCoco._();

  CocoPhase phase = CocoPhase.none;

  /// Seconds in this phase.
  double t = 0;

  void go(CocoPhase next) {
    phase = next;
    t = 0;
  }

  static const dropTime = .42, flyTime = .62;

  /// Where it waits to be caught, in the scene.
  static const spot = Offset(590, 1185);
  static const radius = 205.0;
}

class BeachCoconut extends StatefulWidget {
  const BeachCoconut({super.key, this.drain = true});

  /// A page that opens under the water lets it run off.
  final bool drain;

  @override
  State<BeachCoconut> createState() => _BeachCoconutState();
}

class _BeachCoconutState extends State<BeachCoconut>
    with SingleTickerProviderStateMixin {
  final _coco = BeachCoco.instance;
  final _tick = ValueNotifier(0);
  late final Ticker _ticker;
  late final _openedUnderWater = _coco.phase == CocoPhase.burst;
  Duration _last = Duration.zero;
  double _drain = -.12;

  @override
  void initState() {
    super.initState();
    _openedUnderWater;
    _ticker = createTicker((now) {
      final dt = math.min((now - _last).inMicroseconds / 1e6, .05);
      _last = now;
      if (_coco.phase == CocoPhase.none) return;
      _coco.t += dt;
      if (_openedUnderWater && widget.drain) {
        _drain += dt;
        if (_drain > 1.1) _coco.go(CocoPhase.none);
      }
      _tick.value++;
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(
          size: Size.infinite,
          painter: _CocoPainter(_coco, () => _drain, _tick),
        ),
      );
}

const _ink = Color(0xFF2A1E17);

class _CocoPainter extends CustomPainter {
  _CocoPainter(this.coco, this.drain, Listenable tick) : super(repaint: tick);

  final BeachCoco coco;
  final double Function() drain;

  @override
  void paint(Canvas canvas, Size size) {
    if (coco.phase == CocoPhase.none) return;
    final stage = BeachStage.instance;
    final fit = BeachFit(size, 0);
    final t = coco.t;
    Offset at(Offset p) => fit.toScreen(p & Size.zero).topLeft;
    final hand = stage.hand + const Offset(4, -58);
    final u = fit.scale;
    switch (coco.phase) {
      case CocoPhase.drop:
        final p = (t / BeachCoco.dropTime).clamp(0.0, 1.0);
        final from = Offset(hand.dx + 60, -120);
        _nut(canvas, at(Offset.lerp(from, hand, p * p)!), 62 * u, p * 5);
      case CocoPhase.hold:
        _nut(canvas, at(hand), 62 * u, 5);
      case CocoPhase.fly:
        final p = (t / BeachCoco.flyTime).clamp(0.0, 1.0);
        final e = Curves.easeOutBack.transform(p);
        final c = Offset.lerp(hand, BeachCoco.spot, p)! -
            Offset(0, math.sin(p * math.pi) * 330);
        _nut(canvas, at(c), (62 + (BeachCoco.radius - 62) * e) * u,
            5 + p * (math.pi * 4 - 5));
      case CocoPhase.wait:
        final squash = math.exp(-t * 5) * math.sin(t * 18) * .1;
        _nut(
            canvas,
            at(BeachCoco.spot + Offset(0, 16 * math.sin(t * 3.2))),
            BeachCoco.radius * u * (1 + .025 * math.sin(t * 6)),
            .1 * math.sin(t * 2.3),
            squash);
      case CocoPhase.burst:
        _water(canvas, size, at(BeachCoco.spot), u, t, drain());
      case CocoPhase.none:
        break;
    }
  }

  static final _line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = _ink;

  void _nut(Canvas canvas, Offset c, double r, double turn, [double sq = 0]) {
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(1 + sq, 1 - sq)
      ..rotate(turn);
    final shell = Path()
      ..addOval(
          Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.88));
    canvas
      ..drawPath(shell, Paint()..color = const Color(0xFF9A6336))
      ..save()
      ..clipPath(shell)
      ..drawCircle(Offset(-r * .28, -r * .3), r * 1.12,
          Paint()..color = const Color(0xFFB57A45))
      ..drawCircle(Offset(-r * .46, -r * .48), r * .62,
          Paint()..color = const Color(0xFFCB9259));
    // The hair of the shell.
    final hair = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * .035
      ..color = const Color(0xFF744523);
    for (var i = 0; i < 22; i++) {
      final a = i * 2.399, d = r * (.25 + .62 * ((i * 37) % 23) / 23);
      final p = Offset(math.cos(a), math.sin(a)) * d;
      canvas.drawArc(Rect.fromCircle(center: p, radius: r * .16), a + .6, 1.1,
          false, hair);
    }
    canvas.restore();
    // The three little holes.
    for (final p in const [
      Offset(.18, -.5),
      Offset(.5, -.36),
      Offset(.3, -.16)
    ]) {
      canvas.drawOval(
          Rect.fromCenter(center: p * r, width: r * .17, height: r * .2),
          Paint()..color = _ink);
    }
    canvas
      ..drawArc(
          Rect.fromCircle(center: Offset.zero, radius: r * .78),
          3.5,
          .75,
          false,
          hair
            ..color = const Color(0xCCFFE9C8)
            ..strokeWidth = r * .08)
      ..drawPath(shell, _line..strokeWidth = r * .075)
      ..restore();
  }

  void _half(Canvas canvas, Offset c, double r, double turn) {
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(turn);
    final bowl = Path()
      ..addArc(Rect.fromCircle(center: Offset.zero, radius: r), 0, math.pi)
      ..close();
    final rim =
        Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * .62);
    canvas
      ..drawPath(bowl, Paint()..color = const Color(0xFF9A6336))
      ..drawPath(bowl, _line..strokeWidth = r * .075)
      ..drawOval(rim, Paint()..color = const Color(0xFFFFFAEE))
      ..drawOval(rim, _line)
      ..drawOval(rim.deflate(r * .16), Paint()..color = const Color(0xFFDDF6F7))
      ..restore();
  }

  void _water(
      Canvas canvas, Size size, Offset c, double u, double t, double drain) {
    final far = size.longestSide * 1.25;
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF3FDFF), Color(0xFFBDEFF5), Color(0xFF8FE0EC)],
      ).createShader(Offset.zero & size);
    final edge = _line..strokeWidth = 9 * u;
    if (drain <= 0) {
      final p = Curves.easeOut.transform((t / .34).clamp(0.0, 1.0));
      final r = BeachCoco.radius * u * .6 + far * p;
      final blob = Path();
      const n = 13;
      Offset q(int i, double k) {
        final a = i / (n * 2) * math.pi * 2 + .2;
        return c + Offset(math.cos(a), math.sin(a)) * r * k;
      }

      for (var i = 0; i < n * 2; i += 2) {
        final long = 1 + .22 * math.sin(i * 2.7).abs();
        final a = q(i, .78), b = q(i + 1, long * 1.18), d = q(i + 2, .78);
        if (i == 0) blob.moveTo(a.dx, a.dy);
        blob.cubicTo(b.dx, b.dy, b.dx, b.dy, d.dx, d.dy);
      }
      canvas
        ..drawPath(blob, fill)
        ..drawPath(blob, edge);
    } else {
      final p = Curves.easeIn.transform((drain / .85).clamp(0.0, 1.0));
      final top = -90 * u + (size.height + 260 * u) * p;
      final sheet = Path()..moveTo(-20, size.height + 40);
      sheet.lineTo(-20, top);
      for (double x = -20; x <= size.width + 20; x += 8) {
        final k = x / size.width;
        sheet.lineTo(
            x,
            top +
                34 * u * math.sin(k * 9 + drain * 7) +
                60 * u * math.sin(k * 4.2 + 1) * p);
      }
      sheet
        ..lineTo(size.width + 20, size.height + 40)
        ..close();
      canvas
        ..drawPath(sheet, fill)
        ..drawPath(sheet, edge);
      // Drops left behind on the glass.
      for (var i = 0; i < 9; i++) {
        final x = size.width * ((i * 53 + 17) % 100) / 100;
        final y = top - (60 + 46.0 * (i % 4)) * u;
        _drop(canvas, Offset(x, y), (13 + 5.0 * (i % 3)) * u, u, fill);
      }
    }
    if (t < 1.4) {
      final v = t * 1.0;
      for (var i = 0; i < 16; i++) {
        final a = i * 2.399;
        final d = (260 + 60.0 * (i % 5)) * u * (1 - math.exp(-v * 4)) * 2.4;
        _drop(
            canvas,
            c + Offset(math.cos(a) * d, math.sin(a) * d + 1300 * u * v * v),
            (20 + 7.0 * (i % 4)) * u,
            u,
            fill);
      }
      final r = BeachCoco.radius * u;
      for (final s in const [-1, 1]) {
        _half(
            canvas,
            c +
                Offset(s * (r * .5 + 620 * u * v),
                    -760 * u * v + 1900 * u * v * v),
            r,
            -s * (1.25 + v * 5));
      }
    }
  }

  void _drop(Canvas canvas, Offset c, double r, double u, Paint fill) {
    canvas
      ..drawCircle(c, r, fill)
      ..drawCircle(c, r, _line..strokeWidth = 6 * u)
      ..drawCircle(
          c - Offset(r * .3, r * .3), r * .25, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_CocoPainter old) => true;
}
