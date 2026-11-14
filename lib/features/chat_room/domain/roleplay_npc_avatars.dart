import '../../../domain/entities/entities.dart';

/// Person-face emoji for Around Town / roleplay NPCs (not props like 🍽️/☕).
abstract final class RoleplayNpcAvatars {
  /// Resolve a human emoji for [name] / [label] / [emoji].
  static String personEmojiFor({
    String? name,
    String? label,
    String? emoji,
  }) {
    final key = _normalize('${name ?? ''} ${label ?? ''}');
    final e = emoji?.trim() ?? '';

    if (_matches(key, const [
          'server',
          'waiter',
          'waitress',
          'พนักงานร้านอาหาร',
        ]) ||
        e == '🍽️') {
      return '👩‍🍳';
    }
    if (_matches(key, const ['barista', 'บาริสต้า']) || e == '☕') {
      return '🧔';
    }
    if (_matches(key, const [
          'shop assistant',
          'shop',
          'assistant',
          'พนักงานร้าน',
          'พนักงานขาย',
        ]) ||
        e == '🛍️') {
      return '👩';
    }
    if (_matches(key, const [
          'local guide',
          'local',
          'guide',
          'คนท้องถิ่น',
        ]) ||
        e == '👨' ||
        e == '👩') {
      return e == '👩' ? '👩' : '👨';
    }
    if (_matches(key, const [
          'ticket seller',
          'พนักงานขายตั๋ว',
        ]) ||
        e == '🎫') {
      return '👨‍💼';
    }

    // Already a person emoji — keep it.
    if (_looksLikePersonEmoji(e)) return e;

    // Unknown prop emoji → generic person.
    if (e.isNotEmpty) return '🧑';
    return '🧑';
  }

  /// Female NPCs → true; male / unknown → false.
  static bool isFemale({
    String? name,
    String? label,
    String? emoji,
  }) {
    final key = _normalize('${name ?? ''} ${label ?? ''}');
    final person = personEmojiFor(name: name, label: label, emoji: emoji);

    if (_matches(key, const [
      'waitress',
      'shop assistant',
      'server',
      'พนักงานร้านอาหาร',
      'พนักงานร้าน',
      'พนักงานขาย',
    ])) {
      // Prefer emoji when present (e.g. male cook).
      if (person == '👨‍🍳' || person == '🧔' || person == '👨') return false;
      return true;
    }
    if (_matches(key, const [
      'barista',
      'local guide',
      'ticket seller',
      'waiter',
      'บาริสต้า',
      'คนท้องถิ่น',
      'พนักงานขายตั๋ว',
    ])) {
      return false;
    }

    const female = {'👩', '👩‍🍳', '👩‍💼'};
    const male = {'👨', '🧔', '👨‍🍳', '👨‍💼'};
    if (female.contains(person)) return true;
    if (male.contains(person)) return false;
    return false;
  }

  static bool _looksLikePersonEmoji(String e) {
    if (e.isEmpty) return false;
    const people = {
      '👨',
      '👩',
      '🧑',
      '🧔',
      '👩‍🍳',
      '👨‍🍳',
      '🧑‍🍳',
      '👩‍💼',
      '👨‍💼',
      '🧑‍💼',
    };
    return people.contains(e);
  }

  /// NPC voice/style only after the learner starts roleplay.
  ///
  /// The intro beat preloads [roleplayNpc] so the hero card can fade in, but
  /// Teacher B is still speaking ("ต่อไปครูพี่บีจะเป็นบาริสต้า…").
  static bool usesNpcVoice({
    required RoleplayIntroPrompt? roleplayIntro,
    required RoleplayNpcPrompt? roleplayNpc,
  }) {
    return roleplayNpc != null && roleplayIntro == null;
  }

  static String _normalize(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static bool _matches(String key, List<String> needles) {
    if (key.isEmpty) return false;
    for (final n in needles) {
      final needle = n.toLowerCase();
      if (key == needle || key.contains(needle)) return true;
    }
    return false;
  }
}
