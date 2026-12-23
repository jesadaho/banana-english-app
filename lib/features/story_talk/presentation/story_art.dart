import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../ui_v2/presentation/flutter_celebration/film_gfx.dart';

// Shared by the Story Talk scenes: 1080 units wide, feet on [storyGround].

const storyWidth = 1080.0, storyMinHeight = 2100.0, storyGround = 1500.0;

/// Backgrounds carry on this far to both sides for tablets.
const storyLeft = -4000.0, storySpan = 9500.0;

/// Fills the width on phones; on short or wide screens it shrinks so heads
/// stay in view.
double storyUnit(Size size) =>
    math.min(size.width / storyWidth, size.height / storyMinHeight);

double artSeg(double t, double a, double b) => filmSs((t - a) / (b - a));
List<double> artMix(List<double> a, List<double> b, double k) =>
    [for (var i = 0; i < a.length; i++) filmLerp(a[i], b[i], k)];
double artOutBack(double x, [double s = 1.7]) {
  final v = filmClamp(x) - 1;
  return 1 + (s + 1) * v * v * v + s * v * v;
}

ui.Picture artRecord(void Function(Canvas c) draw) {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  return recorder.endRecording();
}

Paint artFill(int color) => Paint()..color = Color(color);
Paint artLine(double width, int color) => Paint()
  ..color = Color(color)
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
void artBox(Canvas c, double x, double y, double w, double h, double r,
        int color) =>
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      artFill(color),
    );
void artOval(Canvas c, double x, double y, double rx, double ry, int color) =>
    c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
      artFill(color),
    );
void artPoly(Canvas c, List<Offset> points, double width, int color) =>
    c.drawPath(Path()..addPolygon(points, false), artLine(width, color));
void artShadow(Canvas c, Rect card, double radius, int color, double blur,
        double dy) =>
    c.drawRRect(
      RRect.fromRectAndRadius(card.translate(0, dy), Radius.circular(radius)),
      artFill(color)..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );

final _text = <(String, double, Color, double), TextPainter>{};
TextPainter _painterFor(String text, double size, Color color, double stroke) =>
    _text.putIfAbsent((text, size, color, stroke), () {
      final thai = RegExp('[\u0E00-\u0E7F]').hasMatch(text);
      final style = (thai ? AppTheme.thai : AppTheme.latin)(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: stroke > 0 ? null : color);
      return TextPainter(
        text: TextSpan(
          text: text,
          style: stroke > 0
              ? TextStyle(
                  fontFamily: style.fontFamily,
                  fontFamilyFallback: style.fontFamilyFallback,
                  fontSize: size,
                  fontWeight: FontWeight.w700,
                  foreground: Paint()
                    ..color = color
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = stroke
                    ..strokeJoin = StrokeJoin.round,
                )
              : style,
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });

/// Text centred on [center]; [stroke] draws its outline instead.
void artLabel(Canvas c, String text, Offset center, double size, Color color,
    {double stroke = 0}) {
  final painter = _painterFor(text, size, color, stroke);
  painter.paint(c, center - Offset(painter.width / 2, painter.height / 2));
}

double artLabelWidth(String text, double size) =>
    _painterFor(text, size, const Color(0xFF2E211B), 0).width;

/// Little stars around someone's head for a second.
void artDizzy(Canvas c, double x, double y, double u, double length) {
  if (u < 0 || u > length) return;
  final a = filmClamp((length - u) / .3);
  for (var i = 0; i < 4; i++) {
    final turn = u * 6 + i * filmTau / 4;
    final star = Path()
      ..addPolygon([
        for (var j = 0; j < 10; j++)
          Offset(x + math.cos(turn) * 170, y + math.sin(turn) * 34) +
              Offset.fromDirection(turn + j / 10 * filmTau, j.isOdd ? 13 : 29),
      ], true);
    c.drawPath(star,
        artLine(6, 0xFFFFFFFF)..color = Colors.white.withValues(alpha: a));
    c.drawPath(
        star, Paint()..color = const Color(0xFFFFC21A).withValues(alpha: a));
  }
}
