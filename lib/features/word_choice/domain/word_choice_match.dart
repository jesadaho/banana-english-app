import '../../emoji_speak/domain/emoji_speak_match.dart';
import 'word_choice_item.dart';

enum WordChoiceAnswerTier {
  /// Full sentence, e.g. "Pizza is delicious."
  perfect,

  /// Choice word only, e.g. "Delicious."
  good,

  /// Wrong / no match.
  miss,
}

extension WordChoiceAnswerTierX on WordChoiceAnswerTier {
  bool get passes =>
      this == WordChoiceAnswerTier.perfect || this == WordChoiceAnswerTier.good;
}

/// Grade Word Choice speech into Perfect / Good / miss.
WordChoiceAnswerTier evaluateWordChoiceAnswer(
  String transcript,
  WordChoiceItem item,
) {
  if (item.promptKind == WordChoicePromptKind.pastSimpleYesterday) {
    return _evaluatePastSimpleYesterdayAnswer(transcript, item);
  }
  if (item.promptKind == WordChoicePromptKind.firstTimeFeeling) {
    return _evaluateFirstTimeFeelingAnswer(transcript, item);
  }

  final target = item.answerSentence;
  if (matchesEmojiSpeakAnswer(transcript, target)) {
    return WordChoiceAnswerTier.perfect;
  }

  final label = item.correctOption.label;
  if (matchesEmojiSpeakAnswer(transcript, label)) {
    return WordChoiceAnswerTier.good;
  }

  return WordChoiceAnswerTier.miss;
}

/// Best-matching full sentence for TTS after a pass (e.g. alternate feelings).
String answerSentenceForTranscript(String transcript, WordChoiceItem item) {
  if (item.promptKind == WordChoicePromptKind.firstTimeFeeling) {
    for (final opt in item.options) {
      final sentence = _firstTimeFeelingSentence(item, opt.label);
      if (_matchesPastSimpleFullSentence(transcript, sentence)) {
        return sentence;
      }
    }
    for (final opt in item.options) {
      if (matchesEmojiSpeakAnswer(transcript, opt.label)) {
        return _firstTimeFeelingSentence(item, opt.label);
      }
    }
  }
  return item.answerSentence;
}

/// First Time Speak Challenge: any listed feeling → Good; full sentence → Perfect.
WordChoiceAnswerTier _evaluateFirstTimeFeelingAnswer(
  String transcript,
  WordChoiceItem item,
) {
  for (final opt in item.options) {
    final sentence = _firstTimeFeelingSentence(item, opt.label);
    if (_matchesPastSimpleFullSentence(transcript, sentence)) {
      return WordChoiceAnswerTier.perfect;
    }
  }

  for (final opt in item.options) {
    if (matchesEmojiSpeakAnswer(transcript, opt.label)) {
      return WordChoiceAnswerTier.good;
    }
  }

  return WordChoiceAnswerTier.miss;
}

String _firstTimeFeelingSentence(WordChoiceItem item, String feeling) {
  final hint = item.yesterdayHint?.trim().toLowerCase() ?? '';
  if (hint.startsWith('it was')) {
    return 'It was $feeling.';
  }
  return 'I was $feeling.';
}

/// Past Simple Speak Challenge: one verb → Good; full sentence → Perfect.
WordChoiceAnswerTier _evaluatePastSimpleYesterdayAnswer(
  String transcript,
  WordChoiceItem item,
) {
  final sentence = item.answerSentence;
  if (_matchesPastSimpleFullSentence(transcript, sentence)) {
    return WordChoiceAnswerTier.perfect;
  }

  final verb = item.correctOption.label;
  if (matchesEmojiSpeakAnswer(transcript, verb)) {
    return WordChoiceAnswerTier.good;
  }

  return WordChoiceAnswerTier.miss;
}

/// True when the learner spoke the full target sentence (not just the verb).
bool _matchesPastSimpleFullSentence(String transcript, String sentence) {
  final spoken = normalizeEmojiSpeakSpeech(transcript);
  final target = normalizeEmojiSpeakSpeech(sentence);
  if (spoken.isEmpty || target.isEmpty) return false;

  if (spoken == target) return true;

  final spokenWords =
      spoken.split(' ').where((w) => w.isNotEmpty).toList(growable: false);
  final targetWords =
      target.split(' ').where((w) => w.isNotEmpty).toList(growable: false);

  // Single word (e.g. "ate") counts as Good only — not Perfect.
  if (spokenWords.length <= 1) return false;

  if (spoken.contains(target)) return true;

  return targetWords.every(
    (word) => _spokenContainsWord(spoken, spokenWords, word),
  );
}

bool _spokenContainsWord(
  String spoken,
  List<String> spokenWords,
  String word,
) {
  if (word.length <= 2) {
    return spokenWords.contains(word);
  }
  if (spokenWords.contains(word)) return true;
  return matchesEmojiSpeakAnswer(spoken, word);
}
