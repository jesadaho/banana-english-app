import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';
import '../../events/data/events_repository.dart';
import '../data/explain_it_providers.dart';
import 'explain_it_leaderboard.dart';
import 'explain_it_topics.dart';

abstract final class ExplainItProgress {
  static String _discoveredKey(String userId, String topicId) =>
      'explain_it_discovered_${userId}_$topicId';

  static String _perfectKey(String userId) => 'explain_it_perfect_$userId';

  static String _playedKey(String userId) => 'explain_it_played_$userId';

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
    required String itemId,
  }) async {
    final current = discoveredIds(prefs, userId: userId, topicId: topicId);
    if (current.contains(itemId)) return;
    await prefs.setStringList(
      _discoveredKey(userId, topicId),
      [...current, itemId],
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

  static Future<void> markPlayed(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) async {
    final current = playedTopicIds(prefs, userId: userId);
    if (current.contains(topicId)) return;
    await prefs.setStringList(_playedKey(userId), [...current, topicId]);
  }
}

final explainItDiscoveredProvider =
    NotifierProvider<ExplainItDiscoveredNotifier, Map<String, int>>(
  ExplainItDiscoveredNotifier.new,
);

class ExplainItDiscoveredNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return {
      for (final topic in ExplainItTopics.all)
        topic.id: ExplainItProgress.discoveredCount(
          prefs,
          userId: userId,
          topicId: topic.id,
        ),
    };
  }

  Future<void> markDiscovered({
    required String topicId,
    required String itemId,
  }) async {
    if (ExplainItTopics.isChallenge(topicId)) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await ExplainItProgress.markDiscovered(
      prefs,
      userId: userId,
      topicId: topicId,
      itemId: itemId,
    );
    state = {
      for (final topic in ExplainItTopics.all)
        topic.id: ExplainItProgress.discoveredCount(
          prefs,
          userId: userId,
          topicId: topic.id,
        ),
    };
  }
}

final explainItPerfectProvider =
    NotifierProvider<ExplainItPerfectNotifier, Set<String>>(
  ExplainItPerfectNotifier.new,
);

class ExplainItPerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return ExplainItProgress.perfectTopicIds(prefs, userId: userId);
  }

  Future<void> markPerfect({required String topicId}) async {
    if (ExplainItTopics.isChallenge(topicId)) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await ExplainItProgress.markPerfect(
      prefs,
      userId: userId,
      topicId: topicId,
    );
    state = ExplainItProgress.perfectTopicIds(prefs, userId: userId);
  }
}

final explainItPlayedProvider =
    NotifierProvider<ExplainItPlayedNotifier, Set<String>>(
  ExplainItPlayedNotifier.new,
);

class ExplainItPlayedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return ExplainItProgress.playedTopicIds(prefs, userId: userId);
  }

  Future<void> markPlayed({required String topicId}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await ExplainItProgress.markPlayed(
      prefs,
      userId: userId,
      topicId: topicId,
    );
    state = ExplainItProgress.playedTopicIds(prefs, userId: userId);
  }
}

abstract final class ExplainItHighScore {
  static String _key(String userId, String topicId) =>
      'explain_it_high_score_${userId}_$topicId';

  static int read(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
  }) {
    return prefs.getInt(_key(userId, topicId)) ?? 0;
  }

  static Future<bool> saveIfBetter(
    SharedPreferences prefs, {
    required String userId,
    required String topicId,
    required int score,
  }) async {
    final current = read(prefs, userId: userId, topicId: topicId);
    if (score <= current) return false;
    await prefs.setInt(_key(userId, topicId), score);
    return true;
  }
}

final explainItChallengeHighScoreProvider =
    NotifierProvider<ExplainItChallengeHighScoreNotifier, int>(
  ExplainItChallengeHighScoreNotifier.new,
);

class ExplainItChallengeHighScoreNotifier extends Notifier<int> {
  @override
  int build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return ExplainItHighScore.read(
      prefs,
      userId: userId,
      topicId: ExplainItTopics.challengeId,
    );
  }

  Future<bool> submitScore(int score) async {
    const topicId = ExplainItTopics.challengeId;
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    final beat = await ExplainItHighScore.saveIfBetter(
      prefs,
      userId: userId,
      topicId: topicId,
      score: score,
    );
    if (beat) state = score;

    try {
      await ref.read(explainItRepositoryProvider).submitScore(
            topicId: topicId,
            score: score,
            avatarId: ref.read(avatarIdProvider),
          );
      ref.invalidate(explainItChallengeLeaderboardProvider);
      ref.invalidate(activeEventsProvider);
      ref.invalidate(eventLeaderboardProvider);
    } catch (e, st) {
      debugPrint('Explain It challenge leaderboard submit failed: $e\n$st');
    }

    return beat;
  }
}

final explainItChallengeLeaderboardProvider =
    FutureProvider.autoDispose<ExplainItLeaderboard>((ref) async {
  const topicId = ExplainItTopics.challengeId;
  final repo = ref.watch(explainItRepositoryProvider);
  final localHigh = ref.watch(explainItChallengeHighScoreProvider);
  final avatarId = ref.watch(avatarIdProvider);

  if (localHigh > 0) {
    try {
      // syncOnly: do not import this all-time high into an active event board.
      await repo.submitScore(
        topicId: topicId,
        score: localHigh,
        avatarId: avatarId,
        syncOnly: true,
      );
    } catch (e) {
      debugPrint('Explain It challenge leaderboard sync failed: $e');
    }
  }

  return repo.fetchLeaderboard(topicId);
});

/// Back-compat aliases used by older settings invalidation paths.
final explainItDemoHighScoreProvider = explainItChallengeHighScoreProvider;
final explainItDemoLeaderboardProvider = explainItChallengeLeaderboardProvider;
