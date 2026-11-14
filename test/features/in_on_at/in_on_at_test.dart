import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/features/in_on_at/domain/in_on_at_content.dart';
import 'package:banana_english/features/in_on_at/domain/in_on_at_item.dart';
import 'package:banana_english/features/in_on_at/domain/in_on_at_match.dart';

InOnAtItem _item(String answer, String word) => InOnAtItem(
      id: 'x',
      topic: 'time',
      prompt: '___ $word.',
      word: word,
      answer: answer,
      level: 1,
      trap: false,
      category: '',
      reasonTh: '',
      sentence: '___ $word.',
    );

void main() {
  group('evaluateInOnAt', () {
    test('right preposition', () {
      expect(evaluateInOnAt('In July.', _item('in', 'July')).kind,
          InOnAtVerdictKind.correct);
      expect(
        evaluateInOnAt('the book is on the table', _item('on', 'the table'))
            .kind,
        InOnAtVerdictKind.correct,
      );
    });

    test('wrong preposition is wrong, not fuzzy-passed', () {
      final v = evaluateInOnAt('in Monday', _item('on', 'Monday'));
      expect(v.kind, InOnAtVerdictKind.wrong);
      expect(v.heardPrep, 'in');
    });

    test('only the word → ask again', () {
      expect(evaluateInOnAt('July', _item('in', 'July')).kind,
          InOnAtVerdictKind.noPreposition);
    });

    test('STT aliases', () {
      expect(evaluateInOnAt('add night', _item('at', 'night')).kind,
          InOnAtVerdictKind.correct);
    });
  });

  group('deal', () {
    for (final topic in ['time', 'place', 'mix']) {
      test('$topic: 7 items, 2-3 each, 2+ traps', () {
        for (var seed = 0; seed < 30; seed++) {
          final deal = InOnAtContent.deal(topic, random: Random(seed));
          expect(deal.length, 7);
          for (final a in InOnAtContent.answers) {
            expect(deal.where((d) => d.answer == a).length, inInclusiveRange(2, 3));
          }
          expect(deal.where((d) => d.trap).length, greaterThanOrEqualTo(2));
          expect(deal.map((d) => d.id).toSet().length, 7);
        }
      });
    }
  });
}
