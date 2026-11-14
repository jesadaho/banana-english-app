import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';

/// Local completion for Word Choice mini-games.
abstract final class WordChoiceProgress {
  static String _key(String userId, String poolId) =>
      'word_choice_completed_${userId}_$poolId';

  static String _perfectKey(String userId, String poolId) =>
      'word_choice_perfect_${userId}_$poolId';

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

final wordChoiceCompletedProvider =
    NotifierProvider<WordChoiceCompletedNotifier, Set<String>>(
  WordChoiceCompletedNotifier.new,
);

final wordChoicePerfectProvider =
    NotifierProvider<WordChoicePerfectNotifier, Set<String>>(
  WordChoicePerfectNotifier.new,
);

const _wordChoicePoolIds = [
  'word_choice_ee_about_me_describe',
  'word_choice_ee_around_town_compare',
  'word_choice_ee_stories_yesterday',
  'word_choice_ee_stories_first_time',
];

class WordChoiceCompletedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final completed = <String>{};
    for (final poolId in _wordChoicePoolIds) {
      if (WordChoiceProgress.isCompleted(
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
    await WordChoiceProgress.markCompleted(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}

class WordChoicePerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final perfect = <String>{};
    for (final poolId in _wordChoicePoolIds) {
      if (WordChoiceProgress.isPerfect(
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
    await WordChoiceProgress.markPerfect(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}
