import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('word_cards nodes are optional reviews that open Word Cards', () {
    final node = FoundationPathNode.fromJson({
      'id': 'v7_u04_wc',
      'code': '4.R',
      'titleEn': 'Word Cards',
      'titleTh': 'ทวนคำศัพท์',
      'type': 'word_cards',
      'nodeType': 'word_cards',
      'countsTowardProgress': false,
      'optional': true,
      'unlockAfterNodeIds': ['v7_u04n05'],
      'poolId': 'word_cards_v7_u04',
    });
    expect(node.type, FoundationNodeType.wordCards);
    expect(node.optional, isTrue);
    expect(node.countsTowardProgress, isFalse);
    expect(node.isPlayable, isTrue);
    expect(
      FoundationPath.routeForNode(node),
      '/learn/word-cards/word_cards_v7_u04',
    );
    expect(node.mapIconAsset(), 'assets/images/speak_card/game_icon.webp');
  });
}
