import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/learn/domain/learn_chapters.dart';
import 'package:flutter_test/flutter_test.dart';

FoundationPathNode _node({
  required String id,
  List<String> unlockAfter = const [],
}) {
  return FoundationPathNode(
    id: id,
    code: id,
    titleEn: id,
    titleTh: id,
    type: FoundationNodeType.lesson,
    countsTowardProgress: true,
    unlockAfterNodeIds: unlockAfter,
    lessonId: id,
  );
}

/// A2 opens chapters 9 / 17 / 25 with no prerequisite, like the real catalog.
FoundationPath _a2Path({Set<String> completed = const {}}) {
  final chapters = <FoundationPathChapter>[];
  for (var number = 1; number <= 32; number++) {
    final id = 'a2_c${number.toString().padLeft(2, '0')}n01';
    final openStart = number == 9 || number == 17 || number == 25;
    final prev = number == 1 || openStart
        ? <String>[]
        : ['a2_c${(number - 1).toString().padLeft(2, '0')}n01'];
    chapters.add(
      FoundationPathChapter(
        id: 'a2_c${number.toString().padLeft(2, '0')}',
        number: number,
        emoji: '🧭',
        titleEn: 'Chapter $number',
        titleTh: 'บท $number',
        items: [_node(id: id, unlockAfter: prev)],
      ),
    );
  }
  return FoundationPath(
    pathId: 'adventure_a2',
    version: 1,
    chapters: chapters,
    progress: FoundationPathProgress(
      completedNodeIds: completed,
      currentNodeId: null,
      completedCount: completed.length,
      totalCount: chapters.length,
    ),
  );
}

/// Chapter 8 ends with Nina's interview leftover; Chapter 9 has 9.1 then 9.2.
FoundationPath _a2CafePath({Set<String> completed = const {}}) {
  final chapters = <FoundationPathChapter>[];
  for (var number = 1; number <= 32; number++) {
    final prev =
        'a2_c${(number - 1).toString().padLeft(2, '0')}n01';
    final openStart = number == 9 || number == 17 || number == 25;
    late final List<FoundationPathNode> items;
    if (number == 8) {
      items = [
        _node(id: 'a2_c08n01', unlockAfter: [prev]),
        FoundationPathNode(
          id: 'a2_c08n10',
          code: '8.10',
          titleEn: 'After School with Nina',
          titleTh: 'หลังเลิกเรียนกับ Nina',
          type: FoundationNodeType.interactiveScenario,
          countsTowardProgress: true,
          unlockAfterNodeIds: const ['a2_c08n01'],
          scenarioId: 'a2_c08n10',
        ),
      ];
    } else if (number == 9) {
      items = [
        _node(id: 'a2_c09n01'),
        _node(id: 'a2_c09n02', unlockAfter: const ['a2_c09n01']),
      ];
    } else {
      items = [
        _node(
          id: 'a2_c${number.toString().padLeft(2, '0')}n01',
          unlockAfter: number == 1 || openStart ? const [] : [prev],
        ),
      ];
    }
    chapters.add(
      FoundationPathChapter(
        id: 'a2_c${number.toString().padLeft(2, '0')}',
        number: number,
        emoji: '🧭',
        titleEn: 'Chapter $number',
        titleTh: 'บท $number',
        items: items,
      ),
    );
  }
  return FoundationPath(
    pathId: 'adventure_a2',
    version: 1,
    chapters: chapters,
    progress: FoundationPathProgress(
      completedNodeIds: completed,
      currentNodeId: null,
      completedCount: completed.length,
      totalCount: 34,
    ),
  );
}

void main() {
  tearDown(() {
    setActiveFoundationPath(null);
    clearActiveCoursePaths();
  });

  test('groups 32 A2 chapters into 4 open sections of 8', () {
    final path = _a2Path();
    expect(path.zones, hasLength(4));
    expect(path.zones.map((zone) => zone.chapters.length).toList(), [8, 8, 8, 8]);
    expect(path.isZoneUnlocked(path.zones[1]), isTrue);
    expect(path.isZoneUnlocked(path.zones[2]), isTrue);
    expect(path.isZoneUnlocked(path.zones[3]), isTrue);
    expect(path.isNodeUnlocked(path.nodeById('a2_c09n01')!), isTrue);
    expect(path.isNodeUnlocked(path.nodeById('a2_c17n01')!), isTrue);
  });

  test('A2 resume stays in Section 2 when Section 1 still has a leftover', () {
    final path = _a2Path(completed: {'a2_c09n01'});
    expect(path.nextPlayableCoreNodeId(), 'a2_c10n01');
    expect(path.nextPlayableCoreNodeId(), isNot('a2_c01n01'));
    expect(path.zoneForNode(path.nextPlayableCoreNodeId()!)?.number, 2);
    expect(path.preferredResumeZoneNumber('a2_c02n01'), 2);
  });

  test('back from the next Section 2 intro pins that node, not a leftover', () {
    final path = _a2Path(completed: {'a2_c09n01'});
    setActiveCoursePath(path);
    pinLearnPathZoneForContent('a2_c10n01');
    expect(takePinnedLearnPathZone('adventure_a2'), 2);
    expect(takePinnedLearnPathNode('adventure_a2'), 'a2_c10n01');
    expect(path.nextPlayableCoreNodeId(), isNot('a2_c01n01'));
  });

  test('after 9.1 resume is 9.2, not leftover Section 1 interview', () {
    final path = _a2CafePath(completed: {'a2_c09n01'});
    expect(path.nextPlayableCoreNodeId(), 'a2_c09n02');
    expect(path.nextPlayableCoreNodeId(), isNot('a2_c08n10'));
    expect(path.nextPathItemAfter('a2_c09n01')?.id, 'a2_c09n02');
  });

  test('just-finished 9.1 still resumes 9.2 before the cache updates', () {
    final path = _a2CafePath();
    setActiveCoursePath(path);
    markLearnPathNodeCompleted('a2_c09n01');
    expect(path.nextPlayableCoreNodeId(), 'a2_c09n02');
    expect(path.nextPlayableCoreNodeId(), isNot('a2_c08n10'));
  });

  test('finishing 9.1 resumes 9.2 even when a later interview is done', () {
    // Final Interview at the very end was played earlier (out of order).
    final path = _a2Path(completed: {'a2_c32n01'});
    setActiveCoursePath(path);
    expect(path.nextPlayableCoreNodeId(), 'a2_c32n01');

    markLearnPathNodeCompleted('a2_c09n01');
    expect(path.nextPlayableCoreNodeId(), 'a2_c10n01');
    expect(path.nextPlayableCoreNodeId(), isNot('a2_c32n01'));
  });

  test('server lastCompletedNodeId beats an earlier-played interview', () {
    final base = _a2Path(completed: {'a2_c32n01', 'a2_c09n01'});
    final path = FoundationPath(
      pathId: base.pathId,
      version: base.version,
      chapters: base.chapters,
      progress: FoundationPathProgress(
        completedNodeIds: base.progress.completedNodeIds,
        currentNodeId: null,
        completedCount: 2,
        totalCount: base.progress.totalCount,
        lastCompletedNodeId: 'a2_c09n01',
      ),
    );
    expect(path.nextPlayableCoreNodeId(), 'a2_c10n01');
  });

  test('lastCompletedNodeId is read from the API payload', () {
    final progress = FoundationPathProgress.fromJson({
      'completedNodeIds': ['a2_c09n01'],
      'lastCompletedNodeId': 'a2_c09n01',
    });
    expect(progress.lastCompletedNodeId, 'a2_c09n01');
  });

  test('resume after restart uses the saved last-finished node', () {
    // App relaunch: 9.1 is in the API payload, interview done earlier.
    final path = _a2Path(completed: {'a2_c32n01', 'a2_c09n01'});
    setActiveCoursePath(path);
    restoreLastCompletedLearnPathNode('a2_c09n01');
    expect(path.nextPlayableCoreNodeId(), 'a2_c10n01');
  });

  test('A2 resume stays in Section 3 when earlier sections have leftovers', () {
    final path = _a2Path(completed: {'a2_c17n01'});
    expect(path.nextPlayableCoreNodeId(), 'a2_c18n01');
    expect(path.zoneForNode(path.nextPlayableCoreNodeId()!)?.number, 3);
  });

  test('A2 does not rewind to leftover Section 1 after the last chapter', () {
    final path = _a2Path(completed: {'a2_c32n01'});
    expect(path.nextPlayableCoreNodeId(), 'a2_c32n01');
    expect(path.nextPlayableCoreNodeId(), isNot('a2_c01n01'));
    expect(path.zoneForNode(path.nextPlayableCoreNodeId()!)?.number, 4);
  });

  test('A2 continue looks forward on the A2 path, not Foundation Chapter 1', () {
    final foundation = FoundationPath(
      pathId: 'foundation_v7',
      version: 7,
      chapters: [
        FoundationPathChapter(
          id: 'v7_u01',
          number: 1,
          emoji: '🍌',
          titleEn: 'One',
          titleTh: 'หนึ่ง',
          items: [_node(id: 'v7_u01n01')],
        ),
      ],
      progress: const FoundationPathProgress(
        completedNodeIds: {},
        currentNodeId: 'v7_u01n01',
        completedCount: 0,
        totalCount: 1,
      ),
    );
    final a2 = _a2Path(completed: {'a2_c09n01'});
    setActiveFoundationPath(foundation);
    setActiveCoursePath(a2);

    expect(activeLearnPathFor('a2_c09n01')?.pathId, 'adventure_a2');
    expect(LearnChapters.nextInChapter('a2_c09n01')?.id, 'a2_c10n01');
    expect(a2.nextPathItemAfter('a2_c09n01')?.id, 'a2_c10n01');
  });
}
