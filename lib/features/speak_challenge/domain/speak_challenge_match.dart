import '../../emoji_speak/domain/emoji_speak_match.dart';

/// How well the learner's line matches the intended meaning.
enum SpeakChallengeAnswerTier {
  /// Matches reference closely — grammar + natural.
  perfect,

  /// Valid alternative phrasing with correct meaning.
  alsoCorrect,

  /// Communicates intent but shortened / rough.
  closeEnough,

  /// Wrong or broken — try again.
  retry,
}

extension SpeakChallengeAnswerTierX on SpeakChallengeAnswerTier {
  bool get passes =>
      this == SpeakChallengeAnswerTier.perfect ||
      this == SpeakChallengeAnswerTier.alsoCorrect ||
      this == SpeakChallengeAnswerTier.closeEnough;

  /// Weight for result score (1.0 = full, 0.7 = close enough).
  double get scoreWeight => switch (this) {
        SpeakChallengeAnswerTier.perfect => 1.0,
        SpeakChallengeAnswerTier.alsoCorrect => 1.0,
        SpeakChallengeAnswerTier.closeEnough => 0.7,
        SpeakChallengeAnswerTier.retry => 0.0,
      };
}

/// Sentence STT matching for Speak Challenge — tiered, meaning-first.
SpeakChallengeAnswerTier evaluateSpeakChallengeAnswer(
  String transcript,
  String target, {
  String? promptTh,
  String? promptEn,
  String? expectedVerbs,
  bool requirePastTense = false,
}) {
  if (_matchesExactOrLoose(transcript, target)) {
    return SpeakChallengeAnswerTier.perfect;
  }

  final spoken = _normalizeForSemantics(transcript);
  final reference = _normalizeForSemantics(target);
  if (spoken.isEmpty) return SpeakChallengeAnswerTier.retry;

  if (requirePastTense && _usesPresentTenseInstead(spoken, reference)) {
    return SpeakChallengeAnswerTier.retry;
  }

  final refObjects = _extractContentWords(reference);
  if (refObjects.isEmpty) return SpeakChallengeAnswerTier.retry;

  if (_isFlexiblePastSimpleAnswer(
    spoken,
    reference,
    refObjects,
    promptEn: promptEn,
    expectedVerbs: expectedVerbs,
    requirePastTense: requirePastTense,
  )) {
    return SpeakChallengeAnswerTier.alsoCorrect;
  }

  if (requirePastTense && !_hasPastTenseVerb(spoken)) {
    return SpeakChallengeAnswerTier.retry;
  }

  if (_isBrokenCommunication(spoken, refObjects, reference)) {
    return SpeakChallengeAnswerTier.retry;
  }

  if (_isSemanticEquivalent(spoken, reference, refObjects)) {
    return SpeakChallengeAnswerTier.alsoCorrect;
  }

  if (_isCloseEnough(spoken, reference, refObjects)) {
    return SpeakChallengeAnswerTier.closeEnough;
  }

  return SpeakChallengeAnswerTier.retry;
}

/// Legacy bool helper — any tier that passes counts as success.
bool matchesSpeakChallengeAnswer(String transcript, String target) {
  return evaluateSpeakChallengeAnswer(transcript, target).passes;
}

bool _matchesExactOrLoose(String transcript, String target) {
  if (matchesEmojiSpeakAnswer(transcript, target)) return true;

  final normalizedTranscript = normalizeEmojiSpeakSpeech(transcript);
  final normalizedTarget = normalizeEmojiSpeakSpeech(target);
  if (normalizedTranscript.isEmpty || normalizedTarget.isEmpty) return false;

  final candidates = <String>{
    normalizedTarget,
    _softenArticles(normalizedTarget),
    _expandContractions(normalizedTarget),
    _softenArticles(_expandContractions(normalizedTarget)),
  };

  final spoken = <String>{
    normalizedTranscript,
    _softenArticles(normalizedTranscript),
    _expandContractions(normalizedTranscript),
    _softenArticles(_expandContractions(normalizedTranscript)),
  };

  for (final t in spoken) {
    for (final c in candidates) {
      if (t == c || t.contains(c) || matchesEmojiSpeakAnswer(t, c)) {
        return true;
      }
    }
  }
  return false;
}

String _normalizeForSemantics(String raw) {
  var text = normalizeEmojiSpeakSpeech(raw);
  text = _expandContractions(text);
  text = _softenArticles(text);
  // Normalize request verb families before compare.
  text = text
      .replaceAll(RegExp(r'\bid\s+like\b'), 'i would like')
      .replaceAll(RegExp(r"\bcan\s+i\s+have\b"), 'can i get')
      .replaceAll(RegExp(r"\bcould\s+i\s+have\b"), 'can i get')
      .replaceAll(RegExp(r"\bmay\s+i\s+have\b"), 'can i get')
      .replaceAll(RegExp(r"\bi\s+want\b"), 'i would like')
      .replaceAll(RegExp(r"\bi\s+need\b"), 'i would like')
      .replaceAll(RegExp(r"\bget\s+me\b"), 'can i get')
      .replaceAll(RegExp(r"\bgive\s+me\b"), 'can i get');
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

const _skipWords = {
  'i',
  'a',
  'an',
  'the',
  'is',
  'am',
  'are',
  'was',
  'be',
  'to',
  'in',
  'on',
  'at',
  'for',
  'of',
  'and',
  'or',
  'me',
  'my',
  'you',
  'your',
  'please',
  'excuse',
  'one',
  'some',
  'any',
  'hot',
  'iced',
  'cold',
  'can',
  'could',
  'may',
  'get',
  'have',
  'like',
  'would',
  'do',
  'what',
  'where',
  'how',
  'much',
  'this',
  'that',
  'it',
  'im',
  'id',
};

Set<String> _extractContentWords(String normalized) {
  final words = normalized
      .split(' ')
      .where((w) => w.isNotEmpty && !_skipWords.contains(w))
      .toSet();
  return words;
}

bool _containsAllObjects(String spoken, Set<String> objects) {
  for (final obj in objects) {
    if (!_transcriptHasContentWord(spoken, obj)) return false;
  }
  return true;
}

bool _containsAnyObject(String spoken, Set<String> objects) {
  for (final obj in objects) {
    if (_transcriptHasContentWord(spoken, obj)) return true;
  }
  return false;
}

bool _transcriptHasContentWord(String spoken, String word) {
  if (spoken.contains(word)) return true;
  for (final token in spoken.split(' ')) {
    if (token.isEmpty) continue;
    if (_fuzzyWordMatch(token, word)) return true;
  }
  return false;
}

bool _fuzzyWordMatch(String a, String b) {
  if (a == b) return true;
  if (a.length < 3 || b.length < 3) return a == b;
  final maxDist = (b.length * 0.35).ceil().clamp(1, 2);
  return _levenshtein(a, b) <= maxDist;
}

bool _hasRequestIntent(String spoken) {
  return RegExp(
    r"(?:^|\s)(?:can|could|may)\s+i\s+(?:get|have)|"
    r"i\s*(?:'d|d)\s*like|i\s+would\s+like|"
    r"i\s+want|i\s+need|"
    r"(?:^|\s)(?:get|have)\s+me|"
    r"(?:^|\s)give\s+me|"
    r"\bplease\b",
  ).hasMatch(spoken);
}

bool _hasLookingIntent(String spoken) {
  return spoken.contains('looking for') ||
      spoken.contains('look for') ||
      RegExp(r"\bi\s*(?:'m|m)\s+looking\b").hasMatch(spoken);
}

bool _hasWhereIntent(String spoken) {
  return RegExp(r"\bwhere\s*(?:'s|s|is)\b").hasMatch(spoken) ||
      spoken.startsWith('where ');
}

bool _spokenMatchesReferenceIntent(String spoken, String reference) {
  if (_hasLookingIntent(reference)) {
    return _hasLookingIntent(spoken) &&
        _containsAllObjects(
          spoken,
          _extractContentWords(reference),
        );
  }
  if (_hasWhereIntent(reference)) {
    return _hasWhereIntent(spoken) &&
        _containsAllObjects(spoken, _extractContentWords(reference));
  }
  if (reference.contains('how much')) {
    return spoken.contains('how much') ||
        spoken.contains('price') ||
        (spoken.contains('much') && spoken.contains('this'));
  }
  if (_hasRequestIntent(reference) || reference.contains('like')) {
    return _hasRequestIntent(spoken) ||
        spoken.contains('like') ||
        spoken.contains('want') ||
        spoken.contains('need');
  }
  return false;
}

/// Past Simple Q&A — same verb + same idea, even if singular/plural or quantifier differs.
bool _isFlexiblePastSimpleAnswer(
  String spoken,
  String reference,
  Set<String> refObjects, {
  String? promptEn,
  String? expectedVerbs,
  bool requirePastTense = false,
}) {
  const pastVerbs = {
    'went',
    'took',
    'saw',
    'had',
    'played',
    'watched',
    'came',
    'bought',
    'stayed',
    'studied',
    'cleaned',
    'drank',
    'worked',
    'walked',
    'did',
    'flew',
    'visited',
    'ate',
    'arrived',
    'traveled',
    'travelled',
    'rode',
    'enjoyed',
    'explored',
    'shopped',
    'slept',
    'swam',
    'relaxed',
  };

  final spokenWords =
      spoken.split(' ').where((w) => w.isNotEmpty).toList(growable: false);
  final spokenSet = spokenWords.toSet();

  // Short yes/no & opinion answers.
  if (reference == 'yes i did') {
    if (spoken == 'yes' ||
        spoken.startsWith('yes i') ||
        spoken.startsWith('yeah')) {
      return true;
    }
  }
  if (reference == 'it was great') {
    if (spoken.contains('great') ||
        spoken.contains('good') ||
        spoken.contains('fun') ||
        spoken.contains('nice')) {
      return true;
    }
  }

  String? refVerb;
  for (final verb in pastVerbs) {
    if (reference.contains(verb)) {
      refVerb = verb;
      break;
    }
  }

  // Vacation scenes: past verb + key noun from reference or expected verbs.
  if (requirePastTense || refVerb != null) {
    if (!_hasPastTenseVerb(spoken)) return false;

    final refNouns = refObjects
        .where((w) => w != refVerb && !_skipWords.contains(w) && w.length > 2)
        .toList();

    if (refNouns.isEmpty && refVerb != null && spokenSet.contains(refVerb)) {
      return true;
    }

    var matchedNouns = 0;
    for (final noun in refNouns) {
      final stem = _nounStem(noun);
      if (stem.length < 3) continue;
      for (final word in spokenSet) {
        if (word == noun || word == stem || _nounStem(word) == stem) {
          matchedNouns++;
          break;
        }
      }
    }

    if (refNouns.isNotEmpty && matchedNouns >= (refNouns.length / 2).ceil()) {
      return true;
    }

    if (expectedVerbs != null && expectedVerbs.trim().isNotEmpty) {
      for (final base in expectedVerbs.split(',')) {
        final stem = base.trim().toLowerCase();
        if (stem.isEmpty) continue;
        final past = _pastFormForBase(stem);
        if (spokenSet.contains(past) || spoken.contains(past)) {
          if (refNouns.isEmpty || matchedNouns > 0) return true;
        }
      }
    }
  }

  if (refVerb == null || !spokenSet.contains(refVerb)) return false;

  final refNouns = refObjects
      .where((w) => w != refVerb && !_skipWords.contains(w) && w.length > 2)
      .toList();
  if (refNouns.isEmpty) {
    return spokenSet.contains(refVerb);
  }

  for (final noun in refNouns) {
    final stem = _nounStem(noun);
    if (stem.length < 3) continue;
    for (final word in spokenSet) {
      if (word == noun || word == stem || _nounStem(word) == stem) {
        return true;
      }
    }
  }

  return false;
}

String _nounStem(String word) {
  if (word.endsWith('ies') && word.length > 4) {
    return word.substring(0, word.length - 3) + 'y';
  }
  if (word.endsWith('es') && word.length > 3) {
    return word.substring(0, word.length - 2);
  }
  if (word.endsWith('s') && word.length > 3) {
    return word.substring(0, word.length - 1);
  }
  return word;
}

const _irregularPastByBase = {
  'go': 'went',
  'fly': 'flew',
  'take': 'took',
  'see': 'saw',
  'eat': 'ate',
  'buy': 'bought',
  'come': 'came',
  'do': 'did',
  'have': 'had',
  'make': 'made',
  'get': 'got',
  'ride': 'rode',
  'run': 'ran',
  'swim': 'swam',
  'sleep': 'slept',
};

const _presentVerbBases = {
  'go',
  'goes',
  'fly',
  'flies',
  'take',
  'takes',
  'see',
  'sees',
  'eat',
  'eats',
  'buy',
  'buys',
  'visit',
  'visits',
  'stay',
  'stays',
  'travel',
  'travels',
  'arrive',
  'arrives',
  'shop',
  'shops',
  'play',
  'plays',
  'swim',
  'swims',
  'relax',
  'relaxes',
  'explore',
  'explores',
  'enjoy',
  'enjoys',
  'order',
  'orders',
  'try',
  'tries',
  'look',
  'looks',
  'check',
  'ride',
  'rides',
};

const _knownPastVerbs = {
  'went',
  'took',
  'saw',
  'had',
  'played',
  'watched',
  'came',
  'bought',
  'stayed',
  'studied',
  'cleaned',
  'drank',
  'worked',
  'walked',
  'did',
  'flew',
  'visited',
  'ate',
  'arrived',
  'traveled',
  'travelled',
  'rode',
  'enjoyed',
  'explored',
  'shopped',
  'slept',
  'swam',
  'relaxed',
  'tried',
  'looked',
  'ordered',
  'checked',
};

String _pastFormForBase(String base) {
  final irregular = _irregularPastByBase[base];
  if (irregular != null) return irregular;
  if (base.endsWith('e')) return '${base}d';
  if (base.endsWith('y') &&
      base.length > 2 &&
      !'aeiou'.contains(base[base.length - 2])) {
    return '${base.substring(0, base.length - 1)}ied';
  }
  return '${base}ed';
}

bool _hasPastTenseVerb(String spoken) {
  final words = spoken.split(' ').where((w) => w.isNotEmpty);
  for (final word in words) {
    if (_knownPastVerbs.contains(word)) return true;
    if (word.endsWith('ed') && word.length > 3) return true;
  }
  return false;
}

bool _usesPresentTenseInstead(String spoken, String reference) {
  if (!_hasPastTenseVerb(reference)) return false;
  if (_hasPastTenseVerb(spoken)) return false;

  final spokenWords = spoken.split(' ').where((w) => w.isNotEmpty).toSet();
  for (final word in spokenWords) {
    if (_presentVerbBases.contains(word)) return true;
  }
  return false;
}

bool _isBrokenCommunication(
  String spoken,
  Set<String> refObjects,
  String reference,
) {
  for (final obj in refObjects) {
    final escaped = RegExp.escape(obj);
    // "I am cake" — wrong copula for ordering.
    if (RegExp('^i am $escaped(?:\\s|\$)').hasMatch(spoken) ||
        RegExp('\\bi am $escaped\\b').hasMatch(spoken)) {
      return true;
    }
    // "Looking cake" without "for".
    if (RegExp('\\blooking $escaped\\b').hasMatch(spoken) &&
        !spoken.contains('looking for') &&
        !spoken.contains('look for')) {
      return true;
    }
  }

  // "Looking coffee" / "Looking museum" when reference expects looking FOR.
  if (_hasLookingIntent(reference) &&
      RegExp(r'\blooking\s+\w+').hasMatch(spoken) &&
      !spoken.contains('looking for')) {
    return true;
  }

  // Object present but no communicative intent at all (random word salad).
  if (_containsAnyObject(spoken, refObjects) &&
      !_hasRequestIntent(spoken) &&
      !_hasLookingIntent(spoken) &&
      !_hasWhereIntent(spoken) &&
      !spoken.contains('please') &&
      spoken.split(' ').length > 2) {
    // Multi-word without intent — only broken if no reference intent match.
    if (!_spokenMatchesReferenceIntent(spoken, reference)) {
      return true;
    }
  }

  return false;
}

bool _isSemanticEquivalent(
  String spoken,
  String reference,
  Set<String> refObjects,
) {
  if (!_containsAllObjects(spoken, refObjects)) return false;

  // Multi-clause reference — require each object's presence; intent once on full line.
  // (Per-clause intent fails on trailing nouns like "... and water".)
  if (reference.contains(' and ')) {
    final parts = reference.split(' and ').map((p) => p.trim()).toList();
    for (final part in parts) {
      if (part.isEmpty) continue;
      final partObjects = _extractContentWords(part);
      if (partObjects.isEmpty) continue;
      if (!_containsAllObjects(spoken, partObjects)) return false;
    }
    return _spokenMatchesReferenceIntent(spoken, reference);
  }

  return _spokenMatchesReferenceIntent(spoken, reference);
}

/// Soft nouns often dropped by STT / short answers (still clear with adjective).
const _optionalContentWords = {
  'weather',
  'today',
  'together',
  'very',
  'really',
};

Set<String> _requiredContentWords(Set<String> refObjects) {
  return refObjects.difference(_optionalContentWords);
}

bool _isCloseEnough(
  String spoken,
  String reference,
  Set<String> refObjects,
) {
  // Truncated line that keeps the start of the target:
  // "I don't like rainy" ≈ "I don't like rainy weather."
  final spokenWords = spoken.split(' ').where((w) => w.isNotEmpty).toList();
  if (spokenWords.length >= 3 &&
      (reference == spoken || reference.startsWith('$spoken '))) {
    return true;
  }

  final required = _requiredContentWords(refObjects);
  final objectsToCheck = required.isNotEmpty ? required : refObjects;

  if (!_containsAllObjects(spoken, objectsToCheck)) {
    // Single essential object + please ("cake please").
    if (refObjects.length == 1) {
      final obj = refObjects.first;
      if (_transcriptHasContentWord(spoken, obj) && spoken.contains('please')) {
        return true;
      }
    }
    return false;
  }

  // Short fragment with key noun: "cake please", "museum?", "iced coffee".
  final wordCount = spokenWords.length;
  if (wordCount <= 3 && _containsAllObjects(spoken, objectsToCheck)) {
    return true;
  }

  // Request / preference + objects but missing soft nouns ("don't like rainy").
  if (_containsAllObjects(spoken, objectsToCheck) &&
      (_hasRequestIntent(spoken) ||
          spoken.contains('like') ||
          spoken.contains('want') ||
          spoken.contains('need') ||
          spoken.contains('please') ||
          spoken.contains('not') ||
          _spokenMatchesReferenceIntent(spoken, reference))) {
    return true;
  }

  // Where + place without full sentence.
  if (_hasWhereIntent(reference) &&
      _hasWhereIntent(spoken) &&
      _containsAllObjects(spoken, objectsToCheck)) {
    return true;
  }

  return false;
}

String _expandContractions(String text) {
  return text
      .replaceAll(RegExp(r"\bi\s*d\b"), 'i would')
      .replaceAll(RegExp(r"\bi\s*m\b"), 'i am')
      .replaceAll(RegExp(r"\bcan\s*t\b"), 'cannot')
      .replaceAll(RegExp(r"\bdon\s*t\b"), 'do not')
      .replaceAll(RegExp(r"\bdoesn\s*t\b"), 'does not')
      .replaceAll(RegExp(r"\bdidn\s*t\b"), 'did not')
      .replaceAll(RegExp(r"\bisn\s*t\b"), 'is not')
      .replaceAll(RegExp(r"\baren\s*t\b"), 'are not')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _softenArticles(String text) {
  return text
      .replaceAll(RegExp(r'\b(a|an|the)\b'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

int _levenshtein(String a, String b) {
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;

  final matrix = List.generate(
    a.length + 1,
    (i) => List.generate(b.length + 1, (j) => i == 0 ? j : (j == 0 ? i : 0)),
  );

  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      matrix[i][j] = [
        matrix[i - 1][j] + 1,
        matrix[i][j - 1] + 1,
        matrix[i - 1][j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
  }

  return matrix[a.length][b.length];
}

/// Map API tier string to local enum.
SpeakChallengeAnswerTier speakChallengeTierFromApi(String? apiTier) {
  switch (apiTier?.trim().toLowerCase()) {
    case 'perfect':
      return SpeakChallengeAnswerTier.perfect;
    case 'also_correct':
      return SpeakChallengeAnswerTier.alsoCorrect;
    case 'close_enough':
      return SpeakChallengeAnswerTier.closeEnough;
    default:
      return SpeakChallengeAnswerTier.retry;
  }
}
