import 'dart:math';

import 'package:banana_english/features/describe_it/data/describe_it_deal_prep.dart';
import 'package:banana_english/features/describe_it/domain/describe_it_item.dart';
import 'package:flutter_test/flutter_test.dart';

DescribeItItem _item(String id, {String? hint}) => DescribeItItem(
      id: id,
      promptTh: id,
      answerEn: id,
      imageUrl: 'https://example.com/$id.webp',
      hintEn: hint,
    );

void main() {
  final items = [
    _item('a', hint: 'Say: I have a bag.'),
    for (final id in ['b', 'c', 'd', 'e', 'f']) _item(id),
  ];

  test('keeps the hinted card first and every card exactly once', () {
    for (var seed = 0; seed < 20; seed++) {
      final dealt = shuffleDescribeItDeal(items, random: Random(seed));
      expect(dealt.first.id, 'a');
      expect(dealt.map((i) => i.id).toSet(), items.map((i) => i.id).toSet());
      expect(dealt, hasLength(items.length));
    }
  });

  test('varies the order of the remaining cards between plays', () {
    final orders = {
      for (var seed = 0; seed < 20; seed++)
        shuffleDescribeItDeal(items, random: Random(seed))
            .map((i) => i.id)
            .join(),
    };
    expect(orders.length, greaterThan(1));
  });
}
