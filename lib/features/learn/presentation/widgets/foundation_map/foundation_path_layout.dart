import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/foundation_path.dart';

/// Visual states for the Foundation zigzag map (from foundation-path.html).
enum FoundationMapNodeVisual {
  completed,
  current,
  available,
  locked,
  coming,
}

class FoundationPathPoint {
  const FoundationPathPoint({required this.x, required this.y});

  /// X in the demo viewBox (width 380).
  final double x;

  /// Y in the demo viewBox (path height).
  final double y;
}

class FoundationChapterPalette {
  const FoundationChapterPalette({required this.face, required this.edge});

  final Color face;
  final Color edge;

  static const yellow = FoundationChapterPalette(
    face: Color(0xFFFFC52F),
    edge: Color(0xFFDC9000),
  );
  static const blue = FoundationChapterPalette(
    face: Color(0xFF62BDE9),
    edge: Color(0xFF378FBD),
  );
  static const pink = FoundationChapterPalette(
    face: Color(0xFFF58AB4),
    edge: Color(0xFFCC5F8B),
  );

  /// Original map purple from the path demo (chapters 4 and 8 on Adventure).
  static const purple = FoundationChapterPalette(
    face: Color(0xFF9B83DF),
    edge: Color(0xFF7359BD),
  );

  static const loop = [yellow, blue, pink];

  static FoundationChapterPalette forNumber(
    int chapterNumber, {
    bool adventure = false,
  }) {
    if (adventure && (chapterNumber == 4 || chapterNumber == 8)) {
      return purple;
    }
    // Final chapter (Teacher John's Final Interview) uses John's blue.
    if (chapterNumber == 16) return blue;
    final index = chapterNumber < 1 ? 0 : (chapterNumber - 1) % loop.length;
    return loop[index];
  }
}

/// Zigzag + cubic trail math ported from `foundation-path.html`.
abstract final class FoundationPathLayout {
  static const viewBoxWidth = 380.0;
  static const yStart = 50.0;
  static const yStep = 100.0;
  static const minPathHeight = 485.0;
  static const mapScale = 0.99;
  static const nodeScale = 0.95;
  static const pathYScale = 0.9;

  /// Extra space under the chapter title, in screen pixels.
  static const pathYOffset = 36.0;
  static const currentHaloPad = 12.0;
  static const _baseNodeSize = 72.0;
  static const _baseMissionNodeSize = 94.0;
  static const _baseDepth = 8.0;

  static double get nodeSize => _baseNodeSize * mapScale * nodeScale;
  static double get missionNodeSize =>
      _baseMissionNodeSize * mapScale * nodeScale;
  static double get depth => _baseDepth * mapScale * nodeScale;

  static const trailLine = Color(0xFFD2CEC5);
  static const availableFace = Color(0xFFFFFDF7);
  static const availableEdge = Color(0xFFDDD8CF);
  static const availableIcon = Color(0xFF74777F);
  static const lockedFace = Color(0xFFEDEDEB);
  static const lockedEdge = Color(0xFFC9C8C4);
  static const lockedIcon = Color(0xFF96989D);
  static const ink = Color(0xFF17213B);
  static const muted = Color(0xFF8A8B91);
  static const mapCream = Color(0xFFFFFDF8);
  static const mapGrass = Color(0xFFEFEBD4);
  static const mapGrassAsset =
      'assets/images/learn/foundation_map/grass_bg.jpg';
  static const adventureMapColor = Color(0xFFEDF4F8);
  static const adventureMapAsset =
      'assets/images/learn/foundation_map/town_bg.jpg';
  static const mapGrassPixelWidth = 512.0;
  static const mapGrassPixelHeight = 1024.0;

  static double mapGrassTileHeightFor(double width) =>
      width * mapGrassPixelHeight / mapGrassPixelWidth;

  /// X fractions of 380, keyed by chapter number (demo `pathPatterns`).
  static const Map<int, List<double>> pathPatterns = {
    1: [0.66, 0.50, 0.28, 0.50, 0.50],
    2: [0.66, 0.50, 0.28, 0.28, 0.50, 0.50],
    3: [0.28, 0.50, 0.66, 0.66, 0.50, 0.28, 0.50, 0.66, 0.50, 0.28, 0.50],
    4: [
      0.50,
      0.28,
      0.66,
      0.50,
      0.28,
      0.28,
      0.50,
      0.66,
      0.66,
      0.50,
      0.28,
      0.50,
      0.66,
      0.28,
      0.50,
    ],
    5: [0.66, 0.28, 0.50, 0.66, 0.50, 0.28, 0.28, 0.50, 0.50],
    6: [0.28, 0.66, 0.50, 0.28, 0.50, 0.66, 0.50, 0.50],
  };

  static double pathHeightFor(int count) =>
      math.max(minPathHeight, count * yStep + 20) * mapScale * pathYScale +
      pathYOffset;

  static double nodeSizeFor(
    FoundationPathNode node, {
    bool isChapterBoss = false,
  }) =>
      node.type == FoundationNodeType.mission || isChapterBoss
          ? missionNodeSize
          : nodeSize;

  static List<FoundationPathPoint> layoutFor(int chapterNumber, int count) {
    final pattern = pathPatterns[chapterNumber] ?? pathPatterns[1]!;
    return List<FoundationPathPoint>.generate(count, (i) {
      final frac = pattern[i % pattern.length];
      return FoundationPathPoint(
        x: (viewBoxWidth * frac).roundToDouble(),
        y: yStart + i * yStep,
      );
    });
  }

  static Path trailPath(List<FoundationPathPoint> points) {
    return trailPathUntil(points, points.length - 1);
  }

  /// Cubic trail covering points `0..lastIndex` (inclusive).
  static Path trailPathUntil(
    List<FoundationPathPoint> points,
    int lastIndex,
  ) {
    final path = Path();
    if (points.isEmpty || lastIndex < 0) return path;
    final end = math.min(lastIndex, points.length - 1);
    path.moveTo(points[0].x, points[0].y);
    for (var i = 0; i < end; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      final dy = p2.y - p1.y;
      final curve = (p2.x - p1.x).abs() > 110 ? 0.68 : 0.60;
      path.cubicTo(
        p1.x,
        p1.y + dy * curve,
        p2.x,
        p2.y - dy * curve,
        p2.x,
        p2.y,
      );
    }
    return path;
  }

  static Offset screenOffset({
    required FoundationPathPoint point,
    required double pathWidth,
  }) {
    final sx = point.x / viewBoxWidth * pathWidth;
    final cx = pathWidth / 2;
    return Offset(
      cx + (sx - cx) * mapScale,
      point.y * mapScale * pathYScale + pathYOffset,
    );
  }

  static FoundationMapNodeVisual visualFor({
    required FoundationNodeStatus status,
    required bool isCurrent,
  }) {
    if (isCurrent) return FoundationMapNodeVisual.current;
    switch (status) {
      case FoundationNodeStatus.completed:
        return FoundationMapNodeVisual.completed;
      case FoundationNodeStatus.skipped:
        return FoundationMapNodeVisual.completed;
      case FoundationNodeStatus.inProgress:
      case FoundationNodeStatus.notStarted:
        return FoundationMapNodeVisual.available;
      case FoundationNodeStatus.locked:
        return FoundationMapNodeVisual.locked;
      case FoundationNodeStatus.comingSoon:
        return FoundationMapNodeVisual.coming;
    }
  }

  /// First node of a chapter that is not current and not completed — skip icon.
  static bool isChapterEntry({
    required int indexInChapter,
    required FoundationMapNodeVisual visual,
  }) {
    return indexInChapter == 0 &&
        visual != FoundationMapNodeVisual.current &&
        visual != FoundationMapNodeVisual.completed;
  }

  static String typeLabel(FoundationNodeType type) {
    switch (type) {
      case FoundationNodeType.sayIt:
        return 'Say It in English';
      case FoundationNodeType.emojiSpeak:
        return 'Emoji Speak';
      case FoundationNodeType.newWords:
        return 'New Words';
      case FoundationNodeType.describeIt:
        return 'See & Say';
      case FoundationNodeType.infoTask:
        return 'See & Say';
      case FoundationNodeType.mission:
        return 'Mission';
      case FoundationNodeType.numberChallenge:
        return 'Number Challenge';
      case FoundationNodeType.review:
        return 'Review';
      case FoundationNodeType.pronunciation:
        return 'Pronunciation';
      case FoundationNodeType.lesson:
        return 'Lesson';
      case FoundationNodeType.interactiveScenario:
        return 'Scenario';
      case FoundationNodeType.listenUp:
        return 'Listen Up';
      case FoundationNodeType.listenDrill:
        return 'Listen Up · Easy';
      case FoundationNodeType.storyBites:
        return 'Story Bites';
      case FoundationNodeType.explainIt:
        return 'Explain It';
      case FoundationNodeType.inOnAt:
        return 'In · On · At';
      case FoundationNodeType.wordCards:
        return 'Word Cards';
    }
  }

  static String durationLabel(FoundationPathNode node) {
    final minutes = node.estimatedMinutes;
    if (minutes != null && minutes > 0) return '$minutes นาที';
    final seconds = node.estimatedSeconds;
    if (seconds != null && seconds > 0) return '$seconds วินาที';
    return '5 นาที';
  }

  static String sheetActionLabel(
    FoundationMapNodeVisual visual, {
    bool unlocked = true,
  }) {
    if (!unlocked && visual != FoundationMapNodeVisual.completed) {
      return 'ยังไม่ปลดล็อก';
    }
    switch (visual) {
      case FoundationMapNodeVisual.current:
      case FoundationMapNodeVisual.available:
        return 'เริ่มเรียน';
      case FoundationMapNodeVisual.completed:
        return 'ทบทวน';
      case FoundationMapNodeVisual.locked:
      case FoundationMapNodeVisual.coming:
        return 'ยังไม่ปลดล็อก';
    }
  }

  static bool canOpen(
    FoundationMapNodeVisual visual,
    FoundationPathNode node, {
    bool unlocked = true,
  }) {
    if (!node.isPlayable) return false;
    switch (visual) {
      case FoundationMapNodeVisual.current:
      case FoundationMapNodeVisual.available:
        return unlocked;
      case FoundationMapNodeVisual.completed:
        return true;
      case FoundationMapNodeVisual.locked:
      case FoundationMapNodeVisual.coming:
        return false;
    }
  }
}
