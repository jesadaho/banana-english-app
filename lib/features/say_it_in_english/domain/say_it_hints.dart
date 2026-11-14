/// Letter hints for Say It (e.g. `S A _ E _ _ _`).
abstract final class SayItHints {
  static const maxHints = 3;
  static const hintRevealPercent = 50;

  /// Builds a spaced letter hint like `A P _ L _`.
  ///
  /// [revealPercent] 0–100 of letter slots (non-space). At low %, the first
  /// letter is always kept; remaining reveals are spread across the word.
  static String buildBlankHint(String answerEn) {
    return buildLetterHint(answerEn, hintRevealPercent);
  }

  static String buildLetterHint(String answer, int revealPercent) {
    final chars = answer.toUpperCase().split('');
    final letterIndexes = <int>[];
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      if (RegExp(r'[A-Z0-9]').hasMatch(c)) letterIndexes.add(i);
    }
    if (letterIndexes.isEmpty) return answer;

    final pct = revealPercent.clamp(0, 100);
    final letterCount = letterIndexes.length;
    var revealCount = (letterCount * pct / 100).round();
    if (pct > 0 && revealCount == 0) revealCount = 1;
    if (pct == 0) revealCount = 0;
    revealCount = revealCount.clamp(0, letterCount);

    final reveal = <int>{};
    if (revealCount > 0) {
      reveal.add(letterIndexes.first);
      final remainingSlots = letterIndexes.skip(1).toList();
      final need = revealCount - 1;
      if (need > 0 && remainingSlots.isNotEmpty) {
        reveal.addAll(_spreadIndexes(remainingSlots, need));
      }
    }

    final out = <String>[];
    for (var i = 0; i < chars.length; i++) {
      final c = chars[i];
      if (c == ' ' || c == '-' || c == "'") {
        out.add(c == ' ' ? ' ' : c);
        continue;
      }
      if (!RegExp(r'[A-Z0-9]').hasMatch(c)) {
        out.add(c);
        continue;
      }
      out.add(reveal.contains(i) ? c : '_');
    }
    return out.join(' ').replaceAll(RegExp(r' +'), ' ').trim();
  }

  static List<int> _spreadIndexes(List<int> indexes, int count) {
    if (count >= indexes.length) return List<int>.from(indexes);
    if (count <= 0) return const [];
    final picked = <int>[];
    for (var i = 0; i < count; i++) {
      final t = (i + 1) / (count + 1);
      final idx =
          (t * (indexes.length - 1)).round().clamp(0, indexes.length - 1);
      picked.add(indexes[idx]);
    }
    return picked.toSet().toList();
  }
}
