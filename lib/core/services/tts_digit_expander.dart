/// Expands Arabic digits to spoken words for TTS engines that mis-read
/// digits in mixed Thai/English (e.g. Gemini 2.5 TTS).
///
/// Display text stays unchanged — only the string sent to TTS is expanded.
abstract final class TtsDigitExpander {
  static final _thaiLetter = RegExp(r'[\u0E00-\u0E7F]');
  static final _latinLetter = RegExp(r'[A-Za-z]');

  static const _thaiOnes = [
    'ศูนย์',
    'หนึ่ง',
    'สอง',
    'สาม',
    'สี่',
    'ห้า',
    'หก',
    'เจ็ด',
    'แปด',
    'เก้า',
  ];

  static const _enOnes = [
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

  static const _enTeens = [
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

  static const _enTens = [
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

  /// Replaces standalone integers with Thai or English number words based on
  /// nearby script. Skips clock times like `7:30`.
  static String expand(String input) {
    if (input.isEmpty) return input;

    final out = StringBuffer();
    var i = 0;
    while (i < input.length) {
      final code = input.codeUnitAt(i);
      if (!_isDigitCode(code)) {
        out.writeCharCode(code);
        i++;
        continue;
      }

      final start = i;
      while (i < input.length && _isDigitCode(input.codeUnitAt(i))) {
        i++;
      }

      // Keep digital clock times (e.g. 7:30, 10:45) as digits.
      if (i < input.length &&
          input[i] == ':' &&
          i + 1 < input.length &&
          _isDigitCode(input.codeUnitAt(i + 1))) {
        out.write(input.substring(start, i));
        continue;
      }
      // Also skip the mm part when we already kept HH: — handled by writing
      // digits normally when preceded by colon+digits above; mm alone is fine
      // to expand only if not preceded by `:`.
      if (start > 0 && input[start - 1] == ':') {
        out.write(input.substring(start, i));
        continue;
      }

      final raw = input.substring(start, i);
      final n = int.tryParse(raw);
      if (n == null || n > 100) {
        out.write(raw);
        continue;
      }

      final lang = _languageNear(input, start, i);
      final spoken = switch (lang) {
        _Lang.thai => _toThai(n),
        _Lang.english => _toEnglish(n),
        null => raw,
      };
      out.write(spoken);
    }

    return out.toString();
  }

  static bool _isDigitCode(int code) => code >= 0x30 && code <= 0x39;

  /// Prefer the nearest Thai/Latin letter. Teaching lines like
  /// `zero, 1 คือ one` must read `หนึ่ง` not `one` — looking backward-only
  /// falsely picks English from the previous number word.
  /// On equal distance, prefer Thai (digit→English maps are Thai-framed).
  static _Lang? _languageNear(String input, int start, int end) {
    // Strong local cue: digit + Thai mapper ("คือ" / "อ่านว่า").
    final after = input.substring(end, (end + 12).clamp(0, input.length));
    if (RegExp(r'^\s*(คือ|อ่านว่า)').hasMatch(after)) {
      return _Lang.thai;
    }
    final before = input.substring((start - 12).clamp(0, start), start);
    if (RegExp(r'(เลข|ตัว)\s*$').hasMatch(before)) {
      return _Lang.thai;
    }

    int? thaiDist;
    int? englishDist;

    for (var i = 0; i < input.length; i++) {
      if (i >= start && i < end) continue;
      final ch = input[i];
      final dist = i < start ? start - i : i - end + 1;
      if (_thaiLetter.hasMatch(ch)) {
        if (thaiDist == null || dist < thaiDist) thaiDist = dist;
      } else if (_latinLetter.hasMatch(ch)) {
        if (englishDist == null || dist < englishDist) englishDist = dist;
      }
    }

    if (thaiDist == null && englishDist == null) return null;
    if (thaiDist == null) return _Lang.english;
    if (englishDist == null) return _Lang.thai;
    if (thaiDist <= englishDist) return _Lang.thai;
    return _Lang.english;
  }

  static String _toThai(int n) {
    if (n < 10) return _thaiOnes[n];
    if (n == 10) return 'สิบ';
    if (n == 11) return 'สิบเอ็ด';
    if (n < 20) return 'สิบ${_thaiOnes[n - 10]}';
    if (n == 100) return 'หนึ่งร้อย';

    final tens = n ~/ 10;
    final ones = n % 10;
    final tensWord = tens == 2 ? 'ยี่สิบ' : '${_thaiOnes[tens]}สิบ';
    if (ones == 0) return tensWord;
    if (ones == 1) return '$tensWordเอ็ด';
    return '$tensWord${_thaiOnes[ones]}';
  }

  static String _toEnglish(int n) {
    if (n < 10) return _enOnes[n];
    if (n < 20) return _enTeens[n - 10];
    if (n == 100) return 'one hundred';
    final tens = n ~/ 10;
    final ones = n % 10;
    if (ones == 0) return _enTens[tens];
    return '${_enTens[tens]} ${_enOnes[ones]}';
  }
}

enum _Lang { thai, english }
