import '../../emoji_speak/domain/emoji_speak_match.dart';

/// Local See and Say match. Articles and contractions do not fail the line.
/// Meaning differences still fail and can be sent to the AI grader.
bool matchesDescribeItAnswer(
  String transcript, {
  required String answer,
  List<String> acceptedAnswers = const [],
}) {
  if (matchesEmojiSpeakAccepted(
    transcript,
    answer: answer,
    acceptedAnswers: acceptedAnswers,
  )) {
    return true;
  }
  final spoken = _contentWords(transcript);
  if (spoken.isEmpty) return false;
  for (final candidate in [answer, ...acceptedAnswers]) {
    final needed = _contentWords(candidate);
    if (needed.isEmpty) continue;
    if (needed.every(spoken.contains)) return true;
  }
  return false;
}

bool describeItAiPasses(String? tier) {
  switch (tier) {
    case 'perfect':
    case 'also_correct':
    case 'close_enough':
      return true;
    default:
      return false;
  }
}

const _articles = {'a', 'an', 'the'};

const _contractions = {
  'theres': 'there is',
  'heres': 'here is',
  'hes': 'he is',
  'shes': 'she is',
  'its': 'it is',
  'arent': 'are not',
  'isnt': 'is not',
  'dont': 'do not',
  'doesnt': 'does not',
  'whats': 'what is',
  'whos': 'who is',
};

Set<String> _contentWords(String raw) {
  final words = <String>[];
  for (final token in normalizeEmojiSpeakSpeech(raw).split(' ')) {
    if (token.isEmpty) continue;
    final expanded = _contractions[token];
    if (expanded == null) {
      words.add(token);
    } else {
      words.addAll(expanded.split(' '));
    }
  }
  return words.where((word) => !_articles.contains(word)).toSet();
}
