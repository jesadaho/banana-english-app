/// Strips symbols that Gemini TTS reads aloud by their Unicode name — "❌"
/// becomes "cross mark", "✅" becomes "check mark" — from the string sent to
/// the engine. Chat bubbles keep the symbols as visual cues.
abstract final class TtsTextSanitizer {
  static final _spokenSymbols = RegExp(
    r'[\u2190-\u21FF\u2300-\u27BF\u2B00-\u2BFF\uFE0F]'
    r'|[\u{1F000}-\u{1FAFF}]',
    unicode: true,
  );

  static final _repeatedSpaces = RegExp(r'[ \t]{2,}');
  static final _spacesAroundNewline = RegExp(r'[ \t]*\n[ \t]*');

  static String clean(String input) {
    if (input.isEmpty) return input;
    return input
        .replaceAll(_spokenSymbols, ' ')
        .replaceAll(_repeatedSpaces, ' ')
        .replaceAll(_spacesAroundNewline, '\n')
        .trim();
  }
}
