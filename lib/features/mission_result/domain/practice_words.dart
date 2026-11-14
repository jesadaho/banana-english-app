import '../../../domain/entities/entities.dart';
import '../../../domain/simulation_display.dart';

const _stopWords = {
  'the',
  'and',
  'for',
  'you',
  'are',
  'was',
  'were',
  'this',
  'that',
  'with',
  'have',
  'has',
  'had',
  'but',
  'not',
  'your',
  'from',
  'they',
  'she',
  'him',
  'her',
  'his',
  'its',
  'our',
  'out',
  'about',
  'into',
  'just',
  'can',
  'will',
  'all',
  'any',
  'too',
  'very',
  'then',
  'than',
  'what',
  'when',
  'who',
  'how',
  'why',
};

final _wordPattern = RegExp(r"[a-z]+(?:'[a-z]+)?", caseSensitive: false);

String _normalizeWord(String value) =>
    value.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

bool _looksLikeEnglishWord(String word) =>
    word.length >= 3 && word.length <= 16 && RegExp(r'[aeiouy]').hasMatch(word);

List<String> _extractWords(String text) {
  final seen = <String>{};
  final words = <String>[];
  for (final match in _wordPattern.allMatches(text)) {
    final word = _normalizeWord(match.group(0)!);
    if (!_looksLikeEnglishWord(word) ||
        _stopWords.contains(word) ||
        !seen.add(word)) {
      continue;
    }
    words.add(word);
  }
  return words;
}

int _levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  final row = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    var prev = i - 1;
    row[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final next = row[j];
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      row[j] = [row[j] + 1, row[j - 1] + 1, prev + cost].reduce(
        (x, y) => x < y ? x : y,
      );
      prev = next;
    }
  }
  return row[b.length];
}

int _maxEditDistance(String word) =>
    word.length <= 3 ? 1 : (word.length * 0.34).ceil().clamp(1, 3);

String _displayWord(String word) =>
    word.length <= 1 ? word : '${word[0].toUpperCase()}${word.substring(1)}';

String? _closestCanonical(String issue, List<String> canonical) {
  if (issue.isEmpty) return null;
  if (canonical.contains(issue)) return issue;
  String? best;
  var bestDist = 1 << 20;
  for (final word in canonical) {
    if (word.contains(issue) || issue.contains(word)) {
      final shorter = word.length < issue.length ? word : issue;
      final longer = word.length < issue.length ? issue : word;
      if (shorter.length >= 3 && longer.length - shorter.length <= 3) {
        return word;
      }
    }
    final dist = _levenshtein(issue, word);
    if (dist <= _maxEditDistance(word) && dist < bestDist) {
      best = word;
      bestDist = dist;
    }
  }
  return best;
}

/// Maps result-screen pronunciation cards onto real English words.
///
/// Drops STT junk such as "Rabai" when it is not in the learner's best
/// sentence, session vocab, coaching suggestions, or mission drill words.
List<PronunciationIssue> resolvePracticeWords(MissionResult result) {
  final extra = SimulationBriefings.vocabDrillFor(
    result.simulationId ?? result.topicId,
  ).map((word) => word.word);
  final canonical = {
    ..._extractWords(result.bestSentenceEn),
    for (final item in result.vocab) ..._extractWords('${item.word} ${item.exampleEn}'),
    for (final item in result.turnFeedback)
      ..._extractWords(item.suggestionEn ?? ''),
    for (final word in extra) ..._extractWords(word),
  }.toList();
  if (canonical.isEmpty) return const [];

  final resolved = <PronunciationIssue>[];
  final seen = <String>{};
  for (final issue in result.pronunciationIssues) {
    final mapped = _closestCanonical(_normalizeWord(issue.word), canonical);
    if (mapped == null || !seen.add(mapped)) continue;
    resolved.add(
      PronunciationIssue(
        word: _displayWord(mapped),
        scorePercent: issue.scorePercent.clamp(0, 100),
      ),
    );
    if (resolved.length >= 3) break;
  }
  return resolved;
}

String vocabDrillRouteForWord({
  required String simulationId,
  required String word,
  String? meaningTh,
}) {
  final buffer = StringBuffer(
    '/mission/$simulationId/vocab-drill?word=${Uri.encodeComponent(word)}',
  );
  final meaning = meaningTh?.trim() ?? '';
  if (meaning.isNotEmpty) {
    buffer.write('&meaning=${Uri.encodeComponent(meaning)}');
  }
  return buffer.toString();
}

String? practiceWordMeaning(String word, MissionResult result) {
  final needle = _normalizeWord(word);
  for (final item in result.vocab) {
    if (_normalizeWord(item.word) == needle) return item.meaningTh;
  }
  final extra = SimulationBriefings.vocabDrillFor(
    result.simulationId ?? result.topicId,
  );
  for (final item in extra) {
    if (_normalizeWord(item.word) == needle) return item.meaningTh;
  }
  return null;
}
