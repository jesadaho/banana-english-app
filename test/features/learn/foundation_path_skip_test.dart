import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/features/learn/domain/foundation_path.dart';

void main() {
  group('FoundationPath skip progress', () {
    test('parses skippedNodeIds and skipQuizEligible', () {
      final path = FoundationPath.fromJson({
        'pathId': 'foundation_v7',
        'version': 7,
        'chapters': [
          {
            'id': 'v7_u01',
            'number': 1,
            'emoji': '🍌',
            'titleEn': 'One',
            'titleTh': 'หนึ่ง',
            'skipQuizEligible': false,
            'items': [
              {
                'id': 'v7_u01n01',
                'code': 'u01n01',
                'titleEn': 'A',
                'titleTh': 'ก',
                'type': 'lesson',
                'countsTowardProgress': true,
                'comingSoon': false,
                'unlockAfterNodeIds': <String>[],
                'lessonId': 'greetings',
              },
            ],
          },
          {
            'id': 'v7_u02',
            'number': 2,
            'emoji': '🍌',
            'titleEn': 'Two',
            'titleTh': 'สอง',
            'skipQuizEligible': true,
            'items': [
              {
                'id': 'v7_u02n01',
                'code': 'u02n01',
                'titleEn': 'B',
                'titleTh': 'ข',
                'type': 'lesson',
                'countsTowardProgress': true,
                'comingSoon': false,
                'unlockAfterNodeIds': ['v7_u01n01'],
                'lessonId': 'introductions',
              },
            ],
          },
        ],
        'progress': {
          'completedNodeIds': <String>[],
          'skippedNodeIds': ['v7_u01n01'],
          'currentNodeId': 'v7_u02n01',
          'completedCount': 1,
          'totalCount': 2,
        },
      });

      expect(path.chapters[0].skipQuizEligible, isFalse);
      expect(path.chapters[1].skipQuizEligible, isTrue);
      expect(path.progress.skippedNodeIds, {'v7_u01n01'});
      expect(path.progress.doneNodeIds, {'v7_u01n01'});
      expect(
        path.nodeStatus(path.nodeById('v7_u01n01')!),
        FoundationNodeStatus.skipped,
      );
      expect(path.isNodeUnlocked(path.nodeById('v7_u02n01')!), isTrue);
      expect(path.isContentCompleted('v7_u01n01'), isTrue);
    });

    test('completed takes precedence over skipped for status', () {
      final path = FoundationPath.fromJson({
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
              {
                'id': 'n1',
                'code': 'n1',
                'titleEn': 'A',
                'titleTh': 'ก',
                'type': 'lesson',
                'countsTowardProgress': true,
                'comingSoon': false,
                'unlockAfterNodeIds': <String>[],
                'lessonId': 'greetings',
              },
            ],
          },
        ],
        'progress': {
          'completedNodeIds': ['n1'],
          'skippedNodeIds': ['n1'],
          'currentNodeId': null,
          'completedCount': 1,
          'totalCount': 1,
        },
      });

      expect(
        path.nodeStatus(path.nodeById('n1')!),
        FoundationNodeStatus.completed,
      );
    });
  });
}
