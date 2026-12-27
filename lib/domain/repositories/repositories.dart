import '../../domain/entities/entities.dart';
import '../../features/bug_report/domain/bug_ticket.dart';
import '../../features/emoji_speak/domain/emoji_speak_pools.dart';
import '../../features/shop/domain/banana_shop_catalog.dart';

abstract class SimulationRepository {
  Future<List<SimulationConfig>> getSimulations();

  Future<SimulationConfig> getSimulation(String simulationId);

  /// Recent players for mission intro avatar stack (excludes current user).
  Future<LessonRecentLearners> getRecentLearners(String simulationId);
}

abstract class TopicRepository {
  Future<List<Topic>> getDailyTopics();
}

abstract class SessionRepository {
  Future<ConversationSession> startSession(
    String topicId, {
    int? durationMinutes,
    String? languageLevel,
  });

  Future<StartSimulationResult> startSimulation(
    String simulationId, {
    bool isDailyMission = false,
  });

  Future<StartTrainingResult> startTraining(
    String lessonId, {
    String? teachingLanguage,
    String? talkingTeacher,
  });

  /// [introduced]: the learner has met Teacher Bee; the level test starts
  /// with its first question.
  Future<StartInteractiveScenarioResult> startInteractiveScenario(
    String scenarioId, {
    String? entrySource,
    String? learnerName,
    bool introduced = false,
  });

  /// [markComplete]: learner chose "I already know this" on a lesson —
  /// the API records the lesson as finished even though it ended early.
  /// [finishEarly]: a level test left halfway — a first level from what was
  /// answered.
  Future<EndSessionResult> endSession(
    String sessionId, {
    Map<String, dynamic>? speakingMetrics,
    bool markComplete = false,
    bool finishEarly = false,
  });
}

abstract class ChatRepository {
  Future<ChatTurn> sendUserUtterance({
    required String sessionId,
    required String transcript,
    required bool thaiMixEnabled,
    int? remainingSeconds,
  });

  Future<TurnExchangeResponse> sendSimulationTurn({
    required String sessionId,
    required String userSpeechText,
    required int currentTurn,
    required bool thaiMixEnabled,
    required bool generateAudio,

    /// `tap` = lesson answer built from Tap Mode chips (graded exactly).
    String? inputMode,
  });

  Future<List<HintOption>> getHints({required String sessionId});

  Future<ChatTurn> getOpeningMessage({
    required String sessionId,
    required String topicId,
  });

  /// Onboarding name turn — regex + Gemini. Returns null when no name found.
  Future<String?> extractIntroUserName({
    required String sessionId,
    required String transcript,
  });
}

abstract class ReportRepository {
  Future<MissionResult> getMissionResult({required String sessionId});

  Future<IntroReport> getIntroReport({required String sessionId});
}

abstract class StreakRepository {
  Future<int> getStreak();
  Future<int> incrementStreak();
}

abstract class UserRepository {
  Future<UserProfile> syncProfile({
    String? displayName,
    String? timezone,
    String? fcmToken,
    String? platform,
    String? lessonTeachingLanguage,
    String? contentLocale,
    String? reminderSlot,
    String? placementEntryPathId,
    String? placementEntryNodeId,
  });

  Future<UserProfile> completeOnboarding({String? displayName});

  /// Credit 1 banana after a finished rewarded ad. Arm B, 2 per local day.
  Future<UserProfile> claimRewardedAd();

  Future<UserProfile> saveEnglishLevelSurvey(String level);

  Future<UserProfile> saveAcquisitionSourceSurvey(
    String source, {
    String? detail,
  });

  Future<UserProfile> saveAboutYouSurvey({
    required String gender,
    required String ageRange,
  });

  Future<UserProfile> refillBananasDebug();

  Future<DebugRefillBananasResult> refillBananasDebugByDisplayName(
    String displayName,
  );

  Future<UserProfile> resetStreakDebug();

  Future<UserProfile> resetProgressDebug();

  Future<UserProfile> resetDailySpeakDebug();

  Future<UserProfile> resetPlacementRetestDebug();

  /// +1 lifetime spoken count after a minigame utterance is transcribed.
  Future<void> recordSpokenTurn();

  Future<UserProfile> unlockAvatar(
    String avatarId, {
    int perfectMinigameStars = 0,
  });

  /// Spend gems on a Gem Shop sku (streak / app icon / avatar).
  Future<UserProfile> purchaseGemShopSku(String sku);

  /// Set the active home-screen app icon among unlocked icons.
  Future<UserProfile> setAppIcon(String iconId);

  /// Server-stored Perfect Star keys (`game:poolId`).
  Future<Set<String>> getPerfectStars();

  /// Stores [keys] (idempotent) and returns every stored key.
  Future<Set<String>> addPerfectStars(Iterable<String> keys);

  /// Share of Placement Test takers the learner beat (0–99), or null when
  /// they have no result or too few people have taken it.
  Future<int?> getPlacementBetterThanPercent();

  /// Persist currently selected avatar for social surfaces.
  Future<UserProfile> selectAvatar(String avatarId);

  Future<UserAuthStatus> getAuthStatus();

  Future<UserProfile> linkAuth();

  Future<UserProfile> linkProvider();

  /// Permanently delete this account on the server (not sign-out).
  Future<void> deleteAccount();

  /// In-app support ticket. [screenshotPath] is a Firebase Storage object path.
  Future<BugTicket> submitBugReport({
    required String message,
    String? screenshotPath,
    String? appVersion,
    String? buildNumber,
    String? platform,
    String? locale,
    String? route,
  });

  Future<List<BugTicketThread>> listMyBugTickets();

  Future<BugTicketThread> getBugTicket(String id);

  Future<BugTicketThread> replyBugTicket(String id, String body);
}

abstract class SeriesRepository {
  Future<List<Series>> getSeries();

  Future<Series> getSeriesById(String seriesId);
}

abstract class LessonRepository {
  Future<LessonProgress> getProgress();

  /// Live banana cost for starting this lesson (0 after it is already completed).
  Future<LessonQuote> getQuote(String lessonId);

  /// Recent learners for intro avatar stack (excludes current user).
  Future<LessonRecentLearners> getRecentLearners(String lessonId);

  /// Persist a post-activity star rating (1–5).
  Future<LessonRatingSubmitResult> submitRating({
    required String lessonId,
    required int stars,
    String? sessionId,
    String? feedback,
  });
}

abstract class AchievementRepository {
  Future<AchievementsSummary> getAchievements();
  Future<AchievementClaimResult> claimReward(String achievementId);

  /// Reports a Vocab Drill finished with zero mistakes (Perfect Drill).
  Future<AchievementsSummary> recordPerfectVocabDrill();
}

abstract class StatsRepository {
  Future<LearningStats> getLearningStats();
}

abstract class OutfitRepository {
  Future<OutfitCollection> getOutfits();
}

abstract class ActivityRepository {
  Future<ActivityListPage> getActivity({
    int limit = 20,
    String? cursor,
    String? date,
    String? simulationId,
  });

  Future<List<String>> getActivityDays({
    required int year,
    required int month,
  });
}

abstract class NotificationRepository {
  Future<NotificationListPage> getNotifications({
    int limit = 30,
    String? cursor,
  });

  Future<AppNotification> markRead(String notificationId);

  Future<int> markAllRead();
}

abstract class MiniGameRepository {
  /// Claim once-per-game XP/seed rewards after finishing a mini-game.
  Future<MiniGameRewardResult> complete(
    String gameId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  });

  /// Record streak for finishing a mini-game session (Say It, Explain It, etc.).
  /// Returns the streak after this session, or null if the API sent none.
  Future<StreakActivity?> recordStreakActivity();

  /// Spend bananas to start an Emoji Speak pack.
  Future<void> startEmojiSpeakPack(String poolId, {bool fromHub = false});

  /// Spend bananas to start a New Words pack.
  Future<void> startNewWordsPack(String poolId);

  /// Spend bananas to start a Listen Up pack. Replay is free after rewards.
  Future<void> startListenUpPack(String poolId);

  /// Ping session volume for any Emoji Speak pack open (no banana spend).
  Future<void> recordEmojiSpeakPlay(String poolId);

  /// Spend bananas to start a Word Cards pack (hub or path review).
  Future<void> startWordCardsPack(String poolId, {bool fromHub = false});

  /// Ping session volume for any Word Cards pack open (no banana spend).
  Future<void> recordWordCardsPlay(String poolId);

  /// Shuffled Emoji Speak deal from the backend catalog.
  Future<List<EmojiSpeakItem>> fetchEmojiSpeakDeal(String poolId);

  /// AI grading for See and Say when the local picture-fact match is uncertain.
  Future<String?> evaluateDescribeItUtterance({
    required String transcript,
    required String targetEn,
    String? promptTh,
    String? acceptedEn,
  });

  /// AI utterance grading for Speak Challenge (when local match is uncertain).
  Future<String?> evaluateSpeakChallengeUtterance({
    required String transcript,
    required String targetEn,
    String? promptTh,
    String? promptEn,
  });

  /// AI grading for Story Builder — emoji scene relevance.
  Future<String?> evaluateStoryBuilderUtterance({
    required String transcript,
    required String emojiSet,
    required String targetEn,
  });

  /// Upsert weekly personal best for Emoji Speak Endless.
  ///
  /// [syncOnly] re-seeds the classic board from a local high without counting
  /// toward an active event leaderboard.
  Future<void> submitEmojiSpeakEndlessScore({
    required int score,
    String? avatarId,
    bool syncOnly = false,
  });

  /// Top 5 + current user for this week's Endless board.
  Future<EmojiSpeakEndlessWeeklyLeaderboard>
      fetchEmojiSpeakEndlessWeeklyLeaderboard();

  /// Recent players for minigame intro avatar stack (excludes current user).
  Future<LessonRecentLearners> getRecentLearners(String gameId);
}

abstract class DailySpeakRepository {
  /// Today's sentence for this user (mapped from dailySpeakCount on BE).
  Future<DailySpeakToday> fetchToday();

  /// Claim once-per-local-day Daily Speak rewards (+ streak update).
  Future<DailySpeakRewardResult> complete();

  /// Teacher-B spoken line from a local structured diagnosis.
  Future<String> fetchFeedback({
    required Map<String, dynamic> diagnosis,
  });
}

abstract class PurchaseRepository {
  Future<List<BananaShopCatalogEntry>> fetchCatalog();

  Future<void> recordStorePaid({
    required String productId,
    required String storeTransactionId,
    String? platform,
  });

  Future<PurchaseClaimResult> claimPurchase({
    required String productId,
    required String storeTransactionId,
    String? platform,
  });

  /// Pull active store subscriptions from RevenueCat into the server plan.
  Future<SubscriptionStatus> syncSubscriptions();

  /// Idempotent Pro Max Early Bird reservation. [source] e.g. `offer_day_3`.
  Future<EarlyBirdReservation> reserveEarlyBird({required String source});
}
