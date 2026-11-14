import 'dart:math';

import 'package:banana_english/features/emoji_speak/domain/emoji_speak_endless_pools.dart';
import 'package:banana_english/features/emoji_speak/domain/emoji_speak_endless_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Emoji Speak Endless tiers', () {
    test('first 5 rounds deal only the starter deck', () {
      for (var score = 0; score < 5; score++) {
        expect(
          EmojiSpeakEndlessRules.tiersForScore(score),
          [EndlessPoolTier.starter],
        );
      }
    });

    test('challenge words wait until score 21', () {
      expect(EmojiSpeakEndlessRules.tiersForScore(5), [EndlessPoolTier.learned]);
      expect(EmojiSpeakEndlessRules.tiersForScore(20), [EndlessPoolTier.learned]);
      expect(
        EmojiSpeakEndlessRules.tiersForScore(21),
        contains(EndlessPoolTier.challenge),
      );
      expect(
        EmojiSpeakEndlessRules.tiersForScore(31),
        [EndlessPoolTier.challenge, EndlessPoolTier.expert],
      );
    });

    test('opening deals come from the starter deck', () {
      final starterAnswers =
          EmojiSpeakEndlessPools.starter.map((i) => i.answer).toSet();
      final learned = EmojiSpeakEndlessPools.allLearnedPacks();
      final rng = Random(7);
      for (var i = 0; i < 20; i++) {
        final item = EmojiSpeakEndlessPools.dealNext(
          score: 0,
          learned: learned,
          random: rng,
        );
        expect(starterAnswers, contains(item.answer));
        expect(item.meaningTh, isNotEmpty);
      }
    });

    test('learned deck drops words one emoji cannot show', () {
      final learned = EmojiSpeakEndlessPools.allLearnedPacks()
          .map((i) => i.answer.toLowerCase())
          .toSet();
      for (final word in ['is', 'live', 'am', 'myself', 'o']) {
        expect(learned, isNot(contains(word)));
      }
      expect(learned, isNotEmpty);
    });
  });
}
