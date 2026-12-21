import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Classroom backdrop from the studio `room-front.js`, 1200 x 760.
void paintClassroom(Canvas canvas) {
  final fill = Paint()..style = PaintingStyle.fill;

  void rect(double x, double y, double w, double h, Color color) {
    fill.color = color;
    canvas.drawRect(Rect.fromLTWH(x, y, w, h), fill);
  }

  void round(double x, double y, double w, double h, double r, Color color) {
    fill.color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      fill,
    );
  }

  void ellipse(double x, double y, double a, double b, Color color) {
    fill.color = color;
    canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: a * 2, height: b * 2), fill);
  }

  void poly(List<Offset> points, Color color) {
    final path = Path()..addPolygon(points, true);
    fill.color = color;
    canvas.drawPath(path, fill);
  }

  fill.shader = ui.Gradient.linear(
    Offset.zero,
    const Offset(1200, 500),
    const [Color(0xFFFFF3E0), Color(0xFFFFE9CF), Color(0xFFFFDFBE)],
    const [0, 0.5, 1],
  );
  canvas.drawRect(const Rect.fromLTWH(0, 0, 1200, 760), fill);
  fill.shader = null;

  poly(const [
    Offset(0, 0),
    Offset(1200, 0),
    Offset(1200, 70),
    Offset(330, 70),
    Offset(0, 0),
  ], const Color(0x8CFFD6A4));

  fill.shader = ui.Gradient.linear(
    const Offset(0, 580),
    const Offset(0, 760),
    const [Color(0xFFF6CF9F), Color(0xFFEFBE88)],
  );
  canvas.drawRect(const Rect.fromLTWH(0, 580, 1200, 180), fill);
  fill.shader = ui.Gradient.linear(
    const Offset(350, 0),
    const Offset(1200, 0),
    const [Color(0xFFBFE5DA), Color(0xFFA9DACE)],
  );
  canvas.drawRect(const Rect.fromLTWH(350, 476, 850, 112), fill);
  fill.shader = null;
  poly(const [
    Offset(0, 560),
    Offset(350, 476),
    Offset(350, 588),
    Offset(170, 640),
    Offset(0, 690),
  ], const Color(0xFFB2DED3));
  fill.shader = ui.Gradient.linear(
    const Offset(0, 580),
    const Offset(0, 760),
    const [Color(0xFFF6CF9F), Color(0xFFEFBE88)],
  );
  canvas.drawPath(
    Path()
      ..addPolygon(const [
        Offset(0, 690),
        Offset(350, 588),
        Offset(1200, 588),
        Offset(1200, 760),
        Offset(0, 760),
      ], true),
    fill,
  );
  fill.shader = null;

  final panel = Paint()
    ..color = const Color(0x47FFFFFF)
    ..strokeWidth = 4
    ..style = PaintingStyle.stroke;
  for (var x = 430.0; x < 1200; x += 82) {
    canvas.drawLine(Offset(x, 484), Offset(x, 586), panel);
  }
  rect(350, 464, 850, 15, const Color(0xFFFFF8EC));
  poly(const [
    Offset(0, 546),
    Offset(350, 464),
    Offset(350, 479),
    Offset(0, 563),
  ], const Color(0xFFFFF8EC));

  poly(const [
    Offset(0, 70),
    Offset(338, 120),
    Offset(338, 470),
    Offset(0, 552),
  ], Colors.white);
  canvas.save();
  canvas.clipPath(Path()
    ..addPolygon(const [
      Offset(0, 92),
      Offset(318, 136),
      Offset(318, 452),
      Offset(0, 530),
    ], true));
  fill.shader = ui.Gradient.linear(
    const Offset(0, 90),
    const Offset(0, 480),
    const [Color(0xFF8CCBFF), Color(0xFFCDE9FF)],
  );
  canvas.drawRect(const Rect.fromLTWH(0, 60, 340, 500), fill);
  fill.shader = null;
  void cloud(double x, double y, double k) {
    ellipse(x, y, 40 * k, 40 * k, Colors.white);
    ellipse(x - 48 * k, y + 22 * k, 34 * k, 26 * k, Colors.white);
    ellipse(x + 50 * k, y + 20 * k, 34 * k, 28 * k, Colors.white);
    round(x - 80 * k, y + 14 * k, 162 * k, 34 * k, 17 * k, Colors.white);
  }

  cloud(164, 226, 1);
  cloud(40, 296, 0.8);
  ellipse(70, 480, 120, 94, const Color(0xFFA7D79A));
  ellipse(200, 450, 66, 84, const Color(0xFF94CD8B));
  ellipse(296, 480, 74, 62, const Color(0xFF83C27F));
  ellipse(180, 530, 130, 60, const Color(0xFF9BD291));
  canvas.restore();

  rect(162, 100, 15, 420, Colors.white);
  poly(const [
    Offset(0, 282),
    Offset(330, 272),
    Offset(330, 286),
    Offset(0, 298),
  ], Colors.white);
  poly(const [
    Offset(0, 552),
    Offset(346, 468),
    Offset(346, 486),
    Offset(0, 574),
  ], const Color(0xFFF3BC83));
  poly(const [
    Offset(0, 574),
    Offset(346, 486),
    Offset(346, 493),
    Offset(0, 584),
  ], const Color(0xFFDDA069));

  const books = [
    [386.0, 64.0, 24.0, 0xFFF59B8C],
    [413.0, 54.0, 21.0, 0xFFF8DE9A],
    [437.0, 66.0, 24.0, 0xFF7CC4F2],
    [464.0, 56.0, 20.0, 0xFFF3D98C],
  ];
  for (final book in books) {
    round(
      book[0].toDouble(),
      250 - book[1].toDouble(),
      book[2].toDouble(),
      book[1].toDouble(),
      3,
      Color(book[3].toInt()),
    );
  }
  canvas.save();
  canvas.translate(494, 250);
  canvas.rotate(-0.17);
  round(0, -62, 18, 62, 3, const Color(0xFFEDBB77));
  canvas.restore();
  round(372, 250, 144, 15, 4, const Color(0xFFD69A61));
  rect(380, 265, 128, 8, const Color(0x29BE8250));

  round(774, 96, 322, 320, 12, const Color(0xFFE9AE72));
  round(774, 396, 322, 20, 8, const Color(0xFFD6955A));
  fill.shader = ui.Gradient.linear(
    const Offset(790, 110),
    const Offset(1080, 396),
    const [Color(0xFF4DA586), Color(0xFF37916F)],
  );
  canvas.drawRect(const Rect.fromLTWH(790, 112, 290, 282), fill);
  fill.shader = null;
  canvas.save();
  fill.color = const Color(0x1FFFFFFF);
  canvas.drawPath(
    Path()
      ..addPolygon(const [
        Offset(790, 112),
        Offset(870, 112),
        Offset(940, 394),
        Offset(790, 394),
      ], true),
    fill,
  );
  canvas.restore();
  round(826, 388, 44, 11, 5, const Color(0xFFFFFDF6));

  final hello = TextPainter(
    text: const TextSpan(
      text: 'Hello!',
      style: TextStyle(
        color: Colors.white,
        fontSize: 68,
        fontWeight: FontWeight.w600,
        fontFamily: 'LINESeedSansTH',
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  hello.paint(canvas, Offset(934 - hello.width / 2, 316 - hello.height / 2));
  final underline = Paint()
    ..color = const Color(0xFFFFD94E)
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  canvas.drawPath(
    Path()
      ..moveTo(848, 340)
      ..quadraticBezierTo(930, 356, 1018, 334),
    underline,
  );

  round(1000, 618, 260, 30, 8, const Color(0xFFFFE49A));
  round(1018, 648, 220, 130, 4, const Color(0xFFF98B61));
  void leaf(double x, double y, double a, double l, double w, Color front, Color back) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(a);
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(-w, -l * 0.35, -w * 0.8, -l * 0.8, 0, -l)
      ..cubicTo(w * 0.8, -l * 0.8, w, -l * 0.35, 0, 0)
      ..close();
    fill.color = front;
    canvas.drawPath(path, fill);
    canvas.clipPath(path);
    fill.color = back;
    canvas.drawRect(Rect.fromLTWH(0, -l, w * 2, l), fill);
    canvas.restore();
  }

  const plant = [
    [-0.95, 128.0, 30.0, 0xFF5DB573, 0xFF4FA766],
    [0.98, 136.0, 32.0, 0xFF4FA766, 0xFF3E9659],
    [-0.48, 162.0, 32.0, 0xFF54AE6C, 0xFF45A05F],
    [0.52, 172.0, 33.0, 0xFF5DB573, 0xFF4BA463],
    [0.04, 178.0, 33.0, 0xFF67BE7B, 0xFF54AE6C],
  ];
  for (final item in plant) {
    leaf(
      1070,
      530,
      item[0].toDouble(),
      item[1].toDouble(),
      item[2].toDouble(),
      Color(item[3].toInt()),
      Color(item[4].toInt()),
    );
  }
  fill.shader = ui.Gradient.linear(
    const Offset(1022, 0),
    const Offset(1118, 0),
    const [Color(0xFFFFA377), Color(0xFFF5855A)],
  );
  canvas.drawPath(
    Path()
      ..addPolygon(const [
        Offset(1022, 530),
        Offset(1118, 530),
        Offset(1108, 618),
        Offset(1032, 618),
      ], true),
    fill,
  );
  fill.shader = null;
  round(1012, 516, 116, 22, 6, const Color(0xFFFFB08A));

  leaf(62, 780, -0.02, 300, 48, const Color(0xFF5DB573), const Color(0xFF4FA766));
  leaf(78, 790, 0.42, 250, 44, const Color(0xFF4FA766), const Color(0xFF3E9659));
  leaf(84, 800, 0.98, 200, 38, const Color(0xFF45A05F), const Color(0xFF37914F));

  fill.color = const Color(0x1AFFFAF0);
  canvas.drawRect(const Rect.fromLTWH(0, 0, 1200, 760), fill);
}
