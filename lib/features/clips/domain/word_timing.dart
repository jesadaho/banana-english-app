import 'clip_models.dart';

/// Estimated time span of one word inside a sentence (ms, video time).
class WordSpan {
  const WordSpan(this.word, this.startMs, this.endMs);

  final String word;
  final int startMs;
  final int endMs;
}

/// Splits the sentence's [startMs, endMs) across its words — longer words
/// get more time, punctuation adds a short pause after the word. An estimate
/// (we only store per-sentence timings), good enough for a reading cursor.
List<WordSpan> estimateWordSpans(ClipSentence s) {
  final words = s.text.trim().split(RegExp(r'\s+'))..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return const [];
  final total = (s.endMs - s.startMs).clamp(1, 1 << 31);

  double speak(String w) {
    final letters = w.replaceAll(RegExp(r"[^A-Za-z0-9']"), '').length;
    return 1.5 + letters; // a floor so "a" / "I" still get a beat
  }

  double pause(String w) {
    if (RegExp(r'[.!?…]["”’)]*$').hasMatch(w)) return 3;
    if (RegExp(r'[,;:—–-]["”’)]*$').hasMatch(w)) return 1.5;
    return 0;
  }

  final weights = [for (final w in words) speak(w) + pause(w)];
  final sum = weights.reduce((a, b) => a + b);
  final spans = <WordSpan>[];
  var acc = 0.0;
  for (var i = 0; i < words.length; i++) {
    final start = s.startMs + (acc / sum * total).round();
    final speakEnd = acc + speak(words[i]);
    acc += weights[i];
    spans.add(WordSpan(words[i], start, s.startMs + (speakEnd / sum * total).round()));
  }
  return spans;
}

/// Word being spoken at [ms]: the last word that has started (-1 = before
/// the first word). Stays on a word through its trailing pause.
int wordIndexAt(List<WordSpan> spans, int ms) {
  var idx = -1;
  for (var i = 0; i < spans.length; i++) {
    if (ms >= spans[i].startMs) {
      idx = i;
    } else {
      break;
    }
  }
  return idx;
}
