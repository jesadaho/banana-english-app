/// Splits mixed Thai/English text into language segments for hybrid TTS.
abstract final class TtsTextTokenizer {
  static final _latinLetter = RegExp(r'[A-Za-z]');
  static final _thaiLetter = RegExp(r'[\u0E00-\u0E7F]');

  static List<TtsSegment> tokenize(String input) {
    if (input.trim().isEmpty) return [];

    final segments = <_MutableSegment>[];
    final buffer = StringBuffer();
    String? activeLang;

    void flush() {
      final text = buffer.toString().trim();
      buffer.clear();
      if (text.isEmpty || activeLang == null) return;

      final last = segments.isNotEmpty ? segments.last : null;
      if (last != null && last.languageCode == activeLang) {
        last.text = '${last.text} $text';
      } else {
        segments.add(_MutableSegment(text, activeLang!));
      }
    }

    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final lang = _languageForChar(char);
      if (lang == null) {
        buffer.write(char);
        continue;
      }

      if (activeLang != null && lang != activeLang) {
        flush();
      }

      activeLang ??= lang;
      activeLang = lang;
      buffer.write(char);
    }

    flush();

    return segments
        .map((s) =>
            TtsSegment(text: s.text.trim(), languageCode: s.languageCode))
        .where((s) => s.text.isNotEmpty)
        .toList();
  }

  static String? _languageForChar(String char) {
    if (_thaiLetter.hasMatch(char)) return TtsSegment.thai;
    if (_latinLetter.hasMatch(char)) return TtsSegment.english;
    return null;
  }
}

/// A text chunk with its TTS language.
class TtsSegment {
  const TtsSegment({required this.text, required this.languageCode});

  final String text;
  final String languageCode;

  static const thai = 'th-TH';
  static const english = 'en-US';
}

class _MutableSegment {
  _MutableSegment(this.text, this.languageCode);

  String text;
  final String languageCode;
}
