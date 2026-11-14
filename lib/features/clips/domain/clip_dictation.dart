import 'dart:math' as math;

import 'clip_models.dart';

/// One dictation slot: a word that's shown, or a blank to fill from the bank.
class DictationSlot {
  const DictationSlot({required this.word, required this.hidden});

  final String word;
  final bool hidden;

  /// Dots = letter count (Parroto style), punctuation excluded; capped so a
  /// long word doesn't take a whole row.
  String get dots => '•' * dictationCore(word).length.clamp(1, 10);
}

/// Lower-case letters/digits/apostrophes only: "Latte," == "latte".
String dictationCore(String word) =>
    word.toLowerCase().replaceAll(RegExp(r"[^a-z0-9']"), '');

class DictationExercise {
  DictationExercise._(this.slots, this.bank);

  final List<DictationSlot> slots;

  /// Exactly the hidden words, shuffled (stable per sentence).
  final List<String> bank;

  List<int> get blankIndexes => [
        for (var i = 0; i < slots.length; i++)
          if (slots[i].hidden) i,
      ];

  /// Every word is a choice up to the level's cap (A1–A2: 10, B1+: 12);
  /// in longer lines the extra (shortest) words stay visible as hints.
  factory DictationExercise.from(ClipSentence sentence, {String level = 'B1'}) =>
      DictationExercise.fromText(
        sentence.text,
        seed: sentence.idx * 7919 + sentence.text.length,
        level: level,
      );

  /// Same as [DictationExercise.from] for any sentence (e.g. a TTS line).
  /// [avoidOriginalOrder]: never deal the bank already in sentence order.
  factory DictationExercise.fromText(
    String text, {
    required int seed,
    String level = 'B1',
    bool avoidOriginalOrder = false,
  }) {
    final words = text.trim().split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    final effective = limitDictationBlanks(
      words,
      {for (var i = 0; i < words.length; i++) i},
      level: level,
    );
    final slots = [
      for (var i = 0; i < words.length; i++)
        DictationSlot(word: words[i], hidden: effective.contains(i)),
    ];
    final bank = [
      // One choice per blank (no distractors) — the order is the challenge.
      for (final i in effective.toList()..sort()) words[i],
    ]..shuffle(math.Random(seed));
    if (avoidOriginalOrder && bank.length > 1) {
      final inOrder = [
        for (final i in effective.toList()..sort()) dictationCore(words[i]),
      ];
      final same = [for (final w in bank) dictationCore(w)].join(' ') ==
          inOrder.join(' ');
      if (same && inOrder.toSet().length > 1) bank.add(bank.removeAt(0));
    }
    return DictationExercise._(slots, bank);
  }

  /// Per-blank result in slot order: true = right word.
  List<bool> check(List<String?> answers) {
    final blanks = blankIndexes;
    return [
      for (var b = 0; b < blanks.length; b++)
        b < answers.length &&
            answers[b] != null &&
            dictationCore(answers[b]!) == dictationCore(slots[blanks[b]].word),
    ];
  }
}

/// Most choices (blanks) a line gets: A1–A2 → 10, B1 and up → 12.
int maxDictationBlanks(String level) {
  final l = level.trim().toUpperCase();
  return (l == 'A1' || l == 'A2') ? 10 : 12;
}

/// Keeps at most [maxDictationBlanks] of [hide] as blanks, hiding longer
/// (content) words first; short ones like "a", "to", "I" stay as hints.
Set<int> limitDictationBlanks(
  List<String> words,
  Set<int> hide, {
  String level = 'B1',
}) {
  final max = maxDictationBlanks(level);
  if (hide.length <= max) return hide;
  final ranked = hide.toList()
    ..sort((a, b) {
      final byLen =
          dictationCore(words[b]).length.compareTo(dictationCore(words[a]).length);
      return byLen != 0 ? byLen : a.compareTo(b);
    });
  return ranked.take(max).toSet();
}
