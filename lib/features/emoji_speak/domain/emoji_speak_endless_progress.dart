import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../events/data/events_repository.dart';

/// Local personal best for Emoji Speak Endless.
abstract final class EmojiSpeakEndlessProgress {
  static String _key(String userId) => 'emoji_speak_endless_high_score_$userId';

  static int highScore(SharedPreferences prefs, {required String userId}) {
    return prefs.getInt(_key(userId)) ?? 0;
  }

  static Future<bool> saveHighScoreIfBetter(
    SharedPreferences prefs, {
    required String userId,
    required int score,
  }) async {
    final current = highScore(prefs, userId: userId);
    if (score <= current) return false;
    await prefs.setInt(_key(userId), score);
    return true;
  }
}

final emojiSpeakEndlessHighScoreProvider =
    NotifierProvider<EmojiSpeakEndlessHighScoreNotifier, int>(
  EmojiSpeakEndlessHighScoreNotifier.new,
);

class EmojiSpeakEndlessHighScoreNotifier extends Notifier<int> {
  @override
  int build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return EmojiSpeakEndlessProgress.highScore(prefs, userId: userId);
  }

  Future<bool> submitScore(int score) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    final beat = await EmojiSpeakEndlessProgress.saveHighScoreIfBetter(
      prefs,
      userId: userId,
      score: score,
    );
    if (beat) {
      state = score;
    }

    // Sync all-time board (best-of upsert on server). Non-fatal if offline.
    try {
      await ref.read(miniGameRepositoryProvider).submitEmojiSpeakEndlessScore(
            score: score,
            avatarId: ref.read(avatarIdProvider),
          );
      ref.invalidate(emojiSpeakEndlessWeeklyLeaderboardProvider);
      ref.invalidate(activeEventsProvider);
      ref.invalidate(eventLeaderboardProvider);
    } catch (e, st) {
      debugPrint('Endless leaderboard submit failed: $e\n$st');
    }

    return beat;
  }
}

/// Live board: top 5 + me (server). Syncs local high first so intro is populated.
final emojiSpeakEndlessWeeklyLeaderboardProvider =
    FutureProvider.autoDispose<EmojiSpeakEndlessWeeklyLeaderboard>((ref) async {
  final repo = ref.watch(miniGameRepositoryProvider);
  final localHigh = ref.watch(emojiSpeakEndlessHighScoreProvider);
  final avatarId = ref.watch(avatarIdProvider);

  if (localHigh > 0) {
    try {
      // syncOnly: do not import this all-time high into an active event board.
      await repo.submitEmojiSpeakEndlessScore(
        score: localHigh,
        avatarId: avatarId,
        syncOnly: true,
      );
    } catch (e) {
      debugPrint('Endless leaderboard sync failed: $e');
    }
  }

  return repo.fetchEmojiSpeakEndlessWeeklyLeaderboard();
});
