import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../events/data/events_repository.dart';
import '../../../domain/entities/entities.dart';
import '../presentation/speak_card_routes.dart';

/// Same JSON shape as Emoji Speak Endless (`weekKey`, `resetsIn`, `top`, `me`).
typedef WordCardsLeaderboard = EmojiSpeakEndlessWeeklyLeaderboard;

final wordCardsLeaderboardProvider =
    FutureProvider.autoDispose<WordCardsLeaderboard>((ref) async {
  final prefs = ref.watch(sharedPreferencesProvider);
  final localBest = prefs.getInt(SpeakCardRoutes.endlessBestKey) ?? 0;
  final dio = ref.read(dioProvider);
  final avatarId = ref.read(avatarIdProvider);

  // Same as Emoji Speak: push the local best before reading the board so a
  // missed submit on the result screen still lands.
  if (localBest > 0) {
    try {
      // syncOnly: classic re-seed must not write the active event board.
      await _postScore(
        dio,
        score: localBest,
        avatarId: avatarId,
        syncOnly: true,
      );
    } catch (e) {
      debugPrint('Word Cards Endless score sync failed: $e');
    }
  }

  final response = await dio.get<Map<String, dynamic>>(
    '/mini-games/word-cards-endless/weekly-leaderboard',
  );
  return WordCardsLeaderboard.fromJson(response.data ?? const {});
});

/// Saves this week's best (server keeps the max) and returns the new rank.
Future<int?> submitWordCardsEndlessScore(
  WidgetRef ref, {
  required int score,
}) async {
  final rank = await _postScore(
    ref.read(dioProvider),
    score: score,
    avatarId: ref.read(avatarIdProvider),
  );
  ref.invalidate(wordCardsLeaderboardProvider);
  ref.invalidate(activeEventsProvider);
  ref.invalidate(eventLeaderboardProvider);
  return rank;
}

Future<int?> _postScore(
  Dio dio, {
  required int score,
  required String avatarId,
  bool syncOnly = false,
}) async {
  final response = await dio.post<Map<String, dynamic>>(
    '/mini-games/word-cards-endless/score',
    data: {
      'score': score,
      if (avatarId.isNotEmpty) 'avatarId': avatarId,
      if (syncOnly) 'syncOnly': true,
    },
  );
  return (response.data?['rank'] as num?)?.toInt();
}

