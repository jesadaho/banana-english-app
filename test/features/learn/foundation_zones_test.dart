import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:flutter_test/flutter_test.dart';

FoundationPathNode _node({
  required String id,
  FoundationNodeType type = FoundationNodeType.lesson,
  List<String> unlockAfter = const [],
  String? simulationId,
}) {
  return FoundationPathNode(
    id: id,
    code: id,
    titleEn: id,
    titleTh: id,
    type: type,
    countsTowardProgress: true,
    unlockAfterNodeIds: unlockAfter,
    lessonId: type == FoundationNodeType.lesson ? id : null,
    simulationId:
        type == FoundationNodeType.mission ? (simulationId ?? id) : null,
  );
}

FoundationPathChapter _chapter(int number, List<FoundationPathNode> items) {
  return FoundationPathChapter(
    id: 'ch$number',
    number: number,
    emoji: '🍌',
    titleEn: 'Chapter $number',
    titleTh: 'บท $number',
    items: items,
  );
}

FoundationPath _path({
  required List<FoundationPathChapter> chapters,
  Set<String> completed = const {},
}) {
  return FoundationPath(
    pathId: 'foundation_v7',
    version: 7,
    chapters: chapters,
    progress: FoundationPathProgress(
      completedNodeIds: completed,
      currentNodeId: null,
      completedCount: completed.length,
      totalCount:
          chapters.fold(0, (sum, chapter) => sum + chapter.items.length),
    ),
  );
}

void main() {
  test('groups 16 chapters into 2 zones of 8', () {
    final chapters = [
      for (var i = 1; i <= 16; i++) _chapter(i, [_node(id: 'c${i}n1')]),
    ];
    final zones = _path(chapters: chapters).zones;
    expect(zones, hasLength(2));
    expect(zones.map((zone) => zone.chapters.length).toList(), [8, 8]);
    expect(zones[0].firstChapterNumber, 1);
    expect(zones[0].lastChapterNumber, 8);
    expect(zones[1].number, 2);
    expect(zones[1].lastChapterNumber, 16);
    expect(zones[0].sectionTitle(english: true), 'Section 1');
    expect(zones[1].sectionTitle(english: false), 'ส่วนที่ 2');
    expect(zones[0].chaptersRangeLabel(english: true), 'Chapters 1–8');
    expect(zones[1].chaptersRangeLabel(english: false), 'บทที่ 9–16');
  });

  test('keeps a remainder zone when chapters are not a multiple of 8', () {
    final chapters = [
      for (var i = 1; i <= 10; i++) _chapter(i, [_node(id: 'c${i}n1')]),
    ];
    final zones = _path(chapters: chapters).zones;
    expect(zones, hasLength(2));
    expect(zones[0].chapters.length, 8);
    expect(zones[1].chapters.length, 2);
  });

  test('unlocks the next zone after the last-chapter boss, or via quiz', () {
    const boss = 'z1-boss';
    const nextFirst = 'z2-first';
    final chapters = [
      for (var i = 1; i <= 7; i++) _chapter(i, [_node(id: 'c${i}n1')]),
      _chapter(8, [
        _node(id: 'c8n1'),
        _node(
          id: boss,
          type: FoundationNodeType.mission,
          unlockAfter: ['c8n1'],
          simulationId: 'sim-boss',
        ),
      ]),
      _chapter(9, [
        _node(
          id: nextFirst,
          unlockAfter: [boss],
        ),
      ]),
      for (var i = 10; i <= 16; i++) _chapter(i, [_node(id: 'c${i}n1')]),
    ];
    final locked = _path(chapters: chapters);
    expect(locked.zones, hasLength(2));
    expect(locked.zones[0].bossNode?.id, boss);
    expect(locked.isZoneUnlocked(locked.zones[0]), isTrue);
    expect(locked.isZoneUnlocked(locked.zones[1]), isFalse);
    expect(locked.isNodeUnlocked(locked.nodeById(nextFirst)!), isFalse);

    final beaten = _path(chapters: chapters, completed: {boss});
    expect(beaten.isZoneUnlocked(beaten.zones[1]), isTrue);
    expect(beaten.isNodeUnlocked(beaten.nodeById(nextFirst)!), isTrue);

    expect(
      locked.isZoneUnlocked(
        locked.zones[1],
        quizUnlockedZoneNumbers: {2},
      ),
      isTrue,
    );
    expect(
      locked.isNodeUnlocked(
        locked.nodeById(nextFirst)!,
        quizUnlockedZoneNumbers: {2},
      ),
      isTrue,
    );
  });

  test('resumes after the furthest finished node, not a leftover Section 1 row', () {
    const leftover = 'c1-leftover';
    const boss = 'z1-boss';
    const nextFirst = 'z2-first';
    const nextSecond = 'z2-second';
    final chapters = [
      _chapter(1, [_node(id: leftover)]),
      for (var i = 2; i <= 7; i++) _chapter(i, [_node(id: 'c${i}n1')]),
      _chapter(8, [
        _node(
          id: boss,
          type: FoundationNodeType.mission,
          unlockAfter: ['c7n1'],
          simulationId: 'sim-boss',
        ),
      ]),
      _chapter(9, [
        _node(id: nextFirst, unlockAfter: [boss]),
        _node(id: nextSecond, unlockAfter: [nextFirst]),
      ]),
    ];
    final path = _path(
      chapters: chapters,
      completed: {boss, nextFirst},
    );
    expect(path.nextPlayableCoreNodeId(), nextSecond);
    expect(path.nextPlayableCoreNodeId(), isNot(leftover));
    expect(path.zoneForNode(path.nextPlayableCoreNodeId()!)?.number, 2);
  });

  test('does not rewind to a leftover Section 1 chapter after Section 2 ends', () {
    const leftover = 'c1-leftover';
    const boss = 'z1-boss';
    const nextFirst = 'z2-first';
    const nextLast = 'z2-last';
    final chapters = [
      _chapter(1, [_node(id: leftover)]),
      for (var i = 2; i <= 7; i++) _chapter(i, [_node(id: 'c${i}n1')]),
      _chapter(8, [
        _node(
          id: boss,
          type: FoundationNodeType.mission,
          unlockAfter: ['c7n1'],
          simulationId: 'sim-boss',
        ),
      ]),
      _chapter(9, [
        _node(id: nextFirst, unlockAfter: [boss]),
        _node(id: nextLast, unlockAfter: [nextFirst]),
      ]),
    ];
    final path = _path(
      chapters: chapters,
      completed: {boss, nextFirst, nextLast},
    );
    expect(path.nextPlayableCoreNodeId(), nextLast);
    expect(path.nextPlayableCoreNodeId(), isNot(leftover));
    expect(path.zoneForNode(path.nextPlayableCoreNodeId()!)?.number, 2);
  });

  test('a zone whose first node has no prerequisite is open without the boss', () {
    final chapters = [
      for (var i = 1; i <= 7; i++) _chapter(i, [_node(id: 'c${i}n1')]),
      _chapter(8, [
        _node(id: 'c8n1'),
        _node(id: 'z1-boss', unlockAfter: ['c8n1']),
      ]),
      _chapter(9, [_node(id: 'z2-first')]),
    ];
    final path = _path(chapters: chapters);
    expect(path.zones[0].bossNode?.id, 'z1-boss');
    expect(path.isZoneUnlocked(path.zones[1]), isTrue);
    expect(path.isNodeUnlocked(path.nodeById('z2-first')!), isTrue);
  });
}
