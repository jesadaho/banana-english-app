import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';
import 'emoji_speak_pools.dart';

/// Local completion for Emoji Speak mini-games (not synced to lesson progress).
abstract final class EmojiSpeakProgress {
  static String _key(String userId, String poolId) =>
      'emoji_speak_completed_${userId}_$poolId';

  static String _perfectKey(String userId, String poolId) =>
      'emoji_speak_perfect_${userId}_$poolId';

  static String _perfectListKey(String userId) =>
      'emoji_speak_perfect_ids_$userId';

  static bool isCompleted(
    SharedPreferences prefs, {
    required String userId,
    required String poolId,
  }) {
    return prefs.getBool(_key(userId, poolId)) ?? false;
  }

  static Set<String> perfectPoolIds(
    SharedPreferences prefs, {
    required String userId,
  }) {
    final ids = <String>{
      ...?prefs.getStringList(_perfectListKey(userId)),
    };
    final prefix = 'emoji_speak_perfect_${userId}_';
    for (final key in prefs.getKeys()) {
      if (key.startsWith(prefix) && prefs.getBool(key) == true) {
        ids.add(key.substring(prefix.length));
      }
    }
    return ids;
  }

  static bool isPerfect(
    SharedPreferences prefs, {
    required String userId,
    required String poolId,
  }) {
    if (prefs.getBool(_perfectKey(userId, poolId)) == true) return true;
    return perfectPoolIds(prefs, userId: userId).contains(poolId);
  }

  static Future<void> markCompleted(
    SharedPreferences prefs, {
    required String userId,
    required String poolId,
  }) {
    return prefs.setBool(_key(userId, poolId), true);
  }

  static Future<void> markPerfect(
    SharedPreferences prefs, {
    required String userId,
    required String poolId,
  }) async {
    await prefs.setBool(_perfectKey(userId, poolId), true);
    final ids = perfectPoolIds(prefs, userId: userId);
    if (ids.contains(poolId)) return;
    await prefs.setStringList(_perfectListKey(userId), [...ids, poolId]);
  }
}

/// Completed Emoji Speak pool ids for the current anonymous user.
final emojiSpeakCompletedProvider =
    NotifierProvider<EmojiSpeakCompletedNotifier, Set<String>>(
  EmojiSpeakCompletedNotifier.new,
);

final emojiSpeakPerfectProvider =
    NotifierProvider<EmojiSpeakPerfectNotifier, Set<String>>(
  EmojiSpeakPerfectNotifier.new,
);

const _emojiSpeakPoolIds = [
  'emoji_speak_first_contact',
  'emoji_speak_people_around_you',
  'emoji_speak_numbers_daily_utility',
  'emoji_speak_expressing_yourself',
  'emoji_speak_ee_about_me_daily_routine',
  'emoji_speak_ee_about_me_food',
  'emoji_speak_ee_about_me_home',
  'emoji_speak_ee_about_me_jobs',
  'emoji_speak_ee_about_me_activities',
  'emoji_speak_ee_about_me_animals',
  'emoji_speak_ee_about_me_personality',
  'emoji_speak_ee_everyday_life_clothes',
  'emoji_speak_ee_everyday_life_menu',
  'emoji_speak_ee_everyday_life_coffee',
  'emoji_speak_ee_everyday_life_places',
  'emoji_speak_ee_everyday_life_vehicles',
  'emoji_speak_ee_everyday_life_countries',
  'emoji_speak_ee_everyday_life_3',
  'emoji_speak_ee_stories_1',
  'emoji_speak_ee_stories_2',
  'emoji_speak_ee_stories_3',
];

class EmojiSpeakCompletedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final completed = <String>{};
    for (final poolId in _emojiSpeakPoolIds) {
      if (EmojiSpeakProgress.isCompleted(
        prefs,
        userId: userId,
        poolId: poolId,
      )) {
        completed.add(poolId);
      }
    }
    return completed;
  }

  Future<void> markCompleted(String poolId) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await EmojiSpeakProgress.markCompleted(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}

class EmojiSpeakPerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return EmojiSpeakProgress.perfectPoolIds(prefs, userId: userId);
  }

  Future<void> markPerfect(String poolId) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await EmojiSpeakProgress.markPerfect(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}

/// Identity includes the prompt so identical answers in different tasks count separately.
String emojiSpeakPracticeKey(EmojiSpeakItem item) => jsonEncode([
  item.emoji.trim(), item.answer.trim().toLowerCase(),
  (item.promptTh ?? '').trim(),
]);

/// Authoritative item identities, not the randomly dealt round size.
/// Falls back to the bundled pools when the API has no catalog yet (older
/// deploy → 404) or the request fails, so the card never shows "Retry".
final emojiSpeakPracticeCatalogProvider = FutureProvider<Map<String, Set<String>>>((ref) async {
  final catalog = <String, Set<String>>{
    for (final id in EmojiSpeakPools.poolIds)
      id: {for (final item in EmojiSpeakPools.poolFor(id)!) emojiSpeakPracticeKey(item)},
  };
  try {
    final response = await ref.watch(dioProvider).get<Map<String, dynamic>>(
      '/mini-games/emoji-speak/progress-catalog',
    );
    final pools = response.data?['pools'] as Map<String, dynamic>? ?? {};
    for (final entry in pools.entries) {
      final keys = (entry.value as List).cast<String>().toSet();
      if (keys.isNotEmpty) catalog[entry.key] = keys;
    }
  } catch (_) {
    // Bundled catalog is good enough for the progress bar.
  }
  return catalog;
});

final emojiSpeakPracticedProvider = NotifierProvider.family<
    EmojiSpeakPracticedNotifier, Set<String>, String>(EmojiSpeakPracticedNotifier.new);

class EmojiSpeakPracticedNotifier extends FamilyNotifier<Set<String>, String> {
  late SharedPreferences _prefs;
  late String _storageKey;
  Future<void> _writes = Future<void>.value();

  @override
  Set<String> build(String poolId) {
    _prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    _storageKey = 'emoji_speak_practiced_v1_${userId}_$poolId';
    return (_prefs.getStringList(_storageKey) ?? const <String>[]).toSet();
  }

  Future<void> markPracticed(EmojiSpeakItem item) {
    final key = emojiSpeakPracticeKey(item);
    if (state.contains(key)) return _writes;
    state = {...state, key};
    final snapshot = state.toList()..sort();
    final storageKey = _storageKey;
    final prefs = _prefs;
    // Serialize writes so a late earlier save cannot overwrite newer progress.
    _writes = _writes.catchError((Object _) {}).then((_) async {
      await prefs.setStringList(storageKey, snapshot);
    });
    return _writes;
  }
}
