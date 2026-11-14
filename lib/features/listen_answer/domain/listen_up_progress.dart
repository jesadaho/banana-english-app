import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';

/// Local Perfect Stars for Listen Up packs on the learn path.
abstract final class ListenUpProgress {
  static String _perfectKey(String userId) => 'listen_up_perfect_$userId';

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
}

final listenUpPerfectProvider =
    NotifierProvider<ListenUpPerfectNotifier, Set<String>>(
  ListenUpPerfectNotifier.new,
);

class ListenUpPerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    return ListenUpProgress.perfectPoolIds(prefs, userId: userId);
  }

  Future<void> markPerfect({required String poolId}) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await ListenUpProgress.markPerfect(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = ListenUpProgress.perfectPoolIds(prefs, userId: userId);
  }
}
