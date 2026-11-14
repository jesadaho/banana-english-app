import 'dart:math';

import 'package:banana_english/features/emoji_speak/domain/emoji_speak_endless_pools.dart';
import 'package:banana_english/features/speak_card/domain/speak_card_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('classic round is 6 or 7 turns, cards grow 3 → 4 → 5', () {
    final r = Random(1);
    for (var i = 0; i < 50; i++) {
      expect(SpeakCardRules.classicTurnCount(r), inInclusiveRange(6, 7));
    }
    expect(
      [for (var t = 0; t < 7; t++) SpeakCardRules.cardsForClassicTurn(t)],
      [3, 3, 3, 4, 4, 5, 5],
    );
  });

  test('endless adds a card at 4, 10 and 18', () {
    expect(SpeakCardRules.cardsForEndlessScore(0), 3);
    expect(SpeakCardRules.cardsForEndlessScore(4), 4);
    expect(SpeakCardRules.cardsForEndlessScore(10), 5);
    expect(SpeakCardRules.cardsForEndlessScore(18), 6);
  });

  test('hint keeps first and last letter', () {
    expect(SpeakCardRules.hintFor('teacher'), 't _ _ _ _ _ r');
    expect(SpeakCardRules.hintFor('ox'), 'o _');
    expect(SpeakCardRules.hintFor(''), '');
  });

  test('dealer gives distinct words and emoji with Thai meanings', () {
    const learned = <EndlessItem>[];
    final dealer = SpeakCardDealer(
      mode: SpeakCardMode.classic,
      random: Random(7),
      learned: learned,
    );
    for (final count in [3, 4, 5]) {
      final turn = dealer.deal(count: count);
      expect(turn.cards.length, count);
      expect(turn.cards.map((c) => c.answer).toSet().length, count);
      expect(turn.cards.map((c) => c.emoji).toSet().length, count);
      expect(turn.cards.every((c) => c.meaningTh.isNotEmpty), isTrue);
      expect(turn.targetIndex, inInclusiveRange(0, count - 1));
    }
  });

  test('dealer avoids repeating a target until the deck cycles', () {
    final dealer = SpeakCardDealer(
      mode: SpeakCardMode.classic,
      random: Random(3),
      learned: const [],
    );
    final targets = [
      for (var i = 0; i < 10; i++) dealer.deal(count: 3).target.answer,
    ];
    expect(targets.toSet().length, targets.length);
  });

  test('endless brings in harder decks only at higher scores', () {
    final dealer = SpeakCardDealer(
      mode: SpeakCardMode.endless,
      random: Random(1),
      learned: const [],
    );
    final early = dealer.deckFor(0).map((c) => c.answer).toSet();
    final late = dealer.deckFor(25).map((c) => c.answer).toSet();
    expect(late.length, greaterThan(early.length));
    expect(late.containsAll(early), isTrue);
  });

  test('packs follow the Emoji Speak stages without grammar-only words', () {
    final packs = SpeakCardPack.all();
    expect(packs, isNotEmpty);
    expect(packs.first.groupTh, 'พื้นฐาน');
    for (final p in packs) {
      expect(p.items.length, greaterThanOrEqualTo(3));
      for (final item in p.items) {
        expect(item.meaningTh, isNotEmpty);
        expect(
          SpeakCardPack.excludedAnswers.contains(item.answer.toLowerCase()),
          isFalse,
          reason: '${p.id}: ${item.answer}',
        );
      }
    }
    expect(SpeakCardPack.byId(packs.first.id)?.id, packs.first.id);
    // First Contact keeps its abstract words (Live, Nice…) as memory cards.
    expect(packs.first.items.length, greaterThanOrEqualTo(12));
  });

  test('classic deals only from the chosen pack', () {
    final pack = SpeakCardPack.all()
        .firstWhere((p) => p.id.contains('animals'));
    final answers = pack.items.map((i) => i.answer).toSet();
    final dealer = SpeakCardDealer(
      mode: SpeakCardMode.classic,
      packItems: pack.items,
      random: Random(5),
      learned: const [],
    );
    for (var i = 0; i < 7; i++) {
      final turn = dealer.deal(count: SpeakCardRules.cardsForClassicTurn(i));
      expect(turn.cards.every((c) => answers.contains(c.answer)), isTrue);
    }
  });
}
