import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';
import 'say_it_topics.dart';

/// Local discovered phrase ids per Say It topic (not synced to API yet).
abstract final class SayItProgress {
  static String _discoveredKey(String userId, String topicId) =>
      'say_it_discovered_${userId}_$topicId';

  static String _perfectKey(String userId) => 'say_it_perfect_$userId';

  static String _playedKey(String userId) => 'say_it_played_$userId';

  static Set<String> discoveredIds(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) {
    final raw = prefs.getStringList(_discoveredKey(userId, topicId));
    if (raw == null || raw.isEmpty) return const {};
    return raw.toSet();
  }

  static int discoveredCount(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) {
    return discoveredIds(prefs, userId: userId, topicId: topicId).length;
  }

  static Future<void> markDiscovered(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
    required String phraseId,
  }) async {
    final current = discoveredIds(prefs, userId: userId, topicId: topicId);
    if (current.contains(phraseId)) return;
    await prefs.setStringList(
      _discoveredKey(userId, topicId),
      [...current, phraseId],
    );
  }

  static Set<String> perfectTopicIds(
    SharedPreferences prefs, {
    required String userId,
  }) {
    final raw = prefs.getStringList(_perfectKey(userId));
    if (raw == null || raw.isEmpty) return const {};
    return raw.toSet();
  }

  static bool isPerfect(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) {
    return perfectTopicIds(prefs, userId: userId).contains(topicId);
  }

  static Future<void> markPerfect(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) async {
    final current = perfectTopicIds(prefs, userId: userId);
    if (current.contains(topicId)) return;
    await prefs.setStringList(_perfectKey(userId), [...current, topicId]);
  }

  static Set<String> playedTopicIds(
    SharedPreferences prefs, {
    required String userId,
  }) {
    final raw = prefs.getStringList(_playedKey(userId));
    if (raw == null || raw.isEmpty) return const {};
    return raw.toSet();
  }

  static bool hasPlayed(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) {
    return playedTopicIds(prefs, userId: userId).contains(topicId);
  }

  static Future<void> markPlayed(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) async {
    final current = playedTopicIds(prefs, userId: userId);
    if (current.contains(topicId)) return;
    await prefs.setStringList(_playedKey(userId), [...current, topicId]);
  }

  static int totalDiscovered(
    SharedPreferences prefs, {
    required String userId,
    required List<String> topicIds,
  }) {
    var sum = 0;
    for (final topicId in topicIds) {
      sum += discoveredCount(prefs, userId: userId, topicId: topicId);
    }
    return sum;
  }
}

/// Discovered phrase counts keyed by topic id for the current user.
final sayItDiscoveredProvider =
    NotifierProvider<SayItDiscoveredNotifier, Map<String, int>>(
  SayItDiscoveredNotifier.new,
);

class SayItDiscoveredNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return _countsForTopics(prefs, userId);
  }

  Map<String, int> _countsForTopics(SharedPreferences prefs, String userId) {
    return {
      for (final topic in SayItTopics.all)
        topic.id: SayItProgress.discoveredCount(
          prefs,
          userId: userId,
          topicId: topic.id,
        ),
    };
  }

  Future<void> markDiscovered({
    required String topicId,
    required String phraseId,
  }) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await SayItProgress.markDiscovered(
      prefs,
      userId: userId,
      topicId: topicId,
      phraseId: phraseId,
    );
    state = {
      ...state,
      topicId: SayItProgress.discoveredCount(
        prefs,
        userId: userId,
        topicId: topicId,
      ),
    };
  }

  /// Count for any topic, including path-only topics not in the hub catalog.
  int countFor(String topicId) =>
      state[topicId] ??
      SayItProgress.discoveredCount(
        ref.read(sharedPreferencesProvider),
        userId: ref.read(anonymousUserIdProvider),
        topicId: topicId,
      );
}

/// Topics with a perfect 7/7 round (⭐ on hub).
final sayItPerfectProvider =
    NotifierProvider<SayItPerfectNotifier, Set<String>>(
  SayItPerfectNotifier.new,
);

class SayItPerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return SayItProgress.perfectTopicIds(prefs, userId: userId);
  }

  Future<void> markPerfect({required String topicId}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await SayItProgress.markPerfect(
      prefs,
      userId: userId,
      topicId: topicId,
    );
    state = SayItProgress.perfectTopicIds(prefs, userId: userId);
  }
}

/// Topics the user has started at least once (clears NEW badge).
final sayItPlayedProvider = NotifierProvider<SayItPlayedNotifier, Set<String>>(
  SayItPlayedNotifier.new,
);

class SayItPlayedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return SayItProgress.playedTopicIds(prefs, userId: userId);
  }

  Future<void> markPlayed({required String topicId}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await SayItProgress.markPlayed(
      prefs,
      userId: userId,
      topicId: topicId,
    );
    state = SayItProgress.playedTopicIds(prefs, userId: userId);
  }
}
