import 'dart:math';

import 'package:banana_english/features/new_words/domain/new_words_pools.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ships the four Around Town New Words packs', () {
    const expected = {
      'new_words_places_1': ['school', 'café', 'shop'],
      'new_words_places_2': ['station', 'hospital', 'market'],
      'new_words_transport': ['bus', 'train', 'taxi'],
      'new_words_more_ways_to_go': ['car', 'walk', 'bike'],
    };

    for (final entry in expected.entries) {
      expect(NewWordsPools.hasPool(entry.key), isTrue);
      expect(
        NewWordsPools.items(entry.key).map((item) => item.answer).toList(),
        entry.value,
      );
    }
  });

  test('recallChoices always includes the target and three unique cards', () {
    final pack = NewWordsPools.items('new_words_people_around_me');
    expect(pack, hasLength(3));
    final target = pack.first;
    final choices = NewWordsPools.recallChoices(
      target,
      pack: pack,
      random: Random(7),
    );

    expect(choices, hasLength(3));
    expect(
      choices.map((item) => item.answer).toSet(),
      {'teacher', 'student', 'doctor'},
    );
    expect(choices.where((item) => item.answer == target.answer), hasLength(1));
  });
}
