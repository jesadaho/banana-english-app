/// Whisper bias phrase for Emoji Speak answers (disambiguate known confusions).
String sttLikelyPhraseForEmojiSpeak(String answer) {
  final a = answer.trim();
  if (a.toLowerCase() == 'teacher') {
    return 'Teacher. Teacher is a job.';
  }
  final compact = a.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  if (compact == 'am') {
    return 'I wake up at 7 AM. AM. A M.';
  }
  if (compact == 'pm') {
    return 'I go to sleep at 11 PM. PM. P M.';
  }
  return a;
}

/// Shared STT matching for Emoji Speak (mini-game + in-chat lesson puzzle).
bool matchesEmojiSpeakAnswer(String transcript, String target) {
  final normalizedTranscript = normalizeEmojiSpeakSpeech(transcript);
  final normalizedTarget = normalizeEmojiSpeakSpeech(target);
  if (normalizedTranscript.isEmpty || normalizedTarget.isEmpty) {
    // Thai-script STT (e.g. ทีชเชอร์) normalizes to empty — still allow aliases.
    if (_matchesKnownAliases(
        transcript,
        normalizedTarget.isEmpty
            ? target.toLowerCase().trim()
            : normalizedTarget)) {
      return true;
    }
    return false;
  }

  if (_matchesLoose(normalizedTranscript, normalizedTarget)) return true;
  if (_matchesKnownAliases(transcript, normalizedTarget)) return true;

  final expanded = normalizeEmojiSpeakSpeech(_expandDigitsToWords(transcript));
  if (expanded != normalizedTranscript &&
      _matchesLoose(expanded, normalizedTarget)) {
    return true;
  }
  return false;
}

/// Match against [answer] or any entry in [acceptedAnswers] (Endless pools).
bool matchesEmojiSpeakAccepted(
  String transcript, {
  required String answer,
  List<String> acceptedAnswers = const [],
}) {
  if (matchesEmojiSpeakAnswer(transcript, answer)) return true;
  for (final alt in acceptedAnswers) {
    final a = alt.trim();
    if (a.isEmpty) continue;
    if (matchesEmojiSpeakAnswer(transcript, a)) return true;
  }
  return false;
}

/// Strip punctuation / collapse spaces for easy STT matching.
String normalizeEmojiSpeakSpeech(String raw) {
  return raw
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Common Whisper / Thai-accent confusions for short vocab targets.
const _emojiSpeakAliases = <String, List<String>>{
  // Classic Whisper miss: "teacher" → "T-shirt"
  'teacher': [
    't shirt',
    'tshirt',
    'tee shirt',
    'teeshirt',
    't-shirt',
    'techer',
    'teecher',
    'teach her',
    'teacha',
    'ทีชเชอร์',
    'ทีชเชอ',
  ],
  // GCP and DeepInfra hear the drink "tea" as the letter name.
  'tea': ['t', 'tt', 'ttt', 't t', 't t t', 'tee', 'ti', 'ที', 'ชา'],
  'rice': ['rise', 'reis', 'rys', 'raih'],
  'united states': ['usa', 'u s a', 'us', 'america', 'the united states'],
  'united kingdom': ['uk', 'u k', 'britain', 'great britain', 'england'],
  'south korea': ['korea', 's korea'],
  // Whisper often hears "AM" as one syllable ("am" / "em").
  'am': ['am', 'em', 'aim', 'a m', 'a.m', 'a.m.'],
  'pm': ['pm', 'p m', 'p.m', 'p.m.', 'pee em'],
  'a m': ['am', 'em', 'aim', 'a m', 'a.m', 'a.m.'],
  'p m': ['pm', 'p m', 'p.m', 'p.m.', 'pee em'],
  'one hundred': ['hundred', 'a hundred', '1 hundred'],
  'thirty five': ['thirtyfive'],
  'sixty two': ['sixtytwo'],
  'wake up': ['wakeup', 'woke up'],
};

bool _matchesKnownAliases(String rawTranscript, String normalizedTarget) {
  final aliases = _emojiSpeakAliases[normalizedTarget];
  if (aliases == null || aliases.isEmpty) return false;

  final rawLower = rawTranscript.toLowerCase().trim();
  final compactRaw = rawLower.replaceAll(RegExp(r'[\s\-]+'), '');
  final normalized = normalizeEmojiSpeakSpeech(rawTranscript);
  final compactNorm = normalized.replaceAll(' ', '');

  for (final alias in aliases) {
    final a = alias.toLowerCase().trim();
    if (a.isEmpty) continue;
    // Thai / non-Latin aliases: substring on raw.
    if (RegExp(r'[^\x00-\x7F]').hasMatch(a)) {
      if (rawLower.contains(a)) return true;
      continue;
    }
    final na = normalizeEmojiSpeakSpeech(a);
    final ca = na.replaceAll(' ', '');
    if (na.isEmpty) continue;
    // A one-letter stand-in such as "t" for "tea" must be the whole take.
    // Substring matching would accept any word that merely contains that letter.
    if (ca.length == 1) {
      if (normalized == na || compactNorm == ca || compactRaw == ca) {
        return true;
      }
      continue;
    }
    if (normalized == na ||
        normalized.contains(na) ||
        compactNorm == ca ||
        compactRaw == ca ||
        compactRaw.contains(ca)) {
      return true;
    }
  }
  return false;
}

bool _matchesLoose(String transcript, String target) {
  if (target == 'am' || target == 'pm') {
    return _transcriptHasAmPmPeriod(transcript, target);
  }

  if (transcript.contains(target)) return true;

  if (target == 'thank you' &&
      (transcript.contains('thanks') ||
          transcript.contains('thank') ||
          transcript.contains('thankyou'))) {
    return true;
  }
  if (target == 'hello' &&
      (transcript.contains('hallo') || transcript.contains('helo'))) {
    return true;
  }

  final targetWords =
      target.split(' ').where((w) => w.isNotEmpty).toList(growable: false);
  if (targetWords.length > 1) {
    return targetWords.every((w) => _transcriptHasWord(transcript, w));
  }

  if (_transcriptHasWord(transcript, target)) return true;
  return _soundsLikeTarget(transcript, target);
}

/// Same spoken shape, even when Whisper changes a vowel or writes rice as reis.
bool _soundsLikeTarget(String transcript, String target) {
  if (target.contains(' ') || target.length < 3) return false;
  final targetSound = _spokenSound(target);
  if (targetSound.isEmpty) return false;
  for (final token in transcript.split(' ')) {
    if (token.length < 3) continue;
    if ((token.length - target.length).abs() > 2) continue;
    if (token[0] != target[0]) continue;
    if (_spokenSound(token) == targetSound) return true;
  }
  return false;
}

String _spokenSound(String raw) {
  var word = raw.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
  if (word.isEmpty) return '';
  word = word.replaceAll('ph', 'f');
  word = word.replaceAllMapped(RegExp(r'c(?=[eiy])'), (_) => 's');
  if (word.endsWith('e') && word.length > 2) {
    word = word.substring(0, word.length - 1);
  }
  word = word
      .replaceAll('ei', 'i')
      .replaceAll('ie', 'i')
      .replaceAll('ee', 'i')
      .replaceAll('ea', 'i');
  final firstVowel = RegExp(r'[aeiou]').firstMatch(word)?.group(0) ?? '';
  final consonants = StringBuffer(word[0]);
  for (var i = 1; i < word.length; i++) {
    final ch = word[i];
    if ('aeiou'.contains(ch)) continue;
    if (consonants.toString().endsWith(ch)) continue;
    consonants.write(ch);
  }
  return '$consonants$firstVowel';
}

/// Accept "AM"/"PM" alone or inside a sentence (e.g. I wake up at 7 AM).
bool _transcriptHasAmPmPeriod(String transcript, String period) {
  if (_transcriptHasWord(transcript, period)) return true;

  if (period == 'am') {
    for (final alias in const ['em', 'aim']) {
      if (_transcriptHasWord(transcript, alias)) return true;
    }
  }

  final words =
      transcript.split(' ').where((w) => w.isNotEmpty).toList(growable: false);
  for (var i = 0; i < words.length - 1; i++) {
    if (period == 'am' && words[i] == 'a' && words[i + 1] == 'm') return true;
    if (period == 'pm' && words[i] == 'p' && words[i + 1] == 'm') return true;
  }

  return false;
}

bool _transcriptHasWord(String transcript, String word) {
  if (transcript.contains(word)) return true;

  for (final token in transcript.split(' ')) {
    if (token.isEmpty) continue;
    if (_fuzzyEqual(token, word)) return true;
  }

  final compact = transcript.replaceAll(' ', '');
  if (compact != transcript && _fuzzyEqual(compact, word)) return true;

  return _fuzzyEqual(transcript, word);
}

bool _fuzzyEqual(String a, String b) {
  if (a == b) return true;
  if (a.isEmpty || b.isEmpty) return false;

  final distance = _levenshtein(a, b);
  if (b.length <= 2) return distance == 0;
  if (b.length <= 4) return distance <= 1;
  final allowed = (b.length * 0.55).ceil().clamp(2, b.length);
  return distance <= allowed;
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
