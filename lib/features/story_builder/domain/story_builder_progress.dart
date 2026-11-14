import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';

abstract final class StoryBuilderProgress {
  static String _key(String userId, String poolId) =>
      'story_builder_completed_${userId}_$poolId';

  static String _perfectKey(String userId, String poolId) =>
      'story_builder_perfect_${userId}_$poolId';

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

final storyBuilderCompletedProvider =
    NotifierProvider<StoryBuilderCompletedNotifier, Set<String>>(
  StoryBuilderCompletedNotifier.new,
);

final storyBuilderPerfectProvider =
    NotifierProvider<StoryBuilderPerfectNotifier, Set<String>>(
  StoryBuilderPerfectNotifier.new,
);

const _storyBuilderPoolIds = [
  'story_builder_ee_stories_birthday',
  'story_builder_ee_stories_funny',
  'story_builder_ee_stories_favorite',
];

class StoryBuilderCompletedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final completed = <String>{};
    for (final poolId in _storyBuilderPoolIds) {
      if (StoryBuilderProgress.isCompleted(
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
    await StoryBuilderProgress.markCompleted(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}

class StoryBuilderPerfectNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final userId = ref.watch(anonymousUserIdProvider);
    final perfect = <String>{};
    for (final poolId in _storyBuilderPoolIds) {
      if (StoryBuilderProgress.isPerfect(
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
    await StoryBuilderProgress.markPerfect(
      prefs,
      userId: userId,
      poolId: poolId,
    );
    state = {...state, poolId};
  }
}
