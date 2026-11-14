import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';
import '../domain/speak_card_rules.dart';

String _wordKey(String answer) => answer.trim().toLowerCase();

/// Unique correctly recalled words, not a round score or a mastery estimate.
final wordCardsProgressProvider =
    StateNotifierProvider<WordCardsProgress, Map<String, Set<String>>>((ref) {
  return WordCardsProgress(ref.watch(sharedPreferencesProvider));
});

class WordCardsProgress extends StateNotifier<Map<String, Set<String>>> {
  WordCardsProgress(this._prefs)
      : super({
          for (final pack in SpeakCardPack.all())
            pack.id: (_prefs.getStringList(storageKey(pack.id)) ?? [])
                .map(_wordKey)
                .where(pack.items.map((item) => _wordKey(item.answer)).contains)
                .toSet(),
        });

  final SharedPreferences _prefs;

  static String storageKey(String packId) =>
      'word_cards_recalled_words_v1_$packId';

  Future<void> recordCorrect(String packId, String answer) async {
    final pack = SpeakCardPack.byId(packId);
    final word = _wordKey(answer);
    if (pack == null ||
        !pack.items.any((item) => _wordKey(item.answer) == word)) {
      return;
    }
    final previous = state[packId] ?? <String>{};
    if (previous.contains(word)) return;
    final updated = {...previous, word};
    state = {...state, packId: updated};
    await _prefs.setStringList(storageKey(packId), updated.toList()..sort());
  }
}
