import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/features/learn/domain/foundation_path.dart';

Map<String, dynamic> _node(String id, List<String> after) => {
      'id': id,
      'code': id,
      'titleEn': id,
      'titleTh': id,
      'type': 'lesson',
      'countsTowardProgress': true,
      'comingSoon': false,
      'unlockAfterNodeIds': after,
      'lessonId': id,
    };

FoundationPath _path({List<String> placementUnlocked = const []}) =>
    FoundationPath.fromJson({
      'pathId': 'foundation_v7',
      'version': 7,
      'chapters': [
        {
          'id': 'v7_u01',
          'number': 1,
          'emoji': '🍌',
          'titleEn': 'One',
          'titleTh': 'หนึ่ง',
          'items': [
            _node('v7_u01n01', []),
            _node('v7_u01n02', ['v7_u01n01']),
          ],
        },
        {
          'id': 'v7_u02',
          'number': 2,
          'emoji': '🍌',
          'titleEn': 'Two',
          'titleTh': 'สอง',
          'items': [
            _node('v7_u02n01', ['v7_u01n02']),
            _node('v7_u02n02', ['v7_u02n01']),
          ],
        },
      ],
      'progress': {
        'completedNodeIds': <String>[],
        'placementUnlockedNodeIds': placementUnlocked,
        'currentNodeId': 'v7_u02n01',
        'completedCount': 0,
        'totalCount': 4,
      },
    });

FoundationPath _nineChapters() {
  final chapters = <Map<String, dynamic>>[];
  String? prev;
  for (var n = 1; n <= 9; n++) {
    final id = 'v7_u0${n}n01';
    chapters.add({
      'id': 'v7_u0$n',
      'number': n,
      'emoji': '🍌',
      'titleEn': 'Ch$n',
      'titleTh': 'บท $n',
      'items': [_node(id, prev == null ? [] : [prev])],
    });
    prev = id;
  }
  return FoundationPath.fromJson({
    'pathId': 'foundation_v7',
    'version': 7,
    'chapters': chapters,
    'progress': {
      'completedNodeIds': <String>[],
      'currentNodeId': 'v7_u01n01',
      'completedCount': 0,
      'totalCount': 9,
    },
  });
}

void main() {
  test('Seed++ entry at Ch9 opens Section 2 without playing the boss', () {
    final path = _nineChapters().withDebugPlacementEntry('v7_u09n01');
    final zone2 = path.zoneByNumber(2)!;
    expect(path.isZoneUnlocked(zone2), isTrue);
    expect(path.isNodeUnlocked(path.nodeById('v7_u09n01')!), isTrue);
    expect(path.nextPlayableCoreNodeId(), 'v7_u09n01');
    // Without placement, Section 2 stays locked behind the Ch8 boss.
    expect(_nineChapters().isZoneUnlocked(zone2), isFalse);
  });

  test('Level Test entry is the next stage, not chapter 1', () {
    final path = _path(placementUnlocked: ['v7_u01n01', 'v7_u01n02']);
    expect(path.nextPlayableCoreNodeId(), 'v7_u02n01');
  });

  test('no placement: starts at chapter 1', () {
    expect(_path().nextPlayableCoreNodeId(), 'v7_u01n01');
  });

  test('debug placement entry mirrors the API unlock prefix', () {
    final path = _path().withDebugPlacementEntry('v7_u02n01');
    expect(path.progress.placementUnlockedNodeIds, {'v7_u01n01', 'v7_u01n02'});
    expect(path.progress.currentNodeId, 'v7_u02n01');
    expect(path.nextPlayableCoreNodeId(), 'v7_u02n01');
    expect(path.isNodeUnlocked(path.nodeById('v7_u02n01')!), isTrue);
  });

  test('stages before the Level Test entry show as passed', () {
    final path = _path(placementUnlocked: ['v7_u01n01', 'v7_u01n02']);
    expect(
      path.nodeStatus(path.nodeById('v7_u01n01')!),
      FoundationNodeStatus.skipped,
    );
    expect(
      path.nodeStatus(path.nodeById('v7_u02n01')!),
      isNot(FoundationNodeStatus.skipped),
    );
    // Not counted as finished, so the first-time Path tutorial still shows.
    expect(path.progress.doneNodeIds, isEmpty);
  });
}
