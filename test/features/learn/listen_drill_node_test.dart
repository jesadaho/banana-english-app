import 'package:banana_english/features/clips/domain/clip_dictation.dart';
import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('listen_drill nodes are optional and open the Listen Up (easy) drill', () {
    final node = FoundationPathNode.fromJson({
      'id': 'v7_u02_ld',
      'code': '2.L',
      'titleEn': 'Listen Up',
      'titleTh': 'ฝึกฟัง',
      'type': 'listen_drill',
      'nodeType': 'listen_drill',
      'countsTowardProgress': false,
      'optional': true,
      'unlockAfterNodeIds': ['v7_u02n05'],
      'poolId': 'listen_drill_v7_u02',
    });
    expect(node.type, FoundationNodeType.listenDrill);
    expect(node.optional, isTrue);
    expect(node.isPlayable, isTrue);
    expect(
      FoundationPath.routeForNode(node),
      '/learn/listen-drill/listen_drill_v7_u02/intro',
    );
    expect(node.mapEmoji(), '🎧');
  });

  test('drill word bank is never dealt already in sentence order', () {
    for (var seed = 0; seed < 40; seed++) {
      final ex = DictationExercise.fromText(
        'Is this your student card?',
        seed: seed,
        level: 'A1',
        avoidOriginalOrder: true,
      );
      expect(ex.bank.length, 5);
      expect(
        ex.bank.map(dictationCore).join(' '),
        isNot('is this your student card'),
      );
    }
  });
}
