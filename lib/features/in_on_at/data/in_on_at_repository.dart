import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../domain/in_on_at_content.dart';
import '../domain/in_on_at_item.dart';

abstract class InOnAtRepository {
  Future<List<InOnAtTopic>> fetchTopics();

  Future<List<InOnAtItem>> fetchDeal(
    String topicId, {
    int count = InOnAtContent.dealCount,
  });

  /// Spends bananas for one round. Throws on failure (e.g. 400 = not enough).
  Future<void> startTopic(String topicId);
}

class ApiInOnAtRepository implements InOnAtRepository {
  ApiInOnAtRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<InOnAtTopic>> fetchTopics() async {
    final response = await _dio.get<Map<String, dynamic>>('/in-on-at/topics');
    final raw = response.data?['topics'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => InOnAtTopic.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<InOnAtItem>> fetchDeal(
    String topicId, {
    int count = InOnAtContent.dealCount,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/in-on-at/topics/$topicId/deal',
      queryParameters: {'count': count},
    );
    final raw = response.data?['items'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => InOnAtItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> startTopic(String topicId) async {
    await _dio.post<void>('/in-on-at/topics/$topicId/start');
  }
}

class LocalInOnAtRepository implements InOnAtRepository {
  LocalInOnAtRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<List<InOnAtTopic>> fetchTopics() async => InOnAtContent.topics;

  @override
  Future<List<InOnAtItem>> fetchDeal(
    String topicId, {
    int count = InOnAtContent.dealCount,
  }) async =>
      InOnAtContent.deal(topicId, count: count);

  @override
  Future<void> startTopic(String topicId) async {
    final balance = _prefs.getInt(AppConstants.bananaBalanceKey) ??
        AppConstants.defaultBananaBalance;
    if (balance < InOnAtContent.bananaCost) {
      throw StateError('Insufficient banana balance');
    }
    await spendBanana(_prefs, amount: InOnAtContent.bananaCost);
  }
}

/// API first; topics and deals fall back to the bundled pool. Banana spend
/// never falls back (the server owns the balance).
class InOnAtRepositoryWithFallback implements InOnAtRepository {
  InOnAtRepositoryWithFallback({
    required InOnAtRepository api,
    required InOnAtRepository local,
  })  : _api = api,
        _local = local;

  final InOnAtRepository _api;
  final InOnAtRepository _local;

  @override
  Future<List<InOnAtTopic>> fetchTopics() async {
    try {
      final topics = await _api.fetchTopics();
      if (topics.isEmpty) return await _local.fetchTopics();
      return topics;
    } catch (_) {
      return _local.fetchTopics();
    }
  }

  @override
  Future<List<InOnAtItem>> fetchDeal(
    String topicId, {
    int count = InOnAtContent.dealCount,
  }) async {
    try {
      final items = await _api.fetchDeal(topicId, count: count);
      if (items.isEmpty) return await _local.fetchDeal(topicId, count: count);
      return items;
    } catch (_) {
      return _local.fetchDeal(topicId, count: count);
    }
  }

  @override
  Future<void> startTopic(String topicId) => _api.startTopic(topicId);
}

final inOnAtRepositoryProvider = Provider<InOnAtRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final local = LocalInOnAtRepository(prefs);
  if (ref.watch(useMockProvider)) return local;
  return InOnAtRepositoryWithFallback(
    api: ApiInOnAtRepository(ref.watch(dioProvider)),
    local: local,
  );
});

final inOnAtTopicsProvider = FutureProvider<List<InOnAtTopic>>((ref) {
  return ref.watch(inOnAtRepositoryProvider).fetchTopics();
});

/// Per-device progress: topics played, triangle intro seen, words discovered.
class InOnAtProgress {
  const InOnAtProgress({
    this.played = const {},
    this.introSeen = const {},
    this.discovered = const {},
  });

  final Set<String> played;
  final Set<String> introSeen;

  /// topicId → item ids answered correctly at least once.
  final Map<String, Set<String>> discovered;

  int discoveredCount(String topicId) => discovered[topicId]?.length ?? 0;

  bool isUnlocked(InOnAtTopic topic) =>
      topic.requires.every(played.contains);
}

class InOnAtProgressNotifier extends StateNotifier<InOnAtProgress> {
  InOnAtProgressNotifier(this._prefs) : super(const InOnAtProgress()) {
    state = InOnAtProgress(
      played: _readSet(_playedKey),
      introSeen: _readSet(_introKey),
      discovered: {
        for (final t in InOnAtContent.topics)
          t.id: _readSet('$_discoveredPrefix${t.id}'),
      },
    );
  }

  static const _playedKey = 'in_on_at_played_topics';
  static const _introKey = 'in_on_at_intro_seen_topics';
  static const _discoveredPrefix = 'in_on_at_discovered_';

  final SharedPreferences _prefs;

  Set<String> _readSet(String key) =>
      (_prefs.getStringList(key) ?? const <String>[]).toSet();

  Future<void> markIntroSeen(String topicId) async {
    if (state.introSeen.contains(topicId)) return;
    final next = {...state.introSeen, topicId};
    await _prefs.setStringList(_introKey, next.toList());
    state = InOnAtProgress(
      played: state.played,
      introSeen: next,
      discovered: state.discovered,
    );
  }

  /// Called when a round finishes. Returns how many words were new.
  Future<int> recordRound({
    required String topicId,
    required Iterable<InOnAtRoundResult> rounds,
  }) async {
    final played = {...state.played, topicId};
    final discovered = {
      for (final e in state.discovered.entries) e.key: {...e.value},
    };
    var added = 0;
    for (final r in rounds.where((r) => r.success)) {
      // Mix progress counts toward the item's own pool too.
      for (final key in {topicId, r.item.topic}) {
        final set = discovered.putIfAbsent(key, () => <String>{});
        if (set.add(r.item.id) && key == topicId) added++;
      }
    }
    await _prefs.setStringList(_playedKey, played.toList());
    for (final e in discovered.entries) {
      await _prefs.setStringList('$_discoveredPrefix${e.key}', e.value.toList());
    }
    state = InOnAtProgress(
      played: played,
      introSeen: state.introSeen,
      discovered: discovered,
    );
    return added;
  }
}

final inOnAtProgressProvider =
    StateNotifierProvider<InOnAtProgressNotifier, InOnAtProgress>((ref) {
  return InOnAtProgressNotifier(ref.watch(sharedPreferencesProvider));
});
