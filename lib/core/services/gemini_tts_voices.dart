/// Gemini TTS prebuilt voice names + legacy aliases.
///
/// Official voices: https://ai.google.dev/gemini-api/docs/speech-generation
abstract final class GeminiTtsVoices {
  static const teacherDefault = 'Sadachbia'; // Lively — Teacher B only
  static const femaleNpc = 'Aoede'; // breezy — replaces legacy "Breeze"
  static const maleNpc = 'Puck';

  /// Foundation conversation partners — one prebuilt per named character.
  static const max = 'Achird'; // Friendly — young classmate / buddy
  static const bogy = 'Puck'; // Upbeat — A2 teammate Bogy
  static const john = 'Iapetus'; // Clear — unhurried native staff
  static const minnie = 'Autonoe'; // Bright — young Teacher Minnie
  static const mali = 'Callirrhoe'; // Easy-going — shop & ticket clerk
  static const mia = 'Leda'; // Youthful — video-call / casual friend
  static const may = mia; // Same youthful female voice — cover character May
  static const nina = 'Zephyr'; // Bright — energetic Teacher Nina

  static const _aliases = <String, String>{
    'breeze': femaleNpc,
    'breez': femaleNpc,
  };

  /// Map legacy / typo voice names to a supported Gemini TTS voice.
  static String normalize(String? raw, {String fallback = teacherDefault}) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return fallback;
    final alias = _aliases[trimmed.toLowerCase()];
    return alias ?? trimmed;
  }

  /// Roleplay NPC voice by gender — never Teacher B ([teacherDefault]).
  static String forRoleplayNpc({required bool female}) =>
      female ? femaleNpc : maleNpc;

  /// Named Foundation / mission partner, or null to keep the session default.
  static String? forNamedSpeaker(String? name) {
    switch (name) {
      case 'Max':
        return max;
      case 'Bogy':
        return bogy;
      case 'John':
        return john;
      case 'Minnie':
        return minnie;
      case 'Mali':
        return mali;
      case 'Mia':
        return mia;
      case 'May':
        return may;
      default:
        return null;
    }
  }
}
