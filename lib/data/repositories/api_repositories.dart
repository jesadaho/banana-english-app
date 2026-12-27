import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/config/api_config.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/repositories.dart';
import '../../features/emoji_speak/domain/emoji_speak_pools.dart';
import '../../features/home/domain/series_display.dart';
import '../../features/shop/domain/banana_shop_catalog.dart';
import '../../features/ui_v2/presentation/ui_v2_game_celebration.dart';
import '../cache/session_opening_cache.dart';
import '../models/models.dart';

class ApiSimulationRepository implements SimulationRepository {
  ApiSimulationRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<SimulationConfig>> getSimulations() async {
    final response = await _dio.get<List<dynamic>>('/simulations');
    return (response.data ?? [])
        .map((e) => SimulationConfigModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SimulationConfig> getSimulation(String simulationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/simulations/$simulationId',
    );
    return SimulationConfigModel.fromJson(response.data!);
  }

  @override
  Future<LessonRecentLearners> getRecentLearners(String simulationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/simulations/${Uri.encodeComponent(simulationId)}/recent-learners',
    );
    final data = response.data;
    if (data == null) {
      return const LessonRecentLearners(total: 0, avatarIds: []);
    }
    return LessonRecentLearners.fromJson(data);
  }
}

class ApiTopicRepository implements TopicRepository {
  ApiTopicRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Topic>> getDailyTopics() async {
    final response = await _dio.get<List<dynamic>>('/topics/daily');
    return (response.data ?? [])
        .map((e) => TopicModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class ApiSessionRepository implements SessionRepository {
  ApiSessionRepository(this._dio, this._openingCache);

  final Dio _dio;
  final SessionOpeningCache _openingCache;

  @override
  Future<ConversationSession> startSession(
    String topicId, {
    int? durationMinutes,
    String? languageLevel,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions',
      data: {
        'topicId': topicId,
        if (durationMinutes != null) 'durationMinutes': durationMinutes,
        if (languageLevel != null) 'languageLevel': languageLevel,
      },
    );
    final data = response.data!;
    final session = ConversationSessionModel.fromJson(
      data['session'] as Map<String, dynamic>,
    );
    final opening = ChatTurnModel.fromJson(
      data['opening'] as Map<String, dynamic>,
    );
    _openingCache.set(session.id, opening);
    return session;
  }

  @override
  Future<StartSimulationResult> startSimulation(
    String simulationId, {
    bool isDailyMission = false,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions',
      data: {
        'sessionType': 'simulation',
        'simulationId': simulationId,
        'isDailyMission': isDailyMission,
      },
    );
    final result = StartSimulationResultModel.fromJson(response.data!);
    _openingCache.setSimulationOpening(result.session.id, result.opening);
    return result;
  }

  @override
  Future<StartInteractiveScenarioResult> startInteractiveScenario(
    String scenarioId, {
    String? entrySource,
    String? learnerName,
    bool introduced = false,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions',
      data: {
        'sessionType': 'interactive_scenario',
        'scenarioId': scenarioId,
        if (entrySource != null) 'entrySource': entrySource,
        if (introduced) 'introduced': true,
        if (learnerName != null && learnerName.trim().isNotEmpty)
          'learnerName': learnerName.trim(),
      },
    );
    final result = StartInteractiveScenarioResultModel.fromJson(response.data!);
    _openingCache.setSimulationOpening(result.session.id, result.opening);
    return result;
  }

  @override
  Future<StartTrainingResult> startTraining(
    String lessonId, {
    String? teachingLanguage,
    String? talkingTeacher,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions',
      data: {
        'sessionType': 'training',
        'lessonId': lessonId,
        if (teachingLanguage != null) 'teachingLanguage': teachingLanguage,
        if (talkingTeacher != null) 'talkingTeacher': talkingTeacher,
      },
    );
    final result = StartTrainingResultModel.fromJson(response.data!);
    _openingCache.setSimulationOpening(result.session.id, result.opening);
    return result;
  }

  @override
  Future<EndSessionResult> endSession(
    String sessionId, {
    Map<String, dynamic>? speakingMetrics,
    bool markComplete = false,
    bool finishEarly = false,
  }) async {
    final body = <String, dynamic>{
      if (speakingMetrics != null) 'speakingMetrics': speakingMetrics,
      if (markComplete) 'markComplete': true,
      if (finishEarly) 'finishEarly': true,
    };
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions/$sessionId/end',
      data: body.isEmpty ? null : body,
    );
    _openingCache.remove(sessionId);

    final data = response.data ?? {};
    IntroReport? introReport;
    final rawIntro = data['introReport'];
    if (rawIntro is Map<String, dynamic>) {
      introReport = IntroReportModel.fromJson({
        ...rawIntro,
        'sessionId': sessionId,
      });
    }

    SessionRewardSummary? lessonRewards;
    final rawRewards = data['lessonRewards'];
    if (rawRewards is Map<String, dynamic>) {
      lessonRewards = SessionRewardSummaryModel.fromJson(rawRewards);
    }

    SessionRewardSummary? scenarioRewards;
    final rawScenarioRewards = data['scenarioRewards'];
    if (rawScenarioRewards is Map<String, dynamic>) {
      scenarioRewards = SessionRewardSummaryModel.fromJson(rawScenarioRewards);
    }

    final rawBadges = data['newAchievements'];
    return EndSessionResult(
      introReport: introReport,
      lessonRewards: lessonRewards,
      scenarioRewards: scenarioRewards,
      placementResult: switch (data['scenarioAnalytics']) {
        {'placementResult': final Map<String, dynamic> result} => result,
        _ => null,
      },
      newAchievements:
          newAchievementsFromJson(rawBadges is List ? rawBadges : null),
    );
  }
}

class ApiChatRepository implements ChatRepository {
  ApiChatRepository(this._dio, this._openingCache);

  final Dio _dio;
  final SessionOpeningCache _openingCache;

  @override
  Future<ChatTurn> getOpeningMessage({
    required String sessionId,
    required String topicId,
  }) async {
    final cached = _openingCache.get(sessionId);
    if (cached != null) return cached;
    throw StateError('Opening message not found for session $sessionId');
  }

  @override
  Future<ChatTurn> sendUserUtterance({
    required String sessionId,
    required String transcript,
    required bool thaiMixEnabled,
    int? remainingSeconds,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions/$sessionId/turn',
      data: {
        'transcript': transcript,
        'thaiMixEnabled': thaiMixEnabled,
        if (remainingSeconds != null) 'remainingSeconds': remainingSeconds,
      },
    );
    return ChatTurnModel.fromJson(response.data!);
  }

  @override
  Future<TurnExchangeResponse> sendSimulationTurn({
    required String sessionId,
    required String userSpeechText,
    required int currentTurn,
    required bool thaiMixEnabled,
    required bool generateAudio,
    String? inputMode,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions/$sessionId/turn',
      data: {
        'userSpeechText': userSpeechText,
        'currentTurn': currentTurn,
        'thaiMixEnabled': thaiMixEnabled,
        'generateAudio': generateAudio,
        if (inputMode != null) 'inputMode': inputMode,
      },
    ).timeout(
      const Duration(milliseconds: ApiConfig.turnExchangeTimeoutMs),
      onTimeout: () => throw TimeoutException(
        'turn exchange',
        const Duration(milliseconds: ApiConfig.turnExchangeTimeoutMs),
      ),
    );
    return TurnExchangeResponseModel.fromJson(response.data!);
  }

  @override
  Future<List<HintOption>> getHints({required String sessionId}) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions/$sessionId/hints',
    );
    final hints = response.data!['hints'] as List<dynamic>;
    return hints
        .map((e) => HintOptionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<String?> extractIntroUserName({
    required String sessionId,
    required String transcript,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/sessions/$sessionId/intro/extract-name',
      data: {'transcript': transcript},
    ).timeout(const Duration(seconds: 5));
    final name = response.data?['userName'];
    if (name is! String) return null;
    final trimmed = name.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

class ApiReportRepository implements ReportRepository {
  ApiReportRepository(this._dio);

  final Dio _dio;

  @override
  Future<MissionResult> getMissionResult({required String sessionId}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/sessions/$sessionId/report',
    );
    return MissionResultModel.fromJson(response.data!);
  }

  @override
  Future<IntroReport> getIntroReport({required String sessionId}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/sessions/$sessionId/intro-report',
    );
    return IntroReportModel.fromJson(response.data!);
  }
}

class ApiSeriesRepository implements SeriesRepository {
  ApiSeriesRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Series>> getSeries() async {
    final response = await _dio.get<List<dynamic>>('/series');
    final list = (response.data ?? [])
        .map((e) => SeriesModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return SeriesDisplay.normalizeCatalogOrder(list);
  }

  @override
  Future<Series> getSeriesById(String seriesId) async {
    final response = await _dio.get<Map<String, dynamic>>('/series/$seriesId');
    return SeriesModel.fromJson(response.data!);
  }
}

class ApiActivityRepository implements ActivityRepository {
  ApiActivityRepository(this._dio);

  final Dio _dio;

  @override
  Future<ActivityListPage> getActivity({
    int limit = 20,
    String? cursor,
    String? date,
    String? simulationId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/users/me/activity',
      queryParameters: {
        'limit': limit,
        if (cursor != null) 'cursor': cursor,
        if (date != null) 'date': date,
        if (simulationId != null) 'simulationId': simulationId,
      },
    );
    return ActivityListPageModel.fromJson(response.data!);
  }

  @override
  Future<List<String>> getActivityDays({
    required int year,
    required int month,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/users/me/activity/days',
      queryParameters: {'year': year, 'month': month},
    );
    final dates = response.data?['dates'] as List<dynamic>? ?? [];
    return dates.map((e) => e as String).toList();
  }
}

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._dio);

  final Dio _dio;

  @override
  Future<NotificationListPage> getNotifications({
    int limit = 30,
    String? cursor,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/users/me/notifications',
      queryParameters: {
        'limit': limit,
        if (cursor != null) 'cursor': cursor,
      },
    );
    return NotificationListPageModel.fromJson(response.data!);
  }

  @override
  Future<AppNotification> markRead(String notificationId) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/users/me/notifications/$notificationId/read',
    );
    return AppNotificationModel.fromJson(response.data!);
  }

  @override
  Future<int> markAllRead() async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/users/me/notifications/read-all',
    );
    return response.data?['updatedCount'] as int? ?? 0;
  }
}

class ApiLessonRepository implements LessonRepository {
  ApiLessonRepository(this._dio);

  final Dio _dio;

  @override
  Future<LessonProgress> getProgress() async {
    final response = await _dio.get<Map<String, dynamic>>('/lessons/progress');
    return LessonProgressModel.fromJson(response.data!);
  }

  @override
  Future<LessonQuote> getQuote(String lessonId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/lessons/${Uri.encodeComponent(lessonId)}',
    );
    return LessonQuote.fromJson(response.data ?? const <String, dynamic>{});
  }

  @override
  Future<LessonRecentLearners> getRecentLearners(String lessonId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/lessons/${Uri.encodeComponent(lessonId)}/recent-learners',
    );
    final data = response.data;
    if (data == null) {
      return const LessonRecentLearners(total: 0, avatarIds: []);
    }
    return LessonRecentLearners.fromJson(data);
  }

  @override
  Future<LessonRatingSubmitResult> submitRating({
    required String lessonId,
    required int stars,
    String? sessionId,
    String? feedback,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/lessons/ratings',
      data: <String, dynamic>{
        'lessonId': lessonId,
        'stars': stars,
        if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
        if (feedback != null && feedback.trim().isNotEmpty)
          'feedback': feedback.trim(),
      },
    );
    return LessonRatingSubmitResult.fromJson(response.data);
  }
}

class ApiAchievementRepository implements AchievementRepository {
  ApiAchievementRepository(this._dio);

  final Dio _dio;

  @override
  Future<AchievementsSummary> getAchievements() async {
    final response = await _dio.get<Map<String, dynamic>>('/achievements');
    return AchievementsSummaryModel.fromJson(response.data!);
  }

  @override
  Future<AchievementClaimResult> claimReward(String achievementId) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/achievements/$achievementId/claim',
    );
    return AchievementClaimResultModel.fromJson(response.data!);
  }

  @override
  Future<AchievementsSummary> recordPerfectVocabDrill() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/achievements/perfect-vocab-drill',
    );
    return AchievementsSummaryModel.fromJson(response.data!);
  }
}

class ApiOutfitRepository implements OutfitRepository {
  ApiOutfitRepository(this._dio);

  final Dio _dio;

  @override
  Future<OutfitCollection> getOutfits() async {
    final response = await _dio.get<Map<String, dynamic>>('/outfits');
    return OutfitCollectionModel.fromJson(response.data!);
  }
}

class ApiStatsRepository implements StatsRepository {
  ApiStatsRepository(this._dio);

  final Dio _dio;

  @override
  Future<LearningStats> getLearningStats() async {
    final response = await _dio.get<Map<String, dynamic>>('/stats/learning');
    return LearningStatsModel.fromJson(response.data!);
  }
}

class ApiMiniGameRepository implements MiniGameRepository {
  ApiMiniGameRepository(this._dio);

  final Dio _dio;

  @override
  Future<MiniGameRewardResult> complete(
    String gameId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/mini-games/$gameId/complete',
      data: {
        if (correctCount != null) 'correctCount': correctCount,
        if (totalCount != null) 'totalCount': totalCount,
        if (hintsUsed != null) 'hintsUsed': hintsUsed,
      },
    );
    return miniGameRewardFromJson(response.data);
  }

  @override
  Future<StreakActivity?> recordStreakActivity() async {
    final response =
        await _dio.post<Map<String, dynamic>>('/mini-games/record-streak');
    return StreakActivity.fromJson(response.data);
  }

  @override
  Future<void> startEmojiSpeakPack(String poolId, {bool fromHub = false}) async {
    await _dio.post<void>(
      '/mini-games/emoji-speak/$poolId/start',
      queryParameters: fromHub ? const {'from': 'hub'} : null,
    );
  }

  @override
  Future<void> startNewWordsPack(String poolId) async {
    await _dio.post<void>('/mini-games/new-words/$poolId/start');
  }

  @override
  Future<void> startListenUpPack(String poolId) async {
    await _dio.post<void>('/mini-games/listen-up/$poolId/start');
  }

  @override
  Future<void> recordEmojiSpeakPlay(String poolId) async {
    await _dio.post<void>('/mini-games/emoji-speak/$poolId/play');
  }

  @override
  Future<void> startWordCardsPack(String poolId, {bool fromHub = false}) async {
    await _dio.post<void>(
      '/mini-games/word-cards/$poolId/start',
      queryParameters: fromHub ? const {'from': 'hub'} : null,
    );
  }

  @override
  Future<void> recordWordCardsPlay(String poolId) async {
    await _dio.post<void>('/mini-games/word-cards/$poolId/play');
  }

  @override
  Future<List<EmojiSpeakItem>> fetchEmojiSpeakDeal(String poolId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/mini-games/emoji-speak/$poolId/deal',
    );
    final raw = response.data?['items'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(EmojiSpeakItem.fromJson)
        .where((item) => item.emoji.isNotEmpty && item.answer.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Future<String?> evaluateDescribeItUtterance({
    required String transcript,
    required String targetEn,
    String? promptTh,
    String? acceptedEn,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/mini-games/describe-it/evaluate',
      data: {
        'transcript': transcript,
        'targetEn': targetEn,
        if (promptTh != null && promptTh.isNotEmpty) 'promptTh': promptTh,
        if (acceptedEn != null && acceptedEn.isNotEmpty) 'acceptedEn': acceptedEn,
      },
    );
    final tier = response.data?['tier'] as String?;
    return tier?.trim().isNotEmpty == true ? tier!.trim() : null;
  }

  @override
  Future<String?> evaluateSpeakChallengeUtterance({
    required String transcript,
    required String targetEn,
    String? promptTh,
    String? promptEn,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/mini-games/speak-challenge/evaluate',
      data: {
        'transcript': transcript,
        'targetEn': targetEn,
        if (promptTh != null) 'promptTh': promptTh,
        if (promptEn != null) 'promptEn': promptEn,
      },
    );
    final tier = response.data?['tier'] as String?;
    return tier?.trim().isNotEmpty == true ? tier!.trim() : null;
  }

  @override
  Future<String?> evaluateStoryBuilderUtterance({
    required String transcript,
    required String emojiSet,
    required String targetEn,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/mini-games/story-builder/evaluate',
      data: {
        'transcript': transcript,
        'emojiSet': emojiSet,
        'targetEn': targetEn,
      },
    );
    final tier = response.data?['tier'] as String?;
    return tier?.trim().isNotEmpty == true ? tier!.trim() : null;
  }

  @override
  Future<void> submitEmojiSpeakEndlessScore({
    required int score,
    String? avatarId,
    bool syncOnly = false,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      '/mini-games/emoji-speak-endless/score',
      data: {
        'score': score,
        if (avatarId != null && avatarId.isNotEmpty) 'avatarId': avatarId,
        if (syncOnly) 'syncOnly': true,
      },
    );
  }

  @override
  Future<EmojiSpeakEndlessWeeklyLeaderboard>
      fetchEmojiSpeakEndlessWeeklyLeaderboard() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/mini-games/emoji-speak-endless/weekly-leaderboard',
    );
    return EmojiSpeakEndlessWeeklyLeaderboard.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  @override
  Future<LessonRecentLearners> getRecentLearners(String gameId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/mini-games/${Uri.encodeComponent(gameId)}/recent-learners',
    );
    final data = response.data;
    if (data == null) {
      return const LessonRecentLearners(total: 0, avatarIds: []);
    }
    return LessonRecentLearners.fromJson(data);
  }
}

class ApiDailySpeakRepository implements DailySpeakRepository {
  ApiDailySpeakRepository(this._dio);

  final Dio _dio;

  @override
  Future<DailySpeakToday> fetchToday() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/daily-speak/today',
    );
    return DailySpeakToday.fromJson(response.data ?? const <String, dynamic>{});
  }

  @override
  Future<DailySpeakRewardResult> complete() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/daily-speak/complete',
    );
    final data = response.data ?? const <String, dynamic>{};
    return DailySpeakRewardResult(
      rewards: SessionRewardSummaryModel.fromJson(data),
      alreadyClaimed: data['alreadyClaimed'] as bool? ?? false,
    );
  }

  @override
  Future<String> fetchFeedback({
    required Map<String, dynamic> diagnosis,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/daily-speak/feedback',
        data: {'diagnosis': diagnosis},
      );
      final text = (response.data?['feedbackTh'] as String?)?.trim() ?? '';
      if (text.isNotEmpty) return text;
    } catch (_) {
      // Caller uses localCoachCopy fallback.
    }
    return '';
  }
}

class ApiPurchaseRepository implements PurchaseRepository {
  ApiPurchaseRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<BananaShopCatalogEntry>> fetchCatalog() async {
    final response = await _dio.get<Map<String, dynamic>>('/purchases/catalog');
    final raw = response.data?['packs'];
    if (raw is! List) return BananaShopCatalog.fallback;
    final packs = raw
        .whereType<Map>()
        .map((item) => BananaShopCatalogEntry.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .where((pack) => pack.productId.isNotEmpty && pack.bananas > 0)
        .toList(growable: false);
    return packs.isEmpty ? BananaShopCatalog.fallback : packs;
  }

  @override
  Future<void> recordStorePaid({
    required String productId,
    required String storeTransactionId,
    String? platform,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      '/purchases/attempts',
      data: <String, dynamic>{
        'productId': productId,
        'storeTransactionId': storeTransactionId,
        if (platform != null && platform.isNotEmpty) 'platform': platform,
      },
    );
  }

  @override
  Future<PurchaseClaimResult> claimPurchase({
    required String productId,
    required String storeTransactionId,
    String? platform,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/purchases/claim',
      data: <String, dynamic>{
        'productId': productId,
        'storeTransactionId': storeTransactionId,
        if (platform != null && platform.isNotEmpty) 'platform': platform,
      },
    );
    return PurchaseClaimResult.fromJson(response.data!);
  }

  @override
  Future<SubscriptionStatus> syncSubscriptions() async {
    final response =
        await _dio.post<Map<String, dynamic>>('/subscriptions/sync');
    return SubscriptionStatus.fromJson(response.data?['subscription']);
  }

  @override
  Future<EarlyBirdReservation> reserveEarlyBird({
    required String source,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/early-bird/reservation',
      data: <String, dynamic>{'source': source},
    );
    return EarlyBirdReservation.fromJson(response.data?['earlyBird']);
  }
}
