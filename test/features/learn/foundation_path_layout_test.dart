import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/learn/presentation/widgets/foundation_map/foundation_path_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('layoutFor matches foundation-path.html pathPatterns', () {
    final points = FoundationPathLayout.layoutFor(1, 5);
    expect(points, hasLength(5));
    expect(points[0].x, 251); // round(380 * 0.66)
    expect(points[0].y, 50);
    expect(points[1].x, 190); // round(380 * 0.50)
    expect(points[1].y, 150);
    expect(points[2].x, 106); // round(380 * 0.28)
    expect(points[2].y, 250);
  });

  test('layoutFor repeats the chapter pattern when longer than the template',
      () {
    final points = FoundationPathLayout.layoutFor(1, 6);
    expect(points[5].x, points[0].x);
    expect(points[5].y, 50 + 5 * 100);
  });

  test('pathHeightFor scales the demo height by mapScale and pathYScale', () {
    const scale =
        FoundationPathLayout.mapScale * FoundationPathLayout.pathYScale;
    const offset = FoundationPathLayout.pathYOffset;
    expect(FoundationPathLayout.pathHeightFor(1), 485 * scale + offset);
    expect(FoundationPathLayout.pathHeightFor(4), 485 * scale + offset);
    expect(FoundationPathLayout.pathHeightFor(5), 520 * scale + offset);
    expect(FoundationPathLayout.pathHeightFor(6), 620 * scale + offset);
  });

  test('screenOffset shrinks path coordinates by mapScale', () {
    const point = FoundationPathPoint(x: 190, y: 50);
    final offset = FoundationPathLayout.screenOffset(
      point: point,
      pathWidth: 380,
    );
    expect(offset.dx, 190);
    expect(
      offset.dy,
      50 * FoundationPathLayout.mapScale * FoundationPathLayout.pathYScale +
          FoundationPathLayout.pathYOffset,
    );
    expect(
      FoundationPathLayout.nodeSize,
      72 * FoundationPathLayout.mapScale * FoundationPathLayout.nodeScale,
    );
  });

  test('trailPath starts at the first point and has a cubic per step', () {
    final points = FoundationPathLayout.layoutFor(1, 3);
    final path = FoundationPathLayout.trailPath(points);
    expect(path.getBounds().top, points.first.y);
    expect(path.getBounds().bottom, points.last.y);
    expect(
      FoundationPathLayout.trailPathUntil(points, 0).getBounds().longestSide,
      0,
    );
  });

  test('visualFor maps nodeStatus and current highlight', () {
    expect(
      FoundationPathLayout.visualFor(
        status: FoundationNodeStatus.completed,
        isCurrent: false,
      ),
      FoundationMapNodeVisual.completed,
    );
    expect(
      FoundationPathLayout.visualFor(
        status: FoundationNodeStatus.skipped,
        isCurrent: false,
      ),
      FoundationMapNodeVisual.completed,
    );
    expect(
      FoundationPathLayout.visualFor(
        status: FoundationNodeStatus.notStarted,
        isCurrent: true,
      ),
      FoundationMapNodeVisual.current,
    );
    expect(
      FoundationPathLayout.visualFor(
        status: FoundationNodeStatus.inProgress,
        isCurrent: false,
      ),
      FoundationMapNodeVisual.available,
    );
    expect(
      FoundationPathLayout.visualFor(
        status: FoundationNodeStatus.comingSoon,
        isCurrent: false,
      ),
      FoundationMapNodeVisual.coming,
    );
    expect(
      FoundationPathLayout.visualFor(
        status: FoundationNodeStatus.locked,
        isCurrent: false,
      ),
      FoundationMapNodeVisual.locked,
    );
  });

  test('sheet CTA and canOpen follow unlock rules', () {
    const locked = FoundationPathNode(
      id: 'greetings',
      code: 'a',
      titleEn: 'Greetings',
      titleTh: 'ทักทาย',
      type: FoundationNodeType.lesson,
      countsTowardProgress: true,
      unlockAfterNodeIds: [],
      lessonId: 'greetings',
    );
    expect(
      FoundationPathLayout.sheetActionLabel(FoundationMapNodeVisual.locked),
      'ยังไม่ปลดล็อก',
    );
    expect(
      FoundationPathLayout.canOpen(FoundationMapNodeVisual.locked, locked),
      isFalse,
    );
    expect(
      FoundationPathLayout.canOpen(FoundationMapNodeVisual.current, locked),
      isTrue,
    );
    expect(
      FoundationPathLayout.canOpen(
        FoundationMapNodeVisual.available,
        FoundationPathNode(
          id: 'soon',
          code: 'soon',
          titleEn: 'Soon',
          titleTh: 'เร็ว ๆ นี้',
          type: FoundationNodeType.describeIt,
          countsTowardProgress: true,
          unlockAfterNodeIds: [],
          comingSoon: true,
        ),
      ),
      isFalse,
    );
  });

  test('isChapterEntry is the first unfinished node of a chapter', () {
    expect(
      FoundationPathLayout.isChapterEntry(
        indexInChapter: 0,
        visual: FoundationMapNodeVisual.locked,
      ),
      isTrue,
    );
    expect(
      FoundationPathLayout.isChapterEntry(
        indexInChapter: 0,
        visual: FoundationMapNodeVisual.coming,
      ),
      isTrue,
    );
    expect(
      FoundationPathLayout.isChapterEntry(
        indexInChapter: 0,
        visual: FoundationMapNodeVisual.current,
      ),
      isFalse,
    );
    expect(
      FoundationPathLayout.isChapterEntry(
        indexInChapter: 0,
        visual: FoundationMapNodeVisual.completed,
      ),
      isFalse,
    );
    expect(
      FoundationPathLayout.isChapterEntry(
        indexInChapter: 1,
        visual: FoundationMapNodeVisual.locked,
      ),
      isFalse,
    );
  });

  test('jumped current node stays locked until unlocked', () {
    const node = FoundationPathNode(
      id: 'ch2',
      code: 'ch2',
      titleEn: 'Polite',
      titleTh: 'สุภาพ',
      type: FoundationNodeType.lesson,
      countsTowardProgress: true,
      unlockAfterNodeIds: ['ch1'],
    );
    expect(
      FoundationPathLayout.canOpen(
        FoundationMapNodeVisual.current,
        node,
        unlocked: false,
      ),
      isFalse,
    );
    expect(
      FoundationPathLayout.sheetActionLabel(
        FoundationMapNodeVisual.current,
        unlocked: false,
      ),
      'ยังไม่ปลดล็อก',
    );
  });

  test('chapter palettes loop yellow, blue, pink', () {
    expect(
      FoundationChapterPalette.forNumber(1).face,
      FoundationChapterPalette.yellow.face,
    );
    expect(
      FoundationChapterPalette.forNumber(2).face,
      FoundationChapterPalette.blue.face,
    );
    expect(
      FoundationChapterPalette.forNumber(3).face,
      FoundationChapterPalette.pink.face,
    );
    expect(
      FoundationChapterPalette.forNumber(4),
      FoundationChapterPalette.forNumber(1),
    );
    expect(
      FoundationChapterPalette.forNumber(16),
      FoundationChapterPalette.blue,
    );
    expect(
      FoundationChapterPalette.forNumber(4, adventure: true),
      FoundationChapterPalette.purple,
    );
    expect(
      FoundationChapterPalette.forNumber(8, adventure: true),
      FoundationChapterPalette.purple,
    );
    expect(
      FoundationChapterPalette.forNumber(5, adventure: true),
      FoundationChapterPalette.blue,
    );
  });

  test('chapter boss nodes use conversation node size', () {
    const emoji = FoundationPathNode(
      id: 'v7_u05n06',
      code: '5.6',
      titleEn: 'What’s in the Bag?',
      titleTh: 'ในกระเป๋ามีอะไร?',
      type: FoundationNodeType.emojiSpeak,
      countsTowardProgress: true,
      unlockAfterNodeIds: [],
      poolId: 'fnd_v7_u05n06',
    );
    const conversation = FoundationPathNode(
      id: 'v7_u02n04',
      code: '2.4',
      titleEn: 'Help Me Understand',
      titleTh: 'ช่วยอธิบายหน่อย',
      type: FoundationNodeType.mission,
      countsTowardProgress: true,
      unlockAfterNodeIds: [],
      simulationId: 'foundation_v7_u02n04',
    );
    expect(
      FoundationPathLayout.nodeSizeFor(emoji),
      FoundationPathLayout.nodeSize,
    );
    expect(
      FoundationPathLayout.nodeSizeFor(emoji, isChapterBoss: true),
      FoundationPathLayout.missionNodeSize,
    );
    expect(
      FoundationPathLayout.nodeSizeFor(conversation),
      FoundationPathLayout.missionNodeSize,
    );
  });

  test('V7 conversation nodes with a simulationId are playable', () {
    final node = FoundationPathNode.fromJson({
      'id': 'v7_u02n04',
      'code': '2.4',
      'titleEn': 'Help Me Understand',
      'type': 'mission',
      'nodeType': 'conversation',
      'comingSoon': false,
      'countsTowardProgress': true,
      'unlockAfterNodeIds': <String>[],
      'simulationId': 'foundation_v7_u02n04',
    });
    expect(node.type, FoundationNodeType.mission);
    expect(node.isPlayable, isTrue);
    expect(
      FoundationPath.routeForNode(node),
      '/mission/foundation_v7_u02n04',
    );
  });

  test('pronunciation nodes keep a dedicated type and label', () {
    expect(
      foundationNodeTypeFromApi('pronunciation'),
      FoundationNodeType.pronunciation,
    );
    expect(
      FoundationPathLayout.typeLabel(FoundationNodeType.pronunciation),
      'Pronunciation',
    );
    expect(
      FoundationPathNode.fromJson({
        'id': 'u02n04',
        'code': '4',
        'titleEn': 'Catch It Slowly',
        'type': 'lesson',
        'nodeType': 'pronunciation',
        'countsTowardProgress': true,
        'unlockAfterNodeIds': <String>[],
      }).type,
      FoundationNodeType.pronunciation,
    );
  });

  test('new words nodes parse, label, and route to the demo game', () {
    expect(
      foundationNodeTypeFromApi('new_words'),
      FoundationNodeType.newWords,
    );
    expect(
      FoundationPathLayout.typeLabel(FoundationNodeType.newWords),
      'New Words',
    );
    final node = FoundationPathNode.fromJson({
      'id': 'new_words_demo',
      'code': 'NW',
      'titleEn': 'New Words',
      'type': 'new_words',
      'nodeType': 'new_words',
      'comingSoon': false,
      'countsTowardProgress': true,
      'unlockAfterNodeIds': <String>[],
      'poolId': 'new_words_demo',
    });
    expect(node.type, FoundationNodeType.newWords);
    expect(node.isPlayable, isTrue);
    expect(node.mapIconAsset(), 'assets/images/new_words/game_icon.webp');
    expect(
      FoundationPath.routeForNode(node),
      '/learn/new-words/new_words_demo/intro',
    );
    final howIFeel = FoundationPathNode.fromJson({
      'id': 'v7_u03n07',
      'code': '3.1',
      'titleEn': 'How I Feel',
      'titleTh': 'ความรู้สึกของฉัน',
      'type': 'new_words',
      'nodeType': 'new_words',
      'comingSoon': false,
      'countsTowardProgress': true,
      'unlockAfterNodeIds': <String>[],
      'poolId': 'new_words_how_i_feel',
    });
    expect(howIFeel.isPlayable, isTrue);
    expect(
      FoundationPath.routeForNode(howIFeel),
      '/learn/new-words/new_words_how_i_feel/intro',
    );
  });
}
