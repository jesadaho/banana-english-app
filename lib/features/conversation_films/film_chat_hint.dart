import 'dart:math';

/// A hint in the film chat: first the words out of order for the learner to
/// put together, then the whole sentence. Only shown, never sent: the answer
/// is always what the learner says.
class FilmChatHint {
  const FilmChatHint({required this.sentence, this.full = false});

  /// Straight to the sentence when there is nothing to put in order.
  factory FilmChatHint.first(String sentence) => FilmChatHint(
        sentence: sentence,
        full: scrambleWords(sentence).every((row) => row.length < 2),
      );

  final String sentence;
  final bool full;

  FilmChatHint get whole => FilmChatHint(sentence: sentence, full: true);
}

/// Stands for the learner's own word in "My name is…".
const hintBlank = '…';

/// The words of each sentence out of order, one row per sentence. The same
/// sentence always gives the same order. Spelled letters stay together.
List<List<String>> scrambleWords(String text) => [
      for (final sentence in text.split(RegExp(r'(?<=[.!?])\s+')))
        if (sentence.trim().isNotEmpty) _scramble(sentence),
    ];

List<String> _scramble(String sentence) {
  final open = sentence.contains('…') || sentence.contains('...');
  final words = sentence
      .replaceAll(RegExp(r'…|\.{3}'), ' ')
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceAll(RegExp(r'[.,!?]'), ''))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.length > 1 && words.every((w) => w.length == 1)) {
    return [words.join(' ')];
  }
  final mixed = [...words];
  if (words.toSet().length > 1) {
    final random =
        Random(sentence.codeUnits.fold<int>(7, (a, c) => a * 31 % 65521 + c));
    while (_same(mixed, words)) {
      mixed.shuffle(random);
    }
  }
  return [...mixed, if (open) hintBlank];
}

bool _same(List<String> a, List<String> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
