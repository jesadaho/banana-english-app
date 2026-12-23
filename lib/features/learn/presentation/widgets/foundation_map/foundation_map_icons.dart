import 'package:flutter/material.dart';

import '../../../domain/foundation_path.dart';
import 'foundation_path_layout.dart';

/// Demo `foundation-path.html` raster sizes (percent of node).
class _GameRaster {
  const _GameRaster(this.asset, this.scale);

  final String asset;
  final double scale;

  static const sayIt = _GameRaster(
    'assets/images/learn/foundation_map/icon_say_it_english.webp',
    0.58,
  );
  static const emojiSpeak = _GameRaster(
    'assets/images/learn/foundation_map/icon_emoji_speak.webp',
    0.58,
  );
  static const pronunciation = _GameRaster(
    'assets/images/learn/foundation_map/icon_pronunciation.webp',
    0.62,
  );
  static const newWords = _GameRaster(
    'assets/images/learn/foundation_map/icon_new_words.webp',
    0.62,
  );
  static const listenUp = _GameRaster(
    'assets/images/learn/foundation_map/icon_listen_up.webp',
    0.58,
  );
  static const wordCards = _GameRaster(
    'assets/images/learn/foundation_map/icon_word_cards.webp',
    0.56,
  );

  static _GameRaster? forType(FoundationNodeType type) {
    switch (type) {
      case FoundationNodeType.sayIt:
        return sayIt;
      case FoundationNodeType.emojiSpeak:
        return emojiSpeak;
      case FoundationNodeType.newWords:
        return newWords;
      case FoundationNodeType.inOnAt:
      case FoundationNodeType.describeIt:
      case FoundationNodeType.infoTask:
        return null;
      case FoundationNodeType.pronunciation:
        return pronunciation;
      case FoundationNodeType.listenUp:
      case FoundationNodeType.listenDrill:
        return listenUp;
      case FoundationNodeType.numberChallenge:
      case FoundationNodeType.review:
      case FoundationNodeType.mission:
      case FoundationNodeType.lesson:
      case FoundationNodeType.interactiveScenario:
      case FoundationNodeType.storyBites:
      case FoundationNodeType.explainIt:
        return null;
      case FoundationNodeType.wordCards:
        return wordCards;
    }
  }
}

class FoundationMapTypeIcon extends StatelessWidget {
  const FoundationMapTypeIcon({
    super.key,
    required this.node,
    required this.visual,
    required this.color,
    required this.nodeSize,
    this.isChapterEntry = false,
  });

  final FoundationPathNode node;
  final FoundationMapNodeVisual visual;
  final Color color;
  final double nodeSize;
  final bool isChapterEntry;

  static const _finalInterviewIcon =
      'assets/images/learn/foundation_map/icon_final_interview_john.webp';
  static const _minnieInterviewIcon =
      'assets/images/learn/foundation_map/icon_minnie.webp';
  static const _ninaDebutIcon =
      'assets/images/learn/foundation_map/icon_nina.webp';

  static const _grayscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    if (isChapterEntry) {
      return CustomPaint(
        size: Size.square(nodeSize * 0.42),
        painter: _SkipIconPainter(color),
      );
    }
    // John is the Foundation finale. Minnie is the A1 Chapter 8 check.
    // Nina is the A2 Zone 1 interview. Other A2 checkpoints stay a trophy.
    final ninaDebut = node.id == 'a2_c08n10';
    final minnieCheck =
        node.scenarioId == 'final_interview_minnie' || node.id == 'v7_u08n12';
    if (node.type == FoundationNodeType.interactiveScenario &&
        (!node.id.startsWith('a2_') || ninaDebut)) {
      final notReached = visual == FoundationMapNodeVisual.locked ||
          visual == FoundationMapNodeVisual.coming;
      final face = Image.asset(
        ninaDebut
            ? _ninaDebutIcon
            : (minnieCheck ? _minnieInterviewIcon : _finalInterviewIcon),
        width: nodeSize * 0.8,
        height: nodeSize * 0.8,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => CustomPaint(
          size: Size.square(nodeSize * 0.462),
          painter: _StrokeIconPainter(_StrokeIconKind.trophy, color),
        ),
      );
      return notReached
          ? ColorFiltered(colorFilter: _grayscale, child: face)
          : face;
    }
    if (visual == FoundationMapNodeVisual.coming) {
      return CustomPaint(
        size: Size.square(nodeSize * 0.42),
        painter: _StrokeIconPainter(_StrokeIconKind.lock, color),
      );
    }

    if (node.type == FoundationNodeType.describeIt ||
        node.type == FoundationNodeType.infoTask) {
      return CustomPaint(
        size: Size.square(nodeSize * 0.58),
        painter: _SeeAndSayIconPainter(color),
      );
    }

    if (node.type == FoundationNodeType.inOnAt) {
      return CustomPaint(
        size: Size.square(nodeSize * 0.58),
        painter: _InOnAtIconPainter(color),
      );
    }

    if (node.type == FoundationNodeType.storyBites) {
      return CustomPaint(
        size: Size.square(nodeSize * 0.57),
        painter: StoryTalkIconPainter(color),
      );
    }

    final glyph = switch (node.type) {
      FoundationNodeType.explainIt => Icons.lightbulb_rounded,
      _ => null,
    };
    if (glyph != null) {
      return Icon(glyph, size: nodeSize * 0.5, color: color);
    }

    final raster = _GameRaster.forType(node.type);
    if (raster != null) {
      return _TintedSilhouette(
        asset: raster.asset,
        color: _silhouetteColor(color),
        size: nodeSize * raster.scale,
        fallback: CustomPaint(
          size: Size.square(nodeSize * 0.42),
          painter: _StrokeIconPainter(_StrokeIconKind.book, color),
        ),
      );
    }

    final kind = node.type == FoundationNodeType.mission ||
            node.type == FoundationNodeType.interactiveScenario
        ? _StrokeIconKind.trophy
        : _StrokeIconKind.book;
    return CustomPaint(
      size: Size.square(nodeSize * 0.462),
      painter: _StrokeIconPainter(kind, color),
    );
  }

  /// Filled W+ reads darker than stroke icons at the same swatch.
  Color _silhouetteColor(Color color) {
    if (node.type != FoundationNodeType.newWords) return color;
    switch (visual) {
      case FoundationMapNodeVisual.available:
      case FoundationMapNodeVisual.locked:
        return Color.lerp(color, Colors.white, 0.36)!;
      case FoundationMapNodeVisual.completed:
      case FoundationMapNodeVisual.current:
      case FoundationMapNodeVisual.coming:
        return color;
    }
  }
}

/// White-on-transparent mask, tinted with [color] like CSS `currentColor`.
class _TintedSilhouette extends StatelessWidget {
  const _TintedSilhouette({
    required this.asset,
    required this.color,
    required this.size,
    required this.fallback,
  });

  final String asset;
  final Color color;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

/// Speech bubble with a mountain and sun, matching the Say It map icon.
class _SeeAndSayIconPainter extends CustomPainter {
  const _SeeAndSayIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (!size.width.isFinite || !size.height.isFinite) return;
    if (size.width <= 0 || size.height <= 0) return;

    canvas.save();
    canvas.scale(size.width / 256, size.height / 256);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    canvas.drawPath(
      Path()
        ..moveTo(70, 37)
        ..lineTo(178, 37)
        ..cubicTo(210, 37, 232, 60, 232, 91)
        ..lineTo(232, 143)
        ..cubicTo(232, 175, 211, 195, 181, 195)
        ..lineTo(115, 195)
        ..lineTo(53, 222)
        ..lineTo(59, 181)
        ..cubicTo(39, 170, 27, 151, 27, 126)
        ..lineTo(27, 91)
        ..cubicTo(27, 60, 48, 37, 70, 37)
        ..close(),
      stroke,
    );
    canvas.drawCircle(const Offset(169, 93), 13, fill);
    canvas.drawPath(
      Path()
        ..moveTo(72, 157)
        ..lineTo(108, 112)
        ..lineTo(133, 139)
        ..lineTo(151, 123)
        ..lineTo(190, 162)
        ..lineTo(72, 162)
        ..close(),
      fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SeeAndSayIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Demo skip icon: filled play + bar, viewBox 28×24.
class _SkipIconPainter extends CustomPainter {
  const _SkipIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (!size.width.isFinite || !size.height.isFinite) return;
    if (size.width <= 0 || size.height <= 0) return;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final scale = size.width / 28;
    canvas.save();
    canvas.translate(0, (size.height - 24 * scale) / 2);
    canvas.scale(scale, scale);
    canvas.drawPath(
      Path()
        ..moveTo(3, 4.5)
        ..cubicTo(3, 2.9, 4.7, 1.9, 6.1, 2.7)
        ..lineTo(17.9, 10.1)
        ..arcToPoint(
          const Offset(17.9, 13.9),
          radius: const Radius.circular(2.2),
        )
        ..lineTo(6.1, 21.3)
        ..cubicTo(4.7, 22.1, 3, 21.1, 3, 19.5)
        ..close(),
      fill,
    );
    canvas.drawRect(
      const Rect.fromLTWH(21, 3, 4.5, 18),
      fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SkipIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

enum _StrokeIconKind { book, trophy, lock }

class _StrokeIconPainter extends CustomPainter {
  const _StrokeIconPainter(this.kind, this.color);

  final _StrokeIconKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (!size.width.isFinite || !size.height.isFinite) return;
    if (size.width <= 0 || size.height <= 0) return;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);

    switch (kind) {
      case _StrokeIconKind.book:
        canvas.drawPath(
          Path()
            ..moveTo(4, 5.5)
            ..cubicTo(7.2, 4.8, 9.8, 5.6, 12, 7.6)
            ..lineTo(12, 18.6)
            ..cubicTo(9.8, 16.6, 7.2, 15.8, 4, 16.5)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(20, 5.5)
            ..cubicTo(16.8, 4.8, 14.2, 5.6, 12, 7.6)
            ..lineTo(12, 18.6)
            ..cubicTo(14.2, 16.6, 16.8, 15.8, 20, 16.5)
            ..close(),
          stroke,
        );
      case _StrokeIconKind.trophy:
        canvas.drawPath(
          Path()
            ..moveTo(8, 4)
            ..lineTo(16, 4)
            ..lineTo(16, 8)
            ..cubicTo(16, 11, 14.3, 13, 12, 13)
            ..cubicTo(9.7, 13, 8, 11, 8, 8)
            ..close(),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(8, 6)
            ..lineTo(4, 6)
            ..lineTo(4, 8)
            ..cubicTo(4, 10, 5.3, 11, 8, 11),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(16, 6)
            ..lineTo(20, 6)
            ..lineTo(20, 8)
            ..cubicTo(20, 10, 18.7, 11, 16, 11),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 13)
            ..lineTo(12, 17)
            ..moveTo(8, 17)
            ..lineTo(16, 17),
          stroke,
        );
      case _StrokeIconKind.lock:
        canvas.drawRect(const Rect.fromLTWH(5, 10, 14, 11), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(8, 10)
            ..lineTo(8, 7)
            ..cubicTo(8, 4.8, 9.8, 3, 12, 3)
            ..cubicTo(14.2, 3, 16, 4.8, 16, 7)
            ..lineTo(16, 10)
            ..moveTo(12, 15)
            ..lineTo(12, 17),
          stroke,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StrokeIconPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.color != color;
}

/// A film clapperboard whose lower half forms a speech bubble.
class StoryTalkIconPainter extends CustomPainter {
  const StoryTalkIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.isFinite) return;
    final fill = Paint()..color = color;

    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);

    final board = Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(10, 20)
      ..lineTo(38, 20)
      ..quadraticBezierTo(43, 20, 43, 25)
      ..lineTo(43, 34)
      ..quadraticBezierTo(43, 39, 38, 39)
      ..lineTo(21, 39)
      ..lineTo(13, 44)
      ..quadraticBezierTo(11.5, 45, 12, 43)
      ..lineTo(13, 39)
      ..lineTo(10, 39)
      ..quadraticBezierTo(5, 39, 5, 34)
      ..lineTo(5, 25)
      ..quadraticBezierTo(5, 20, 10, 20)
      ..close();
    for (final x in const [16.0, 24.0, 32.0]) {
      board.addOval(
        Rect.fromCircle(center: Offset(x, 29.5), radius: 2.05),
      );
    }
    canvas.drawPath(board, fill);
    canvas.drawCircle(const Offset(8, 20), 2.5, fill);

    canvas.save();
    canvas.translate(7, 19);
    canvas.rotate(-.22);
    final clapper = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, -8.5, 37, 8.5),
          const Radius.circular(2.6),
        ),
      );
    for (final x in const [8.0, 18.0, 28.0]) {
      clapper
        ..moveTo(x, -6.9)
        ..lineTo(x + 3.2, -6.9)
        ..lineTo(x - 0.8, -1.6)
        ..lineTo(x - 4, -1.6)
        ..close();
    }
    canvas.drawPath(clapper, fill);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant StoryTalkIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Three separated, rounded tiers: broad IN → narrower ON → AT tip.
/// Vector geometry stays sharp and inherits the map's state color.
class _InOnAtIconPainter extends CustomPainter {
  const _InOnAtIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32, size.height / 32);
    final paint = Paint()..color = color;
    final top = Path()
      ..moveTo(4, 4)
      ..lineTo(28, 4)
      ..quadraticBezierTo(30, 4, 29, 6)
      ..lineTo(25.4, 12)
      ..lineTo(6.6, 12)
      ..lineTo(3, 6)
      ..quadraticBezierTo(2, 4, 4, 4)
      ..close();
    final middle = Path()
      ..moveTo(8.1, 14.5)
      ..lineTo(23.9, 14.5)
      ..lineTo(20, 21)
      ..lineTo(12, 21)
      ..close();
    final tip = Path()
      ..moveTo(13.5, 23.5)
      ..lineTo(18.5, 23.5)
      ..lineTo(17, 26)
      ..quadraticBezierTo(16, 27.7, 15, 26)
      ..close();
    // Rounded joins keep all three tiers soft at small map sizes.
    final edge = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..strokeJoin = StrokeJoin.round;
    for (final tier in [top, middle, tip]) {
      canvas.drawPath(tier, paint);
      canvas.drawPath(tier, edge);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InOnAtIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
