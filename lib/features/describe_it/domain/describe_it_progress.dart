import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';

abstract final class DescribeItProgress {
  static String _perfectKey(String userId) => 'describe_it_perfect_$userId';
  static String _playedKey(String userId) => 'describe_it_played_$userId';

  static Set<String> perfectPoolIds(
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
    required String poolId,
  }) async {
    final current = perfectPoolIds(prefs, userId: userId);
    if (current.contains(poolId)) return;
    await prefs.setStringList(_perfectKey(userId), [...current, poolId]);
  }

  static Set<String> playedPoolIds(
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
    required String poolId,
  }) async {
    final current = playedPoolIds(prefs, userId: userId);
    if (current.contains(poolId)) return;
    await prefs.setStringList(_playedKey(userId), [...current, poolId]);
  }
}

final describeItPerfectProvider =
    StateNotifierProvider<DescribeItPerfectNotifier, Set<String>>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final userId = ref.watch(anonymousUserIdProvider);
  return DescribeItPerfectNotifier(
    prefs,
    userId,
    DescribeItProgress.perfectPoolIds(prefs, userId: userId),
  );
});

class DescribeItPerfectNotifier extends StateNotifier<Set<String>> {
  DescribeItPerfectNotifier(this._prefs, this._userId, Set<String> initial)
      : super(initial);

  final SharedPreferences _prefs;
  final String _userId;

  Future<void> markPerfect({required String poolId}) async {
    await DescribeItProgress.markPerfect(
      _prefs,
      userId: _userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}

final describeItPlayedProvider =
    StateNotifierProvider<DescribeItPlayedNotifier, Set<String>>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final userId = ref.watch(anonymousUserIdProvider);
  return DescribeItPlayedNotifier(
    prefs,
    userId,
    DescribeItProgress.playedPoolIds(prefs, userId: userId),
  );
});

class DescribeItPlayedNotifier extends StateNotifier<Set<String>> {
  DescribeItPlayedNotifier(this._prefs, this._userId, Set<String> initial)
      : super(initial);

  final SharedPreferences _prefs;
  final String _userId;

  Future<void> markPlayed({required String poolId}) async {
    await DescribeItProgress.markPlayed(
      _prefs,
      userId: _userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}
