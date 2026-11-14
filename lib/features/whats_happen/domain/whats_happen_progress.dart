import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';

abstract final class WhatsHappenProgress {
  static String _key(String userId, String poolId) =>
      'whats_happen_completed_${userId}_$poolId';

  static String _perfectKey(String userId, String poolId) =>
      'whats_happen_perfect_${userId}_$poolId';

  static bool isCompleted(
    SharedPreferences prefs, {
    required String userId,
    required String poolId,
  }) {
    return prefs.getBool(_key(userId, poolId)) ?? false;
  }

  static bool isPerfect(
    SharedPreferences prefs, {
    required String userId,
    required String poolId,
  }) {
    return prefs.getBool(_perfectKey(userId, poolId)) ?? false;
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
  }) {
    return prefs.setBool(_perfectKey(userId, poolId), true);
  }
}

final whatsHappenCompletedProvider =
    NotifierProvider<WhatsHappenCompletedNotifier, Set<String>>(
  WhatsHappenCompletedNotifier.new,
);

final whatsHappenPerfectProvider =
    NotifierProvider<WhatsHappenPerfectNotifier, Set<String>>(
  WhatsHappenPerfectNotifier.new,
);

const _whatsHappenPoolIds = [
  'whats_happen_ee_stories_bad_day',
];

class WhatsHappenCompletedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final completed = <String>{};
    for (final poolId in _whatsHappenPoolIds) {
      if (WhatsHappenProgress.isCompleted(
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
    await WhatsHappenProgress.markCompleted(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}

class WhatsHappenPerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final perfect = <String>{};
    for (final poolId in _whatsHappenPoolIds) {
      if (WhatsHappenProgress.isPerfect(
        prefs,
        userId: userId,
        poolId: poolId,
      )) {
        perfect.add(poolId);
      }
    }
    return perfect;
  }

  Future<void> markPerfect(String poolId) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final userId = ref.read(anonymousUserIdProvider);
    await WhatsHappenProgress.markPerfect(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}
