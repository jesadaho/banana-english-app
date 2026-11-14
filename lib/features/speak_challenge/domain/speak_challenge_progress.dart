import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';

/// Local completion for Speak Challenge mini-games.
abstract final class SpeakChallengeProgress {
  static String _key(String userId, String poolId) =>
      'speak_challenge_completed_${userId}_$poolId';

  static String _perfectKey(String userId, String poolId) =>
      'speak_challenge_perfect_${userId}_$poolId';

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

final speakChallengeCompletedProvider =
    NotifierProvider<SpeakChallengeCompletedNotifier, Set<String>>(
  SpeakChallengeCompletedNotifier.new,
);

final speakChallengePerfectProvider =
    NotifierProvider<SpeakChallengePerfectNotifier, Set<String>>(
  SpeakChallengePerfectNotifier.new,
);

const _speakChallengePoolIds = [
  'speak_challenge_ee_everyday_life_1',
  'speak_challenge_ee_about_me_social',
  'speak_challenge_ee_about_me_weather',
  'speak_challenge_ee_everyday_life_hotel',
  'speak_challenge_ee_everyday_life_pharmacy',
  'speak_challenge_ee_everyday_life_survival',
  'speak_challenge_ee_stories_last_weekend',
  'speak_challenge_ee_stories_vacation',
  'speak_challenge_ee_stories_school',
  'speak_challenge_ee_stories_birthday',
  'speak_challenge_ee_stories_last_night',
];

class SpeakChallengeCompletedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final completed = <String>{};
    for (final poolId in _speakChallengePoolIds) {
      if (SpeakChallengeProgress.isCompleted(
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
    await SpeakChallengeProgress.markCompleted(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}

class SpeakChallengePerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final perfect = <String>{};
    for (final poolId in _speakChallengePoolIds) {
      if (SpeakChallengeProgress.isPerfect(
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
    await SpeakChallengeProgress.markPerfect(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}
