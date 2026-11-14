import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../domain/explain_it_item.dart';
import '../domain/explain_it_leaderboard.dart';
import '../domain/explain_it_pools.dart';
import '../domain/explain_it_progress.dart';
import '../domain/explain_it_score.dart';
import '../domain/explain_it_topics.dart';
import 'explain_it_repository.dart';

class ApiExplainItRepository implements ExplainItRepository {
  ApiExplainItRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<ExplainItTopic>> fetchTopics() async {
    final response = await _dio.get<Map<String, dynamic>>('/explain-it/topics');
    final raw = response.data?['topics'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => ExplainItTopics.withLocalCatalogOverrides(
              ExplainItTopic.fromJson(e as Map<String, dynamic>),
            ))
        .toList(growable: false);
  }

  @override
  Future<List<ExplainItItem>> fetchDeal(
    String topicId, {
    int count = ExplainItPools.dealCount,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/explain-it/topics/$topicId/deal',
      queryParameters: {'count': count},
    );
    final raw = response.data?['items'] as List<dynamic>? ?? const [];
    return raw
        .map((e) => ExplainItItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> startTopic(String topicId) async {
    await _dio.post<void>('/explain-it/topics/$topicId/start');
  }

  @override
  Future<ExplainItScore> evaluate({
    required String transcript,
    required ExplainItItem item,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/mini-games/explain-it/evaluate',
      data: {
        'transcript': transcript,
        'targetEn': item.targetEn,
        'emoji': item.emoji,
        'exampleDescriptionEn': item.exampleDescriptionEn,
      },
    );
    return ExplainItScore.fromJson(response.data ?? const {});
  }

  @override
  Future<void> submitScore({
    required String topicId,
    required int score,
    String? avatarId,
    bool syncOnly = false,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      '/explain-it/topics/$topicId/score',
      data: {
        'score': score,
        if (avatarId != null && avatarId.isNotEmpty) 'avatarId': avatarId,
        if (syncOnly) 'syncOnly': true,
      },
    );
  }

  @override
  Future<ExplainItLeaderboard> fetchLeaderboard(String topicId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/explain-it/topics/$topicId/leaderboard',
    );
    return ExplainItLeaderboard.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }
}

class LocalExplainItRepository implements ExplainItRepository {
  LocalExplainItRepository(this._prefs, {this.source = 'local_stub'});

  final SharedPreferences _prefs;
  final String source;

  @override
  Future<List<ExplainItTopic>> fetchTopics() async => ExplainItTopics.all;

  @override
  Future<List<ExplainItItem>> fetchDeal(
    String topicId, {
    int count = ExplainItPools.dealCount,
  }) async {
    if (ExplainItTopics.isChallenge(topicId)) {
      return ExplainItPools.dealChallenge();
    }
    return ExplainItPools.deal(topicId, count: count);
  }

  @override
  Future<void> startTopic(String topicId) async {
    if (ExplainItTopics.isChallenge(topicId)) {
      final balance = _prefs.getInt(AppConstants.bananaBalanceKey) ??
          AppConstants.defaultBananaBalance;
      if (balance < ExplainItTopics.bananaCost) {
        throw StateError('Insufficient banana balance');
      }
      await spendBanana(_prefs, amount: ExplainItTopics.bananaCost);
      return;
    }

    final topic = ExplainItTopics.byId(topicId);
    if (topic == null || topic.locked) {
      throw StateError('Topic locked or missing: $topicId');
    }
    final balance = _prefs.getInt(AppConstants.bananaBalanceKey) ??
        AppConstants.defaultBananaBalance;
    if (balance < ExplainItTopics.bananaCost) {
      throw StateError('Insufficient banana balance');
    }
    await spendBanana(_prefs, amount: ExplainItTopics.bananaCost);
  }

  @override
  Future<ExplainItScore> evaluate({
    required String transcript,
    required ExplainItItem item,
  }) async {
    if (explainItSaidTargetWord(transcript, item.targetEn)) {
      return ExplainItScore.zero();
    }
    final words = transcript.toLowerCase().split(RegExp(r'\s+'));
    if (words.length < 4) {
      return ExplainItScore(
        clarity: 15,
        usefulClues: 8,
        communication: 14,
        total: 37,
        saidTargetWord: false,
        source: source,
        scoringDetail: 'Local stub: short answer (<4 words)',
      );
    }
    return ExplainItScore(
      clarity: 42,
      usefulClues: 22,
      communication: 18,
      total: 82,
      saidTargetWord: false,
      source: source,
      scoringDetail:
          'Local stub: NOT AI — fixed 82 when API unavailable (≥4 words)',
    );
  }

  @override
  Future<void> submitScore({
    required String topicId,
    required int score,
    String? avatarId,
    bool syncOnly = false,
  }) async {}

  @override
  Future<ExplainItLeaderboard> fetchLeaderboard(String topicId) async {
    return ExplainItLeaderboard(topicId: topicId, top: const []);
  }
}

class ExplainItRepositoryWithFallback implements ExplainItRepository {
  ExplainItRepositoryWithFallback({
    required ExplainItRepository api,
    required ExplainItRepository local,
  })  : _api = api,
        _local = local;

  final ExplainItRepository _api;
  final ExplainItRepository _local;

  @override
  Future<List<ExplainItTopic>> fetchTopics() async {
    try {
      return await _api.fetchTopics();
    } catch (_) {
      return _local.fetchTopics();
    }
  }

  @override
  Future<List<ExplainItItem>> fetchDeal(
    String topicId, {
    int count = ExplainItPools.dealCount,
  }) async {
    try {
      return await _api.fetchDeal(topicId, count: count);
    } catch (_) {
      return _local.fetchDeal(topicId, count: count);
    }
  }

  @override
  Future<void> startTopic(String topicId) async {
    await _api.startTopic(topicId);
  }

  @override
  Future<ExplainItScore> evaluate({
    required String transcript,
    required ExplainItItem item,
  }) async {
    if (explainItSaidTargetWord(transcript, item.targetEn)) {
      return ExplainItScore.zero();
    }
    try {
      return await _api.evaluate(transcript: transcript, item: item);
    } catch (error) {
      final stub = await _local.evaluate(transcript: transcript, item: item);
      final detail = error is DioException
          ? 'API ${error.response?.statusCode ?? error.type.name}: ${error.message}'
          : error.toString();
      return ExplainItScore(
        clarity: stub.clarity,
        usefulClues: stub.usefulClues,
        communication: stub.communication,
        total: stub.total,
        saidTargetWord: stub.saidTargetWord,
        source: 'local_fallback',
        scoringDetail: detail,
      );
    }
  }

  @override
  Future<void> submitScore({
    required String topicId,
    required int score,
    String? avatarId,
    bool syncOnly = false,
  }) async {
    await _api.submitScore(
      topicId: topicId,
      score: score,
      avatarId: avatarId,
      syncOnly: syncOnly,
    );
  }

  @override
  Future<ExplainItLeaderboard> fetchLeaderboard(String topicId) async {
    try {
      return await _api.fetchLeaderboard(topicId);
    } catch (_) {
      return _local.fetchLeaderboard(topicId);
    }
  }
}

final explainItRepositoryProvider = Provider<ExplainItRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final local = LocalExplainItRepository(prefs, source: 'mock');
  if (ref.watch(useMockProvider)) {
    return local;
  }
  return ExplainItRepositoryWithFallback(
    api: ApiExplainItRepository(ref.watch(dioProvider)),
    local: LocalExplainItRepository(prefs, source: 'local_stub'),
  );
});

final explainItTopicsProvider =
    FutureProvider<List<ExplainItTopic>>((ref) async {
  final repo = ref.watch(explainItRepositoryProvider);
  final topics = await repo.fetchTopics();
  final played = ref.watch(explainItPlayedProvider);
  return topics.map((topic) {
    final local = ExplainItTopics.withLocalCatalogOverrides(topic);
    final unlocked = local.unlocked || played.contains(local.id);
    return ExplainItTopic(
      id: local.id,
      titleEn: local.titleEn,
      titleTh: local.titleTh,
      subtitleEn: local.subtitleEn,
      subtitleTh: local.subtitleTh,
      emoji: local.emoji,
      accentColor: local.accentColor,
      estimatedMinutes: local.estimatedMinutes,
      poolSize: local.poolSize,
      locked: local.locked,
      isNew: local.isNew,
      tagEn: local.tagEn,
      tier: local.tier,
      unlocked: unlocked,
      bananaCost: unlocked ? 0 : ExplainItTopics.bananaCost,
    );
  }).toList(growable: false);
});
