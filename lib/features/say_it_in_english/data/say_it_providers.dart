import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../domain/entities/entities.dart';
import '../../../features/ui_v2/presentation/ui_v2_game_celebration.dart';
import '../domain/say_it_item.dart';
import '../domain/say_it_pools.dart';
import '../domain/say_it_topics.dart';
import 'say_it_repository.dart';

class ApiSayItRepository implements SayItRepository {
  ApiSayItRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<SayItTopic>> fetchTopics() async {
    final response = await _dio.get<Map<String, dynamic>>('/say-it/topics');
    final raw = response.data?['topics'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => SayItTopic.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<SayItItem>> fetchDeal(
    String topicId, {
    int count = SayItPools.dealCount,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/say-it/topics/$topicId/deal',
      queryParameters: {'count': count},
    );
    final raw = response.data?['phrases'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => SayItItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> startTopic(String topicId, {bool fromHub = false}) async {
    await _dio.post<void>(
      '/say-it/topics/$topicId/start',
      queryParameters: fromHub ? const {'from': 'hub'} : null,
    );
  }

  @override
  Future<MiniGameRewardResult?> completeTopic(
    String topicId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/say-it/topics/$topicId/complete',
      data: {
        if (correctCount != null) 'correctCount': correctCount,
        if (totalCount != null) 'totalCount': totalCount,
        if (hintsUsed != null) 'hintsUsed': hintsUsed,
      },
    );
    return miniGameRewardFromJson(response.data);
  }
}

class LocalSayItRepository implements SayItRepository {
  LocalSayItRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<List<SayItTopic>> fetchTopics() async => SayItTopics.all;

  @override
  Future<List<SayItItem>> fetchDeal(
    String topicId, {
    int count = SayItPools.dealCount,
  }) async {
    final pool = SayItPools.poolFor(topicId) ?? const [];
    if (pool.isEmpty) return const [];
    final items = List<SayItItem>.from(pool)..shuffle();
    final n = count.clamp(0, items.length);
    return items.take(n).toList(growable: false);
  }

  @override
  Future<void> startTopic(String topicId, {bool fromHub = false}) async {
    final topic = SayItTopics.byId(topicId);
    if (topic == null || topic.locked) {
      throw StateError('Topic locked or missing: $topicId');
    }
    final balance = _prefs.getInt(AppConstants.bananaBalanceKey) ??
        AppConstants.defaultBananaBalance;
    if (balance < SayItTopics.bananaCost) {
      throw StateError('Insufficient banana balance');
    }
    await spendBanana(_prefs, amount: SayItTopics.bananaCost);
  }

  @override
  Future<MiniGameRewardResult?> completeTopic(
    String topicId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  }) async {
    // Local mock: no-op (path progress still needs API in real runs).
    return null;
  }
}

/// API with local fallback when the backend is unavailable.
class SayItRepositoryWithFallback implements SayItRepository {
  SayItRepositoryWithFallback({
    required SayItRepository api,
    required SayItRepository local,
  })  : _api = api,
        _local = local;

  final SayItRepository _api;
  final SayItRepository _local;

  @override
  Future<List<SayItTopic>> fetchTopics() async {
    try {
      return await _api.fetchTopics();
    } catch (_) {
      return _local.fetchTopics();
    }
  }

  @override
  Future<List<SayItItem>> fetchDeal(
    String topicId, {
    int count = SayItPools.dealCount,
  }) async {
    try {
      return await _api.fetchDeal(topicId, count: count);
    } catch (_) {
      return _local.fetchDeal(topicId, count: count);
    }
  }

  @override
  Future<void> startTopic(String topicId, {bool fromHub = false}) async {
    await _api.startTopic(topicId, fromHub: fromHub);
  }

  @override
  Future<MiniGameRewardResult?> completeTopic(
    String topicId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  }) async {
    try {
      return await _api.completeTopic(
        topicId,
        correctCount: correctCount,
        totalCount: totalCount,
        hintsUsed: hintsUsed,
      );
    } catch (_) {
      return _local.completeTopic(
        topicId,
        correctCount: correctCount,
        totalCount: totalCount,
        hintsUsed: hintsUsed,
      );
    }
  }
}

final sayItRepositoryProvider = Provider<SayItRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final local = LocalSayItRepository(prefs);
  if (ref.watch(useMockProvider)) {
    return local;
  }
  return SayItRepositoryWithFallback(
    api: ApiSayItRepository(ref.watch(dioProvider)),
    local: local,
  );
});

final sayItTopicsProvider = FutureProvider<List<SayItTopic>>((ref) async {
  final repo = ref.watch(sayItRepositoryProvider);
  return repo.fetchTopics();
});
