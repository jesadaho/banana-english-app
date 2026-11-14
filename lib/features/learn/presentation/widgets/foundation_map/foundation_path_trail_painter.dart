import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'foundation_path_layout.dart';

class FoundationPathTrailPainter extends CustomPainter {
  const FoundationPathTrailPainter({
    required this.points,
    required this.completedThroughIndex,
    required this.doneColor,
  });

  final List<FoundationPathPoint> points;
  final int completedThroughIndex;
  final Color doneColor;

  static const _dash = 3.0;
  static const _gap = 16.0;
  static const _strokeWidth = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    if (!size.width.isFinite || !size.height.isFinite) return;
    if (size.width <= 0 || size.height <= 0) return;

    canvas.save();
    canvas.translate(size.width / 2, FoundationPathLayout.pathYOffset);
    canvas.scale(
      FoundationPathLayout.mapScale *
          size.width /
          FoundationPathLayout.viewBoxWidth,
      FoundationPathLayout.mapScale * FoundationPathLayout.pathYScale,
    );
    canvas.translate(-FoundationPathLayout.viewBoxWidth / 2, 0);

    final grey = Paint()
      ..color = FoundationPathLayout.trailLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    _drawDashed(canvas, FoundationPathLayout.trailPath(points), grey);

    if (completedThroughIndex >= 1) {
      final completed = Paint()
        ..color = doneColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      _drawDashed(
        canvas,
        FoundationPathLayout.trailPathUntil(points, completedThroughIndex),
        completed,
      );
    }

    canvas.restore();
  }

  /// Same `3 16` round-capped dashes as `foundation-path.html`.
  /// Uses line segments instead of [PathMetric.extractPath] to avoid NaN
  /// RRects on Flutter web.
  void _drawDashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      final length = metric.length;
      if (!length.isFinite || length <= 0) continue;
      var distance = 0.0;
      while (distance < length) {
        final next = math.min(distance + _dash, length);
        if (next - distance >= 0.5) {
          final a = metric.getTangentForOffset(distance)?.position;
          final b = metric.getTangentForOffset(next)?.position;
          if (a != null &&
              b != null &&
              a.dx.isFinite &&
              a.dy.isFinite &&
              b.dx.isFinite &&
              b.dy.isFinite &&
              (a - b).distanceSquared > 0.05) {
            canvas.drawLine(a, b, paint);
          }
        }
        distance = next + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant FoundationPathTrailPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.completedThroughIndex != completedThroughIndex ||
        oldDelegate.doneColor != doneColor;
  }
}
