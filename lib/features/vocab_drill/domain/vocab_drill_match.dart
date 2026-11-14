/// Soft match helpers for Vocab Drill (STT bias + pass grading).

String normalizeVocabDrillText(String value) {
  return value
      .toLowerCase()
      .replaceAll(RegExp(r"[^\w\s']+"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _startsWithVowelSound(String word) {
  return RegExp(r'^[aeiou]', caseSensitive: false).hasMatch(word.trim());
}

/// Sentence frames Whisper should bias toward, plus the bare target.
///
/// Learners often say short carrier phrases ("This is a book") even when the
/// card shows only one word — feed those to STT and accept them on grade.
List<String> expectedSentencesForVocabTarget(
  String word, {
  List<String> authored = const [],
}) {
  final target = word.trim();
  if (target.isEmpty && authored.isEmpty) return const [];

  final out = <String>[];
  final seen = <String>{};

  void add(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return;
    final key = normalizeVocabDrillText(value);
    if (key.isEmpty || !seen.add(key)) return;
    out.add(value);
  }

  for (final s in authored) {
    add(s);
  }
  add(target);

  final bare = target.replaceAll(RegExp(r'[?.!]+$'), '').trim();
  if (bare.isEmpty) return out;
  add(bare);

  final parts =
      bare.split(RegExp(r'[\s-]+')).where((p) => p.isNotEmpty).toList();
  if (parts.length == 1) {
    final w = parts.first;
    final article = _startsWithVowelSound(w) ? 'an' : 'a';
    add('This is $w');
    add('This is $article $w');
    add("It's $w");
    add("It's $article $w");
    add('I say $w');
    add('The word is $w');
  } else {
    add('This is $bare');
    add("It's $bare");
    add('I say $bare');
  }

  return out;
}

bool _fuzzyToken(String spoken, String target) {
  if (spoken.isEmpty || target.isEmpty) return false;
  if (spoken == target) return true;
  if (spoken.contains(target) || target.contains(spoken)) {
    // Avoid "a" matching inside "mat" / "that" matching "a".
    final shorter = spoken.length < target.length ? spoken : target;
    final longer = spoken.length < target.length ? target : spoken;
    if (shorter.length <= 2 && longer.length > shorter.length + 1) {
      return false;
    }
    return true;
  }
  final maxDist =
      target.length <= 3 ? 1 : (target.length * 0.45).ceil().clamp(1, 3);
  return _levenshtein(spoken, target) <= maxDist;
}

bool vocabDrillTranscriptMatches({
  required String transcript,
  required String target,
  List<String> expectedSentences = const [],
}) {
  final spoken = normalizeVocabDrillText(transcript);
  final goal = normalizeVocabDrillText(target);
  if (spoken.isEmpty || goal.isEmpty) return false;

  if (_matchesNormalized(spoken, goal)) return true;

  final expanded = _expandDigitsToWords(spoken);
  if (expanded != spoken && _matchesNormalized(expanded, goal)) return true;

  final sentences = expectedSentences.isEmpty
      ? expectedSentencesForVocabTarget(target)
      : expectedSentences;
  for (final sentence in sentences) {
    final expected = normalizeVocabDrillText(sentence);
    if (expected.isEmpty) continue;
    if (_matchesNormalized(spoken, expected)) return true;
    if (expanded != spoken && _matchesNormalized(expanded, expected)) {
      return true;
    }
  }

  // Token soft-match: every target token appears (fuzzy) in the transcript.
  final goalTokens =
      goal.split(RegExp(r'[\s-]+')).where((t) => t.isNotEmpty).toList();
  final spokenTokens =
      spoken.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  if (goalTokens.isEmpty || spokenTokens.isEmpty) return false;
  return goalTokens.every(
    (g) => spokenTokens.any((s) => _fuzzyToken(s, g)),
  );
}

bool _matchesNormalized(String transcript, String target) {
  if (transcript == target) return true;
  if (transcript.contains(target)) return true;

  final targetWords =
      target.split(RegExp(r'[\s-]+')).where((w) => w.isNotEmpty);
  if (targetWords.length > 1) {
    return targetWords.every((w) => transcript.contains(w));
  }

  // Whole-utterance fuzzy only when lengths are comparable (single word vs
  // short mishear). Long carrier phrases fall through to token matching.
  if ((transcript.length - target.length).abs() > 4) return false;
  final maxDist =
      target.length <= 3 ? 1 : (target.length * 0.45).ceil().clamp(1, 3);
  return _levenshtein(transcript, target) <= maxDist;
}

const _numberOnes = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine',
];

const _numberTeens = [
  'ten',
  'eleven',
  'twelve',
  'thirteen',
  'fourteen',
  'fifteen',
  'sixteen',
  'seventeen',
  'eighteen',
  'nineteen',
];

const _numberTens = [
  '',
  '',
  'twenty',
  'thirty',
  'forty',
  'fifty',
  'sixty',
  'seventy',
  'eighty',
  'ninety',
];

String? _numberToWords(int n) {
  if (n < 0 || n > 100) return null;
  if (n < 10) return _numberOnes[n];
  if (n < 20) return _numberTeens[n - 10];
  if (n == 100) return 'one hundred';
  final tens = _numberTens[n ~/ 10];
  final ones = n % 10;
  return ones == 0 ? tens : '$tens ${_numberOnes[ones]}';
}

String _expandDigitsToWords(String text) {
  return text.replaceAllMapped(RegExp(r'\b\d{1,3}\b'), (match) {
    final raw = match[0]!;
    return _numberToWords(int.parse(raw)) ?? raw;
  });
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
