import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/simulation_display.dart';
import '../../features/bug_report/domain/bug_ticket.dart';
import '../../features/chat_room/domain/intro_script.dart';
import '../../features/emoji_speak/domain/emoji_speak_pools.dart';
import '../../features/home/domain/series_display.dart';
import '../../features/learn/domain/lesson_teaching_language.dart';
import '../../features/settings/domain/default_avatars.dart';
import '../../features/speak_challenge/domain/speak_challenge_match.dart';
import '../../features/story_builder/domain/story_builder_match.dart';
import '../../features/shop/domain/banana_shop_catalog.dart';
import '../models/models.dart';
import 'mock_simulation_flows.dart';

class MockTopicRepository implements TopicRepository {
  static const _topics = [
    TopicModel(
      id: 'intro',
      titleTh: 'แนะนำตัวฉบับง่าย',
      titleEn: 'Simple Self Introduction',
      icon: '👋',
    ),
    TopicModel(
      id: 'coffee',
      titleTh: 'สั่งกาแฟที่คาเฟ่',
      titleEn: 'Ordering Coffee at a Cafe',
      icon: '☕',
    ),
    TopicModel(
      id: 'pets',
      titleTh: 'คุยเรื่องสัตว์เลี้ยง / เลี้ยงแมว',
      titleEn: 'Talking About Pets',
      icon: '🐱',
    ),
  ];

  @override
  Future<List<Topic>> getDailyTopics() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _topics;
  }
}

SimulationConfigModel _simulationModel(SimulationConfig config) {
  final enriched = config.withBriefing;
  return SimulationConfigModel(
    simulationId: enriched.simulationId,
    title: enriched.title,
    missionNumber: enriched.missionNumber,
    missionTitleTh: enriched.missionTitleTh,
    scenarioTh: enriched.scenarioTh,
    goalsTh: enriched.goalsTh,
    goalsEn: enriched.goalsEn,
    goalHints: enriched.goalHints,
    difficulty: enriched.difficulty,
    estimatedMinutes: enriched.estimatedMinutes,
    bananaCost: enriched.bananaCost,
    systemInstruction: enriched.systemInstruction.isNotEmpty
        ? enriched.systemInstruction
        : _systemInstructions[enriched.simulationId] ?? '',
    successCriteria: enriched.successCriteria,
    maxTurns: enriched.maxTurns,
    vocabDrill: enriched.vocabDrill,
  );
}

const _systemInstructions = <String, String>{
  'coffee_order_easy':
      'You are Sam, a friendly barista at a busy NYC coffee shop.',
  'business_meeting_easy':
      'You are Alex, a busy international business partner on a phone call.',
  'hotel_checkin_easy':
      'You are Jamie, a friendly receptionist at the Grand London Hotel.',
  'movie_tickets_easy':
      'You are Riley, a cheerful cinema ticket clerk on a Saturday evening.',
  'pharmacy_easy':
      'You are Dr. Kim, a caring pharmacist at a clean neighborhood pharmacy.',
};

class MockSimulationRepository implements SimulationRepository {
  static final List<SimulationConfigModel> _simulations = [
    for (final config in SimulationBriefings.allSimulations)
      _simulationModel(config),
  ];

  @override
  Future<List<SimulationConfig>> getSimulations() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _simulations;
  }

  @override
  Future<SimulationConfig> getSimulation(String simulationId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    for (final simulation in _simulations) {
      if (simulation.simulationId == simulationId) return simulation;
    }
    throw StateError('Simulation not found: $simulationId');
  }

  @override
  Future<LessonRecentLearners> getRecentLearners(String simulationId) async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
    return const LessonRecentLearners(
      total: 9,
      avatarIds: ['bogy', 'nana', 'kenji', 'sky', 'ray'],
    );
  }
}

class MockSessionRepository implements SessionRepository {
  @override
  Future<ConversationSession> startSession(
    String topicId, {
    int? durationMinutes,
    String? languageLevel,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final minutes = durationMinutes ?? AppConstants.sessionDurationMinutes;
    return ConversationSessionModel(
      id: 'session_${DateTime.now().millisecondsSinceEpoch}',
      sessionType: topicId == 'intro' ? SessionType.intro : SessionType.legacy,
      topicId: topicId,
      startedAt: DateTime.now(),
      durationLimit: Duration(minutes: minutes),
    );
  }

  @override
  Future<StartSimulationResult> startSimulation(
    String simulationId, {
    bool isDailyMission = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final simulation =
        await MockSimulationRepository().getSimulation(simulationId);
    final sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';
    final checkpoints = {
      for (final key in simulation.successCriteria) key: false,
    };

    MockSimulationFlows.registerSession(
      sessionId: sessionId,
      simulationId: simulationId,
      checkpoints: checkpoints,
    );

    return StartSimulationResultModel(
      session: ConversationSessionModel(
        id: sessionId,
        sessionType: SessionType.simulation,
        simulationId: simulationId,
        startedAt: DateTime.now(),
        currentTurn: 0,
        maxTurns: simulation.maxTurns,
        checkpointStates: checkpoints,
      ),
      simulation: simulation as SimulationConfigModel,
      opening: MockSimulationFlows.openingFor(
        simulationId: simulationId,
        checkpoints: checkpoints,
      ),
    );
  }

  @override
  Future<StartTrainingResult> startTraining(
    String lessonId, {
    String? teachingLanguage,
    String? talkingTeacher,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';
    final englishTutor = teachingLanguage == 'english';
    return StartTrainingResultModel(
      session: ConversationSessionModel(
        id: sessionId,
        sessionType: SessionType.training,
        startedAt: DateTime.now(),
        currentTurn: 0,
        maxTurns: 18,
      ),
      opening: TurnExchangeResponseModel(
        aiResponse: englishTutor
            ? 'Hi! Today we will practice greetings. Repeat after me: Hello!'
            : 'สวัสดีครับ! วันนี้เราจะเรียนการทักทายด้วยกันนะครับ ลองพูดตามผมว่า Hello!',
        textTh: englishTutor
            ? 'สวัสดีครับ! วันนี้เราจะฝึกทักทายกัน'
            : 'สวัสดีครับ! วันนี้เราจะเรียนการทักทายด้วยกันนะครับ',
        isTaskComplete: false,
        updatedCheckpoints: {},
        feedbackHints: const FeedbackHints(),
        currentTurn: 0,
      ),
    );
  }

  @override
  Future<StartInteractiveScenarioResult> startInteractiveScenario(
    String scenarioId, {
    String? entrySource,
    String? learnerName,
    bool introduced = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';
    const checkpoints = {'greet': false, 'name': false};
    return StartInteractiveScenarioResultModel(
      session: ConversationSessionModel(
        id: sessionId,
        sessionType: SessionType.interactiveScenario,
        startedAt: DateTime.now(),
        currentTurn: 0,
        checkpointStates: checkpoints,
      ),
      scenario: InteractiveScenarioConfigModel(
        id: scenarioId,
        mode: 'review',
        teacher: 'john',
        titleEn: 'Final Interview',
        titleTh: 'สัมภาษณ์จบเส้นทาง',
        goalsTh: const ['ทักทาย', 'บอกชื่อ'],
        goalsEn: const ['Say hello', 'Say your name'],
        goalHints: const [
          SimulationGoalHint(
            intentTh: 'ทักทาย',
            starterEn: 'Hello',
            modelEn: 'Hello, nice to meet you.',
          ),
          SimulationGoalHint(
            intentTh: 'บอกชื่อ',
            starterEn: 'My name is',
            modelEn: 'My name is May.',
          ),
        ],
        successCriteria: checkpoints.keys.toList(growable: false),
      ),
      opening: TurnExchangeResponseModel(
        aiResponse: 'Hello! Let\'s practice together.',
        textTh: 'สวัสดีครับ! มาฝึกพูดด้วยกันนะครับ',
        isTaskComplete: false,
        updatedCheckpoints: checkpoints,
        feedbackHints: const FeedbackHints(),
        currentTurn: 0,
      ),
    );
  }

  @override
  Future<EndSessionResult> endSession(
    String sessionId, {
    Map<String, dynamic>? speakingMetrics,
    bool markComplete = false,
    bool finishEarly = false,
  }) async {
    return EndSessionResult(
      introReport: IntroReportModel(
        sessionId: sessionId,
        userName: 'เจ',
        levelTitle: 'Ready to Fly',
        levelEmoji: '✈️',
        summaryTh:
            'คุณมีความกล้าสื่อสารและสำเนียงฟังง่ายมาก มาอัปสกิลต่อกันเถอะ!',
        pronunciationScore: 65,
        confidenceScore: 100,
        listeningScore: 75,
      ),
      lessonRewards: const SessionRewardSummary(
        xpEarned: 5,
        seedsEarned: 2,
        ratingLabel: 'Lesson Complete',
        streakDays: 2,
        previousStreakDays: 1,
        streakIncreased: true,
        balances: RewardBalances(bananas: 2, xp: 105, seeds: 52),
        isDailyMission: false,
      ),
    );
  }
}

class MockChatRepository implements ChatRepository {
  int _turnIndex = 0;
  final Map<String, String> _sessionTopics = {};
  final Map<String, int> _userTurnCounts = {};
  final Map<String, int> _simulationTurnCounts = {};

  static final _openings = <String, ChatTurnModel>{
    'intro': ChatTurnModel(
      speaker: IntroScript.turn1Opening.speaker,
      textEn: IntroScript.turn1Opening.textEn,
      textTh: IntroScript.turn1Opening.textTh,
    ),
    'coffee': ChatTurnModel(
      speaker: ChatSpeaker.ai,
      textEn: "Welcome to our cafe chat! What would you like to order today?",
      textTh: 'ยินดีต้อนรับสู่บทสนทนาคาเฟ่! วันนี้อยากสั่งอะไรดีครับ?',
    ),
    'pets': ChatTurnModel(
      speaker: ChatSpeaker.ai,
      textEn: "I love pets! Do you have any pets at home?",
      textTh: 'ผมชอบสัตว์เลี้ยงมาก! ที่บ้านเลี้ยงอะไรบ้างครับ?',
    ),
    'free_talk': ChatTurnModel(
      speaker: ChatSpeaker.ai,
      textEn:
          "Hi! I'm Teacher B. We can talk about anything you like for a few minutes. How is your day going?",
      textTh:
          'สวัสดีครับ! ผมครูพี่บี คุยเรื่องอะไรก็ได้สักไม่กี่นาที วันนีเป็นยังไงบ้างครับ?',
    ),
  };

  static const _aiReplies = [
    ChatTurnModel(
      speaker: ChatSpeaker.ai,
      textEn:
          "Great job! Your pronunciation is getting better. Can you tell me more?",
      textTh: 'เก่งมาก! การออกเสียงดีขึ้นเรื่อยๆ เล่าเพิ่มได้ไหมครับ?',
    ),
    ChatTurnModel(
      speaker: ChatSpeaker.ai,
      textEn: "That's interesting! I understand what you mean. Keep going!",
      textTh: 'น่าสนใจมาก! เข้าใจแล้วครับ ลองพูดต่อได้เลย!',
    ),
    ChatTurnModel(
      speaker: ChatSpeaker.ai,
      textEn:
          "Nice try! Remember to use the past tense when talking about yesterday.",
      textTh: 'ลองได้ดีมาก! อย่าลืมใช้ past tense เวลาพูดถึงเมื่อวานนะครับ',
    ),
  ];

  static const _hints = [
    HintOptionModel(
      id: 'hint_agree',
      label: 'เห็นด้วย',
      sentenceEn: "Yes, I agree with that.",
      pronunciation: 'เย็ส, ไอ อะกรี วิธ แดท',
    ),
    HintOptionModel(
      id: 'hint_disagree',
      label: 'ไม่เห็นด้วย',
      sentenceEn: "I'm not sure I agree with that.",
      pronunciation: 'ไอม์ นอท ชัวร์ ไอ อะกรี วิธ แดท',
    ),
    HintOptionModel(
      id: 'hint_question',
      label: 'ถามกลับ',
      sentenceEn: 'Could you tell me more about that?',
      pronunciation: 'คูด ยู เทล มี มอร์ อะเบาท์ แดท?',
    ),
  ];

  @override
  Future<ChatTurn> getOpeningMessage({
    required String sessionId,
    required String topicId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _sessionTopics[sessionId] = topicId;
    return _openings[topicId] ?? _openings['intro']!;
  }

  @override
  Future<ChatTurn> sendUserUtterance({
    required String sessionId,
    required String transcript,
    required bool thaiMixEnabled,
    int? remainingSeconds,
  }) async {
    await Future<void>.delayed(
      const Duration(milliseconds: AppConstants.mockAiThinkingDelayMs),
    );

    final userText =
        thaiMixEnabled ? _correctThaiMix(transcript) : transcript.trim();
    final userTurnCount = (_userTurnCounts[sessionId] ?? 0) + 1;
    _userTurnCounts[sessionId] = userTurnCount;

    if (_sessionTopics[sessionId] == IntroScript.topicId &&
        userTurnCount == 1) {
      final reply = IntroScript.getTurn2Script(userText);
      return ChatTurnModel(
        speaker: reply.speaker,
        textEn: reply.textEn,
        textTh: reply.textTh,
      );
    }

    if (_sessionTopics[sessionId] == IntroScript.topicId &&
        userTurnCount == 2) {
      final reply = IntroScript.getTurn3Script(userText);
      return ChatTurnModel(
        speaker: reply.speaker,
        textEn: reply.textEn,
        textTh: reply.textTh,
      );
    }

    _turnIndex = (_turnIndex + 1) % _aiReplies.length;
    final reply = _aiReplies[_turnIndex];

    return ChatTurnModel(
      speaker: ChatSpeaker.ai,
      textEn: reply.textEn,
      textTh: reply.textTh,
    );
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
    await Future<void>.delayed(
      const Duration(milliseconds: AppConstants.mockAiThinkingDelayMs),
    );

    final turnIndex = _simulationTurnCounts[sessionId] ?? 0;
    _simulationTurnCounts[sessionId] = turnIndex + 1;

    final simulationId = MockSimulationFlows.sessionSimulationIds[sessionId] ??
        'coffee_order_easy';
    final replies = MockSimulationFlows.repliesFor(simulationId);
    final reply = replies[turnIndex % replies.length];

    final checkpoints = MockSimulationFlows.sessionCheckpoints.putIfAbsent(
      sessionId,
      () => {
        for (final key in reply.checkpoints.keys) key: false,
      },
    );

    for (final entry in reply.checkpoints.entries) {
      checkpoints[entry.key] = entry.value;
    }

    final nextTurn = currentTurn + 1;
    final allComplete = checkpoints.values.every((v) => v);
    final maxTurns = 8;
    final isTaskComplete = allComplete || nextTurn >= maxTurns;

    return TurnExchangeResponseModel(
      aiResponse: reply.aiResponse,
      textTh: reply.textTh,
      isTaskComplete: isTaskComplete,
      updatedCheckpoints: Map<String, bool>.from(checkpoints),
      feedbackHints: FeedbackHints(
        grammarTip: turnIndex == 0
            ? "Instead of 'I want', you can say 'I would like' to be more polite."
            : null,
        mispronouncedWords: const [],
      ),
      currentTurn: nextTurn,
    );
  }

  @override
  Future<List<HintOption>> getHints({required String sessionId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return _hints;
  }

  @override
  Future<String?> extractIntroUserName({
    required String sessionId,
    required String transcript,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return IntroScript.extractUserName(transcript);
  }

  String _correctThaiMix(String text) {
    if (text.contains('มะพร้าว')) {
      return text.replaceAll('มะพร้าว', 'coconut');
    }
    return text;
  }
}

class MockReportRepository implements ReportRepository {
  @override
  Future<MissionResult> getMissionResult({required String sessionId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return MissionResultModel(
      sessionId: sessionId,
      topicId: 'coffee_order_easy',
      simulationId: 'coffee_order_easy',
      seriesId: 'everyday_life',
      seriesTitleEn: 'Everyday Life',
      seriesTitleTh: 'ชีวิตประจำวัน',
      missionTitleTh: 'สั่งกาแฟแก้วแรกที่นิวยอร์ก',
      overallScore: 92,
      scoreLabel: 'Excellent',
      starRating: 5,
      goldBananasEarned: 50,
      completedAt: DateTime.now(),
      bestSentenceEn: 'I would like a grande latte with oat milk, please.',
      bestSentenceNoteTh: 'สำเนียงเป๊ะมาก! แกรมม่าถูกต้องสมบูรณ์',
      pronunciationIssues: const [
        PronunciationIssue(word: 'Oat Milk', scorePercent: 62),
        PronunciationIssue(word: 'Grande', scorePercent: 48),
      ],
      speakingSkills: const SpeakingSkills(
        pronunciation: 4.5,
        fluency: 4.0,
        confidence: 4.8,
        vocabulary: 3.8,
        grammar: 3.9,
      ),
      turns: const [
        ChatTurn(
          speaker: ChatSpeaker.ai,
          textEn: 'Hi! What can I get for you today?',
          textTh: 'สวัสดีครับ! วันนี้รับอะไรดีครับ?',
        ),
        ChatTurn(
          speaker: ChatSpeaker.user,
          textEn: 'I would like a grande latte with oat milk, please.',
          originalTextEn: 'I want grande latte oat milk please',
          feedback: TurnFeedback(
            status: TurnFeedbackStatus.great,
            headlineTh: 'ดีมาก',
            detailTh: 'สั้น กระชับ และเป็นธรรมชาติ',
          ),
        ),
        ChatTurn(
          speaker: ChatSpeaker.ai,
          textEn: 'Sure! Anything else?',
          textTh: 'ได้เลยครับ! อย่างอื่นอีกไหมครับ?',
        ),
        ChatTurn(
          speaker: ChatSpeaker.user,
          textEn: 'No, that will be all. Thanks!',
          feedback: TurnFeedback(
            status: TurnFeedbackStatus.good,
            headlineTh: 'พูดได้ดี',
            detailTh: 'เป็นธรรมชาติและเหมาะกับสถานการณ์',
          ),
        ),
        ChatTurn(
          speaker: ChatSpeaker.ai,
          textEn: 'That will be five fifty.',
          textTh: 'ห้าดอลลาร์ห้าสิบเซนต์ครับ',
        ),
        ChatTurn(
          speaker: ChatSpeaker.user,
          textEn: '2 PM works well for me.',
          originalTextEn: 'Two PM is ok for me.',
          feedback: TurnFeedback(
            status: TurnFeedbackStatus.needsImprovement,
            headlineTh: 'พูดได้ แต่ยังไม่เป็นธรรมชาติที่สุด',
            detailTh: 'ใช้ได้ครับ แต่มีคำที่คนใช้บ่อยกว่า',
            suggestionEn: '2 PM works well for me.',
            suggestionReasonTh: '"works for me" มักใช้เวลาตอบรับเวลา',
          ),
        ),
      ],
      feedbackEn:
          'You did amazing today! Your confidence is growing with every sentence.',
      feedbackTh: 'วันนี้เก่งมากครับ! ความมั่นใจในการพูดดีขึ้นเรื่อยๆ เลย',
      grammarTip:
          'Instead of "I want...", try "I would like..." to sound more polite.',
      grammarTipTh:
          'แทนที่จะพูดว่า "I want..." เปลี่ยนเป็น "I would like..." จะดูสุภาพและเป็นทางการขึ้นเยอะเลยครับ!',
      duration: const Duration(minutes: AppConstants.sessionDurationMinutes),
      vocab: const [
        VocabItemModel(
          word: 'introduce',
          meaningTh: 'แนะนำตัว',
          exampleEn: 'Let me introduce myself.',
        ),
        VocabItemModel(
          word: 'confident',
          meaningTh: 'มั่นใจ',
          exampleEn: 'I feel more confident now.',
        ),
        VocabItemModel(
          word: 'practice',
          meaningTh: 'ฝึกฝน',
          exampleEn: 'Practice makes perfect.',
        ),
        VocabItemModel(
          word: 'pronunciation',
          meaningTh: 'การออกเสียง',
          exampleEn: 'Your pronunciation is improving.',
        ),
      ],
      rewards: const SessionRewardSummaryModel(
        xpEarned: 50,
        seedsEarned: 25,
        ratingLabel: 'Excellent',
        streakDays: 1,
        previousStreakDays: 0,
        isDailyMission: true,
        balances: RewardBalances(
          bananas: AppConstants.defaultBananaBalance,
          xp: AppConstants.defaultXpBalance,
          seeds: 3,
        ),
      ),
    );
  }

  @override
  Future<IntroReport> getIntroReport({required String sessionId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return IntroReportModel(
      sessionId: sessionId,
      userName: 'เจ',
      levelTitle: 'Ready to Fly',
      levelEmoji: '✈️',
      summaryTh:
          'คุณมีความกล้าสื่อสารและสำเนียงฟังง่ายมาก มาอัปสกิลต่อกันเถอะ!',
      pronunciationScore: 65,
      confidenceScore: 100,
      listeningScore: 75,
    );
  }
}

class MockUserRepository implements UserRepository {
  MockUserRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _perfectStarsKey = 'mock_server_perfect_stars';

  @override
  Future<Set<String>> getPerfectStars() async =>
      (_prefs.getStringList(_perfectStarsKey) ?? const []).toSet();

  @override
  Future<Set<String>> addPerfectStars(Iterable<String> keys) async {
    final all = {...await getPerfectStars(), ...keys};
    await _prefs.setStringList(_perfectStarsKey, all.toList());
    return all;
  }

  @override
  Future<int?> getPlacementBetterThanPercent() async => 75;

  String _todayKey() {
    final today = DateTime.now();
    return '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
  }

  @override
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
  }) async {
    if (displayName != null && displayName.trim().isNotEmpty) {
      await _prefs.setString(
          AppConstants.userDisplayNameKey, displayName.trim());
    }
    if (lessonTeachingLanguage != null) {
      await _prefs.setString(
        AppConstants.lessonTeachingLanguageKey,
        lessonTeachingLanguage,
      );
    }
    if (reminderSlot != null) {
      await _prefs.setString(AppConstants.reminderSlotKey, reminderSlot);
    }

    final dailyMissionUsedDate =
        _prefs.getString(AppConstants.dailyMissionUsedDateKey);

    return UserProfile(
      displayName:
          _prefs.getString(AppConstants.userDisplayNameKey) ?? 'เพื่อน',
      bananaBalance: _prefs.getInt(AppConstants.bananaBalanceKey) ??
          AppConstants.defaultBananaBalance,
      freeBananaBalance: _prefs.getInt(AppConstants.freeBananaBalanceKey),
      xpBalance: _prefs.getInt(AppConstants.xpBalanceKey) ??
          AppConstants.defaultXpBalance,
      bananaSeedBalance: _prefs.getInt(AppConstants.bananaSeedBalanceKey) ?? 0,
      streakDays: _prefs.getInt(AppConstants.streakPrefsKey) ?? 0,
      dailySpeakCount: _prefs.getInt(AppConstants.dailySpeakCountKey) ?? 0,
      dailyUsedToday: dailyMissionUsedDate == _todayKey(),
      onboardingCompleted:
          _prefs.getBool(AppConstants.onboardingCompletedKey) ?? false,
      unlockedAvatarIds: _readUnlockedAvatarIds(),
      lessonTeachingLanguage: lessonTeachingLanguageFromStorage(
        _prefs.getString(AppConstants.lessonTeachingLanguageKey),
      ).apiValue,
      selfReportedEnglishLevel:
          _prefs.getString(AppConstants.selfReportedEnglishLevelKey),
      acquisitionSource: _prefs.getString(AppConstants.acquisitionSourceKey),
      acquisitionDetail: _prefs.getString(AppConstants.acquisitionDetailKey),
      surveyGender: _prefs.getString(AppConstants.surveyGenderKey),
      surveyAgeRange: _prefs.getString(AppConstants.surveyAgeRangeKey),
      reminderSlot: _prefs.getString(AppConstants.reminderSlotKey),
      placementRetestAvailable: true,
      placementRetestBananaCost: 0,
      streakShieldCount: _prefs.getInt('streak_shield_count') ?? 0,
      streakRevivalCount: _prefs.getInt('streak_revival_count') ?? 0,
      unlockedAppIconIds:
          _prefs.getStringList('unlocked_app_icon_ids') ?? const [],
      activeAppIconId: _prefs.getString('active_app_icon_id'),
    );
  }

  List<String> _readUnlockedAvatarIds() {
    final unlocked = <String>{...DefaultAvatars.freeIds};
    final stored = _prefs.getStringList(AppConstants.unlockedAvatarIdsKey);
    if (stored != null) unlocked.addAll(stored);
    return unlocked.toList(growable: false);
  }

  @override
  Future<UserProfile> purchaseGemShopSku(String sku) async {
    final seeds = _prefs.getInt(AppConstants.bananaSeedBalanceKey) ?? 0;
    final prices = <String, int>{
      'streak_shield': 120,
      'streak_revival': 300,
      'app_icon_classic': 0,
      'app_icon_sensei_b': 750,
    };
    final price = prices[sku] ?? DefaultAvatars.byId(sku).seedCost;
    if (seeds < price) throw Exception('Insufficient gem balance');
    await _prefs.setInt(AppConstants.bananaSeedBalanceKey, seeds - price);
    if (sku == 'streak_shield') {
      await _prefs.setInt(
        'streak_shield_count',
        (_prefs.getInt('streak_shield_count') ?? 0) + 1,
      );
    } else if (sku == 'streak_revival') {
      await _prefs.setInt(
        'streak_revival_count',
        (_prefs.getInt('streak_revival_count') ?? 0) + 1,
      );
    } else if (sku.startsWith('app_icon_') && sku != 'app_icon_classic') {
      final icons = _prefs.getStringList('unlocked_app_icon_ids') ?? [];
      if (!icons.contains(sku)) {
        await _prefs.setStringList('unlocked_app_icon_ids', [...icons, sku]);
      }
    } else if (!sku.startsWith('streak_') && !sku.startsWith('app_icon_')) {
      return unlockAvatar(sku);
    }
    return syncProfile();
  }

  @override
  Future<UserProfile> setAppIcon(String iconId) async {
    await _prefs.setString('active_app_icon_id', iconId);
    return syncProfile();
  }

  @override
  Future<UserProfile> unlockAvatar(
    String avatarId, {
    int perfectMinigameStars = 0,
  }) async {
    final avatar = DefaultAvatars.byId(avatarId);
    if (!DefaultAvatars.isKnownId(avatar.id)) {
      throw Exception('Unknown avatar');
    }

    final unlocked = _readUnlockedAvatarIds().toSet();
    if (unlocked.contains(avatar.id) || avatar.isFree) {
      if (!unlocked.contains(avatar.id)) {
        unlocked.add(avatar.id);
        await _prefs.setStringList(
          AppConstants.unlockedAvatarIdsKey,
          unlocked.toList(),
        );
      }
      return syncProfile();
    }

    if (avatar.minPerfectStars > 0 &&
        perfectMinigameStars < avatar.minPerfectStars) {
      throw Exception('Not enough Perfect Stars');
    }

    final seeds = _prefs.getInt(AppConstants.bananaSeedBalanceKey) ?? 0;
    if (seeds < avatar.seedCost) {
      throw Exception('Insufficient banana seed balance');
    }

    await _prefs.setInt(
      AppConstants.bananaSeedBalanceKey,
      seeds - avatar.seedCost,
    );
    unlocked.add(avatar.id);
    await _prefs.setStringList(
      AppConstants.unlockedAvatarIdsKey,
      unlocked.toList(),
    );
    return syncProfile();
  }

  @override
  Future<UserProfile> selectAvatar(String avatarId) async {
    final avatar = DefaultAvatars.byId(avatarId);
    await _prefs.setString(AppConstants.userAvatarIdKey, avatar.id);
    return syncProfile();
  }

  @override
  Future<UserProfile> claimRewardedAd() async => syncProfile();

  @override
  Future<UserProfile> completeOnboarding({String? displayName}) async {
    if (displayName != null && displayName.trim().isNotEmpty) {
      await _prefs.setString(
          AppConstants.userDisplayNameKey, displayName.trim());
    }
    await _prefs.setBool(AppConstants.onboardingCompletedKey, true);
    if (!_prefs.containsKey(AppConstants.bananaBalanceKey)) {
      await _prefs.setInt(AppConstants.bananaBalanceKey, 2);
      await _prefs.setInt(AppConstants.freeBananaBalanceKey, 2);
    }
    return syncProfile();
  }

  @override
  Future<UserProfile> saveEnglishLevelSurvey(String level) async {
    await _prefs.setString(AppConstants.selfReportedEnglishLevelKey, level);
    return syncProfile();
  }

  @override
  Future<UserProfile> saveAcquisitionSourceSurvey(
    String source, {
    String? detail,
  }) async {
    await _prefs.setString(AppConstants.acquisitionSourceKey, source);
    if (detail != null && detail.isNotEmpty) {
      await _prefs.setString(AppConstants.acquisitionDetailKey, detail);
    } else {
      await _prefs.remove(AppConstants.acquisitionDetailKey);
    }
    return syncProfile();
  }

  @override
  Future<UserProfile> saveAboutYouSurvey({
    required String gender,
    required String ageRange,
  }) async {
    await _prefs.setString(AppConstants.surveyGenderKey, gender);
    await _prefs.setString(AppConstants.surveyAgeRangeKey, ageRange);
    return syncProfile();
  }

  @override
  Future<UserProfile> refillBananasDebug() async {
    final current = _prefs.getInt(AppConstants.bananaBalanceKey) ??
        AppConstants.defaultBananaBalance;
    final maxFree = BananaTicketRules.defaults.maxBalance;
    final free = UserProfile.resolveFreeBananaBalance(
      bananaBalance: current,
      freeBananaBalance: _prefs.getInt(AppConstants.freeBananaBalanceKey),
    );
    final requested = AppConstants.debugBananaRefillAmount;
    var credit = maxFree - free;
    if (credit < 0) credit = 0;
    if (credit > requested) credit = requested;
    if (credit > 0) {
      await _prefs.setInt(AppConstants.bananaBalanceKey, current + credit);
      await _prefs.setInt(AppConstants.freeBananaBalanceKey, free + credit);
    }
    return syncProfile();
  }

  @override
  Future<DebugRefillBananasResult> refillBananasDebugByDisplayName(
    String displayName,
  ) async {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) {
      throw StateError('displayName is required');
    }
    return DebugRefillBananasResult(
      displayName: trimmed,
      bananaBalance: AppConstants.debugBananaRefillAmount,
      credited: AppConstants.debugBananaRefillAmount,
    );
  }

  @override
  Future<UserProfile> resetStreakDebug() async {
    await _prefs.setInt(AppConstants.streakPrefsKey, 0);
    await _prefs.remove(AppConstants.lastSessionDateKey);
    await _prefs.remove(AppConstants.dailyMissionUsedDateKey);
    return syncProfile();
  }

  @override
  Future<UserProfile> resetProgressDebug() async {
    await _prefs.setInt(AppConstants.streakPrefsKey, 0);
    await _prefs.remove(AppConstants.lastSessionDateKey);
    await _prefs.remove(AppConstants.dailyMissionUsedDateKey);
    await _prefs.setInt(AppConstants.dailySpeakCountKey, 0);
    await _prefs.remove(AppConstants.dailySpeakCompletedDateKey);
    await _prefs.remove(AppConstants.dailySpeakDismissedDateKey);
    MockDailySpeakRepository.resetClaimedForDebug();
    return syncProfile();
  }

  @override
  Future<UserProfile> resetPlacementRetestDebug() async {
    return syncProfile();
  }

  @override
  Future<UserProfile> resetDailySpeakDebug() async {
    await _prefs.remove(AppConstants.dailySpeakCompletedDateKey);
    await _prefs.remove(AppConstants.dailySpeakDismissedDateKey);
    final count = _prefs.getInt(AppConstants.dailySpeakCountKey) ?? 0;
    if (count > 0) {
      await _prefs.setInt(AppConstants.dailySpeakCountKey, count - 1);
    }
    MockDailySpeakRepository.resetClaimedForDebug();
    return syncProfile();
  }

  @override
  Future<void> recordSpokenTurn() async {}

  @override
  Future<UserAuthStatus> getAuthStatus() async {
    final providers = _prefs.getStringList('mock_auth_providers') ?? [];
    return UserAuthStatus(
      isGuest: providers.isEmpty,
      email: _prefs.getString('mock_auth_email'),
      providers: providers,
    );
  }

  @override
  Future<UserProfile> linkAuth() async {
    await _prefs.setStringList('mock_auth_providers', ['google']);
    await _prefs.setString('mock_auth_email', 'guest@example.com');
    return _profileWithAuth(
      await syncProfile(),
      email: 'guest@example.com',
      providers: ['google'],
    );
  }

  @override
  Future<UserProfile> linkProvider() async {
    final providers = List<String>.from(
      _prefs.getStringList('mock_auth_providers') ?? ['google'],
    );
    if (!providers.contains('apple')) providers.add('apple');
    await _prefs.setStringList('mock_auth_providers', providers);
    return _profileWithAuth(
      await syncProfile(),
      email: _prefs.getString('mock_auth_email') ?? 'guest@example.com',
      providers: providers,
    );
  }

  @override
  Future<void> deleteAccount() async {
    await _prefs.remove('mock_auth_providers');
    await _prefs.remove('mock_auth_email');
    await _prefs.remove(AppConstants.onboardingCompletedKey);
    await _prefs.remove(AppConstants.userDisplayNameKey);
    await _prefs.remove(AppConstants.bananaBalanceKey);
    await _prefs.remove(AppConstants.xpBalanceKey);
  }

  @override
  Future<BugTicket> submitBugReport({
    required String message,
    String? screenshotPath,
    String? appVersion,
    String? buildNumber,
    String? platform,
    String? locale,
    String? route,
  }) async {
    final n = (_prefs.getInt('mock_bug_ticket_n') ?? 0) + 1;
    await _prefs.setInt('mock_bug_ticket_n', n);
    return BugTicket(
      id: 'mock-ticket-$n',
      ticketNumber: n,
      ticketCode: 'B-$n',
      status: BugTicketStatus.open,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<List<BugTicketThread>> listMyBugTickets() async => const [];

  @override
  Future<BugTicketThread> getBugTicket(String id) async => BugTicketThread(
        ticket: BugTicket(
          id: id,
          ticketNumber: 0,
          ticketCode: 'B-0',
          status: BugTicketStatus.open,
          createdAt: DateTime.now(),
        ),
        message: '',
        messages: const [],
      );

  @override
  Future<BugTicketThread> replyBugTicket(String id, String body) =>
      getBugTicket(id);

  UserProfile _profileWithAuth(
    UserProfile profile, {
    required String? email,
    required List<String> providers,
  }) {
    return UserProfile(
      anonymousId: profile.anonymousId ??
          _prefs.getString(AppConstants.anonymousUserIdKey),
      displayName: profile.displayName,
      bananaBalance: profile.bananaBalance,
      freeBananaBalance: profile.freeBananaBalance,
      xpBalance: profile.xpBalance,
      bananaSeedBalance: profile.bananaSeedBalance,
      streakDays: profile.streakDays,
      dailyUsedToday: profile.dailyUsedToday,
      onboardingCompleted: profile.onboardingCompleted,
      dailySpeakCount: profile.dailySpeakCount,
      unlockedAvatarIds: profile.unlockedAvatarIds,
      lessonTeachingLanguage: profile.lessonTeachingLanguage,
      selfReportedEnglishLevel: profile.selfReportedEnglishLevel,
      acquisitionSource: profile.acquisitionSource,
      surveyGender: profile.surveyGender,
      surveyAgeRange: profile.surveyAgeRange,
      bananaTicket: profile.bananaTicket,
      email: email,
      isGuest: providers.isEmpty,
      linkedProviders: providers,
      placementRetestAvailable: profile.placementRetestAvailable,
      placementRetestBananaCost: profile.placementRetestBananaCost,
      placementRetestNextDateKey: profile.placementRetestNextDateKey,
      placementRetestDaysRemaining: profile.placementRetestDaysRemaining,
      placementRetestCooldownDays: profile.placementRetestCooldownDays,
      placementPublicResult: profile.placementPublicResult,
      authSessionId: profile.authSessionId,
      streakShieldCount: profile.streakShieldCount,
      streakRevivalCount: profile.streakRevivalCount,
      unlockedAppIconIds: profile.unlockedAppIconIds,
      activeAppIconId: profile.activeAppIconId,
    );
  }
}

class MockSeriesRepository implements SeriesRepository {
  static List<SeriesMissionProgress> _missions(
    List<String> ids, {
    Set<String> completed = const {},
  }) {
    return [
      for (var i = 0; i < ids.length; i++)
        SeriesMissionProgress(
          simulationId: ids[i],
          order: i + 1,
          isCompleted: completed.contains(ids[i]),
        ),
    ];
  }

  static const _socialMissionIds = [
    'meet_new_friend_easy',
    'small_talk_easy',
    'join_english_club_easy',
    'talk_about_trip_easy',
    'catch_up_old_friend_easy',
  ];

  static const _everydayLifeMissionIds = [
    'coffee_order_easy',
    'restaurant_order_easy',
    'movie_tickets_easy',
    'taxi_ride_easy',
    'hotel_checkin_easy',
    'airport_checkin_easy',
    'explain_what_happened_easy',
    'what_were_you_doing_easy',
  ];

  static const _workCareerMissionIds = [
    'meet_client_easy',
    'business_meeting_easy',
    'business_phone_easy',
  ];

  static const _survivalMissionIds = [
    'doctor_visit_easy',
    'ask_help_easy',
    'pharmacy_easy',
  ];

  static final _catalog = <Series>[
    Series(
      seriesId: 'social',
      titleEn: 'Social',
      titleTh: 'สังคม',
      subtitleTh: 'คุยกับคนใหม่และฝึกบทสนทนาในสังคม',
      order: 0,
      coverImage: 'category_social',
      isUnlocked: true,
      isCompleted: false,
      completedMissions: 0,
      totalMissions: 5,
      currentSimulationId: 'meet_new_friend_easy',
      missions: _missions(_socialMissionIds),
    ),
    Series(
      seriesId: 'everyday_life',
      titleEn: 'Everyday Life',
      titleTh: 'ชีวิตประจำวัน',
      subtitleTh: 'ฝึกพูดในสถานการณ์รอบตัวและตอนเดินทาง',
      order: 1,
      coverImage: 'category_daily_life',
      isUnlocked: false,
      isCompleted: false,
      completedMissions: 0,
      totalMissions: 8,
      currentSimulationId: null,
      missions: _missions(_everydayLifeMissionIds),
    ),
    Series(
      seriesId: 'work_career',
      titleEn: 'Work & Career',
      titleTh: 'งานและอาชีพ',
      subtitleTh: 'สื่อสารในงานได้อย่างมั่นใจ',
      order: 2,
      coverImage: 'category_business',
      isUnlocked: false,
      isCompleted: false,
      completedMissions: 0,
      totalMissions: 3,
      currentSimulationId: null,
      missions: _missions(_workCareerMissionIds),
    ),
    Series(
      seriesId: 'survival',
      titleEn: 'Survival',
      titleTh: 'เอาตัวรอด',
      subtitleTh: 'เอาตัวรอดเมื่อเกิดเหตุไม่คาดคิด',
      order: 3,
      coverImage: 'category_survival',
      isUnlocked: false,
      isCompleted: false,
      completedMissions: 0,
      totalMissions: 3,
      currentSimulationId: null,
      missions: _missions(_survivalMissionIds),
    ),
  ];

  @override
  Future<List<Series>> getSeries() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return SeriesDisplay.normalizeCatalogOrder(_catalog);
  }

  @override
  Future<Series> getSeriesById(String seriesId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final resolved = SeriesDisplay.resolveSeriesId(seriesId);
    for (final series in SeriesDisplay.normalizeCatalogOrder(_catalog)) {
      if (series.seriesId == resolved) return series;
    }
    throw StateError('Series not found: $seriesId');
  }
}

class MockNotificationRepository implements NotificationRepository {
  @override
  Future<NotificationListPage> getNotifications({
    int limit = 30,
    String? cursor,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final now = DateTime.now();
    return NotificationListPageModel(
      unreadCount: 1,
      items: [
        AppNotificationModel(
          id: 'mock-notif-1',
          type: 'first_banana',
          title: 'กล้วยมาแล้ว! 🍌',
          body: 'กล้วยของวันนี้มาส่งแล้วนะ!',
          sentAt: now.subtract(const Duration(hours: 1)),
          route: '/train',
        ),
        AppNotificationModel(
          id: 'mock-notif-2',
          type: 'streak_reminder',
          title: '🔥 Streak',
          body: 'อย่าให้ Streak หลุดนะ ครูพี่บีรออยู่ 🍌',
          sentAt: now.subtract(const Duration(days: 1)),
          readAt: now.subtract(const Duration(hours: 20)),
          route: '/train',
        ),
      ],
    );
  }

  @override
  Future<AppNotification> markRead(String notificationId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final now = DateTime.now();
    return AppNotificationModel(
      id: notificationId,
      type: 'first_banana',
      title: 'กล้วยมาแล้ว! 🍌',
      body: 'กล้วยของวันนี้มาส่งแล้วนะ!',
      sentAt: now,
      readAt: now,
      route: '/train',
    );
  }

  @override
  Future<int> markAllRead() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return 1;
  }
}

class MockActivityRepository implements ActivityRepository {
  List<ActivityItem> get _items {
    final now = DateTime.now();
    return [
      ActivityItemModel(
        sessionId: 'mock-session-1',
        simulationId: 'coffee_order_easy',
        seriesId: 'everyday_life',
        seriesTitleEn: 'Everyday Life',
        seriesTitleTh: 'ชีวิตประจำวัน',
        titleEn: 'Order Coffee',
        titleTh: 'สั่งกาแฟแก้วแรกที่นิวยอร์ก',
        coverImage: 'category_daily_life',
        completedAt: now.subtract(const Duration(hours: 2)),
        overallScore: 95,
        scoreLabel: 'Excellent',
        starRating: 5,
        xpEarned: 50,
        seedsEarned: 25,
        hasDetails: true,
      ),
      ActivityItemModel(
        sessionId: 'mock-session-2',
        simulationId: 'restaurant_order_easy',
        seriesId: 'everyday_life',
        seriesTitleEn: 'Everyday Life',
        seriesTitleTh: 'ชีวิตประจำวัน',
        titleEn: 'Order at a Restaurant',
        titleTh: 'สั่งอาหารมื้อเย็นที่ร้านอาหาร',
        coverImage: 'category_daily_life',
        completedAt: now.subtract(const Duration(days: 1, hours: 3)),
        overallScore: 82,
        scoreLabel: 'Great Job',
        starRating: 4,
        xpEarned: 40,
        seedsEarned: 15,
        hasDetails: true,
      ),
      ActivityItemModel(
        sessionId: 'mock-session-3',
        simulationId: 'hotel_checkin_easy',
        seriesId: 'everyday_life',
        seriesTitleEn: 'Everyday Life',
        seriesTitleTh: 'ชีวิตประจำวัน',
        titleEn: 'Hotel Check-in',
        titleTh: 'เช็กอินที่โรงแรม',
        coverImage: 'category_daily_life',
        completedAt: now.subtract(const Duration(days: 1, hours: 8)),
        overallScore: 88,
        scoreLabel: 'Great Job',
        starRating: 4,
        xpEarned: 40,
        seedsEarned: 15,
        hasDetails: true,
      ),
      ActivityItemModel(
        sessionId: 'mock-session-4',
        simulationId: 'movie_tickets_easy',
        seriesId: 'everyday_life',
        seriesTitleEn: 'Everyday Life',
        seriesTitleTh: 'ชีวิตประจำวัน',
        titleEn: 'Buy Movie Tickets',
        titleTh: 'ซื้อตั๋วหนังและเลือกที่นั่ง',
        coverImage: 'category_daily_life',
        completedAt: now.subtract(const Duration(days: 2, hours: 5)),
        overallScore: 76,
        scoreLabel: 'Great Job',
        starRating: 4,
        xpEarned: 40,
        seedsEarned: 15,
        hasDetails: true,
      ),
      ActivityItemModel(
        sessionId: 'mock-session-5',
        simulationId: 'taxi_ride_easy',
        seriesId: 'everyday_life',
        seriesTitleEn: 'Everyday Life',
        seriesTitleTh: 'ชีวิตประจำวัน',
        titleEn: 'Take a Taxi',
        titleTh: 'เรียกแท็กซี่ไปจุดหมาย',
        coverImage: 'category_daily_life',
        completedAt: now.subtract(const Duration(days: 3, hours: 4)),
        overallScore: 91,
        scoreLabel: 'Excellent',
        starRating: 5,
        xpEarned: 50,
        seedsEarned: 25,
        hasDetails: true,
      ),
    ];
  }

  @override
  Future<ActivityListPage> getActivity({
    int limit = 20,
    String? cursor,
    String? date,
    String? simulationId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    var filtered = List<ActivityItem>.from(_items);
    if (simulationId != null) {
      filtered = filtered.where((e) => e.simulationId == simulationId).toList();
    }
    if (date != null) {
      filtered = filtered.where((e) {
        final d = e.completedAt.toUtc();
        final key =
            '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
        return key == date;
      }).toList();
    }
    if (cursor != null) {
      final idx = filtered.indexWhere((e) => e.sessionId == cursor);
      if (idx >= 0) {
        filtered = filtered.sublist(idx + 1);
      }
    }
    final page = filtered.take(limit).toList();
    final hasMore = filtered.length > limit;
    return ActivityListPageModel(
      items: page,
      nextCursor: hasMore ? page.last.sessionId : null,
    );
  }

  @override
  Future<List<String>> getActivityDays({
    required int year,
    required int month,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final dates = <String>{};
    for (final item in _items) {
      final d = item.completedAt.toUtc();
      if (d.year == year && d.month == month) {
        dates.add(
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        );
      }
    }
    return dates.toList()..sort();
  }
}

class MockLessonRepository implements LessonRepository {
  @override
  Future<LessonProgress> getProgress() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return const LessonProgressModel(
      bananaCost: 1,
      lessonReward: LessonRewardInfo(xp: 20, seeds: 10),
      reviewReward: LessonRewardInfo(xp: 5, seeds: 2),
      completedCount: 0,
      totalPlayable: 11,
      currentLessonId: 'greetings',
      lastStudiedLessonId: 'greetings',
      lessons: [
        LessonProgressItemModel(
          lessonId: 'greetings',
          order: 1,
          titleEn: 'Greetings',
          titleTh: 'การทักทาย',
          estimatedMinutesMin: 4,
          estimatedMinutesMax: 7,
          status: LessonProgressStatus.inProgress,
          isPlayable: true,
        ),
      ],
    );
  }

  @override
  Future<LessonQuote> getQuote(String lessonId) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    return LessonQuote(
      lessonId: lessonId,
      bananaCost: 1,
      completed: false,
    );
  }

  @override
  Future<LessonRatingSubmitResult> submitRating({
    required String lessonId,
    required int stars,
    String? sessionId,
    String? feedback,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final hasComment = feedback != null && feedback.trim().isNotEmpty;
    if (!hasComment) return const LessonRatingSubmitResult();
    return const LessonRatingSubmitResult(
      bananasGranted: 1,
      bananaBalance: AppConstants.defaultBananaBalance + 1,
    );
  }

  @override
  Future<LessonRecentLearners> getRecentLearners(String lessonId) async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
    return const LessonRecentLearners(
      total: 9,
      avatarIds: ['bogy', 'nana', 'kenji', 'sky', 'ray'],
    );
  }
}

class MockAchievementRepository implements AchievementRepository {
  @override
  Future<AchievementsSummary> getAchievements() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final now = DateTime.now();
    final items = <Achievement>[
      AchievementModel(
        achievementId: 'first_hello',
        category: AchievementCategory.gettingStarted,
        rarity: AchievementRarity.common,
        titleEn: 'First Hello',
        titleTh: 'สวัสดีครั้งแรก',
        descriptionEn: 'Speak your first sentence.',
        descriptionTh: 'พูดประโยคแรก',
        iconKey: 'hand',
        target: 1,
        progress: 1,
        isUnlocked: true,
        unlockedAt: now.subtract(const Duration(days: 5)),
      ),
      AchievementModel(
        achievementId: 'first_lesson',
        category: AchievementCategory.gettingStarted,
        rarity: AchievementRarity.common,
        titleEn: 'First Lesson',
        titleTh: 'บทเรียนแรก',
        descriptionEn: 'Complete your first lesson.',
        descriptionTh: 'เรียนบทแรกจบ',
        iconKey: 'open_book',
        target: 1,
        progress: 1,
        isUnlocked: true,
        unlockedAt: now.subtract(const Duration(days: 4)),
      ),
      const AchievementModel(
        achievementId: 'first_mission',
        category: AchievementCategory.gettingStarted,
        rarity: AchievementRarity.common,
        titleEn: 'First Mission',
        titleTh: 'มิชชันแรก',
        descriptionEn: 'Complete your first mission.',
        descriptionTh: 'จบ Mission แรก',
        iconKey: 'target',
        target: 1,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'beginner',
        category: AchievementCategory.gettingStarted,
        rarity: AchievementRarity.common,
        titleEn: 'Beginner',
        titleTh: 'มือใหม่',
        descriptionEn: 'Complete the Basic Course.',
        descriptionTh: 'จบ Basic Course',
        iconKey: 'sprout',
        target: 15,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'study_time',
        category: AchievementCategory.learning,
        rarity: AchievementRarity.common,
        titleEn: 'Study Time',
        titleTh: 'เวลาเรียน',
        descriptionEn: 'Complete 3 lessons.',
        descriptionTh: 'จบบทเรียนครบ 3 บท',
        iconKey: 'open_book',
        target: 3,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'bookworm',
        category: AchievementCategory.learning,
        rarity: AchievementRarity.rare,
        titleEn: 'Bookworm',
        titleTh: 'หนอนหนังสือ',
        descriptionEn: 'Complete 10 lessons.',
        descriptionTh: 'จบบทเรียนครบ 10 บท',
        iconKey: 'stack_of_books',
        target: 10,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'scholar',
        category: AchievementCategory.learning,
        rarity: AchievementRarity.epic,
        titleEn: 'Scholar',
        titleTh: 'นักเรียนรู้',
        descriptionEn: 'Complete 20 lessons.',
        descriptionTh: 'จบบทเรียนครบ 20 บท',
        iconKey: 'graduation_cap',
        target: 20,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'banana_graduate',
        category: AchievementCategory.learning,
        rarity: AchievementRarity.legendary,
        titleEn: 'Banana Graduate',
        titleTh: 'บัณฑิตกล้วย',
        descriptionEn: 'Complete every lesson in the curriculum.',
        descriptionTh: 'เรียนครบทุกบทในหลักสูตร',
        iconKey: 'trophy',
        target: 30,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'clear_voice',
        category: AchievementCategory.learning,
        rarity: AchievementRarity.epic,
        titleEn: 'Clear Voice',
        titleTh: 'เสียงชัด',
        descriptionEn: 'Complete the Pronunciation Course.',
        descriptionTh: 'จบคอร์สออกเสียง',
        iconKey: 'microphone',
        target: 34,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'say_hello',
        category: AchievementCategory.speaking,
        rarity: AchievementRarity.common,
        titleEn: 'Say Hello',
        titleTh: 'ทักทาย',
        descriptionEn: 'Complete 1 speaking session.',
        descriptionTh: 'จบเซสชันพูด 1 ครั้ง',
        iconKey: 'smile',
        target: 1,
        progress: 1,
        isUnlocked: true,
      ),
      const AchievementModel(
        achievementId: 'talkative',
        category: AchievementCategory.speaking,
        rarity: AchievementRarity.rare,
        titleEn: 'Talkative',
        titleTh: 'ช่างพูด',
        descriptionEn: 'Complete 10 speaking sessions.',
        descriptionTh: 'จบเซสชันพูดครบ 10 ครั้ง',
        iconKey: 'two_speech_bubbles',
        target: 10,
        progress: 2,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'smooth_speaker',
        category: AchievementCategory.speaking,
        rarity: AchievementRarity.epic,
        titleEn: 'Smooth Speaker',
        titleTh: 'พูดคล่อง',
        descriptionEn: 'Complete 25 speaking sessions.',
        descriptionTh: 'จบเซสชันพูดครบ 25 ครั้ง',
        iconKey: 'microphone',
        target: 25,
        progress: 2,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'conversation_master',
        category: AchievementCategory.speaking,
        rarity: AchievementRarity.legendary,
        titleEn: 'Conversation Master',
        titleTh: 'ราชาสนทนา',
        descriptionEn: 'Complete 50 speaking sessions.',
        descriptionTh: 'จบเซสชันพูดครบ 50 ครั้ง',
        iconKey: 'crown',
        target: 50,
        progress: 2,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'streak_3',
        category: AchievementCategory.consistency,
        rarity: AchievementRarity.common,
        titleEn: '3 Day Streak',
        titleTh: 'ต่อเนื่อง 3 วัน',
        descriptionEn: 'Reach a 3-day learning streak.',
        descriptionTh: 'เรียนต่อเนื่องครบ 3 วัน',
        iconKey: 'fire_3',
        target: 3,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'streak_7',
        category: AchievementCategory.consistency,
        rarity: AchievementRarity.rare,
        titleEn: '7 Day Streak',
        titleTh: 'ต่อเนื่อง 7 วัน',
        descriptionEn: 'Reach a 7-day learning streak.',
        descriptionTh: 'เรียนต่อเนื่องครบ 7 วัน',
        iconKey: 'fire_7',
        target: 7,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'streak_14',
        category: AchievementCategory.consistency,
        rarity: AchievementRarity.epic,
        titleEn: '14 Day Streak',
        titleTh: 'ต่อเนื่อง 14 วัน',
        descriptionEn: 'Reach a 14-day learning streak.',
        descriptionTh: 'เรียนต่อเนื่องครบ 14 วัน',
        iconKey: 'fire_14',
        target: 14,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'streak_30',
        category: AchievementCategory.consistency,
        rarity: AchievementRarity.legendary,
        titleEn: '30 Day Streak',
        titleTh: 'ต่อเนื่อง 30 วัน',
        descriptionEn: 'Reach a 30-day learning streak.',
        descriptionTh: 'เรียนต่อเนื่องครบ 30 วัน',
        iconKey: 'fire_30',
        target: 30,
        progress: 1,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'crystal_clear',
        category: AchievementCategory.skill,
        rarity: AchievementRarity.rare,
        titleEn: 'Crystal Clear',
        titleTh: 'ชัดเจน',
        descriptionEn: 'Complete a mission without any pronunciation mistakes.',
        descriptionTh: 'จบมิชชันโดยออกเสียงไม่ผิดเลย',
        iconKey: 'crystal',
        target: 1,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'no_hint_hero',
        category: AchievementCategory.skill,
        rarity: AchievementRarity.epic,
        titleEn: 'No Hint Hero',
        titleTh: 'ฮีโร่ไม่ใช้ใบ้',
        descriptionEn: 'Complete a mission without opening hints.',
        descriptionTh: 'จบมิชชันโดยไม่เปิดใบ้เลย',
        iconKey: 'shield_check',
        target: 1,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'english_only',
        category: AchievementCategory.skill,
        rarity: AchievementRarity.epic,
        titleEn: 'English Only',
        titleTh: 'อังกฤษล้วน',
        descriptionEn: 'Complete a mission without Thai Mix.',
        descriptionTh: 'จบมิชชันโดยไม่ใช้ Thai Mix',
        iconKey: 'speech_bubble_en',
        target: 1,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'perfect_mission',
        category: AchievementCategory.skill,
        rarity: AchievementRarity.legendary,
        titleEn: 'Perfect Mission',
        titleTh: 'มิชชันสมบูรณ์',
        descriptionEn: 'Score 100% on a mission.',
        descriptionTh: 'ได้คะแนนมิชชันเต็ม 100%',
        iconKey: 'bullseye',
        target: 100,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'perfect_drill',
        category: AchievementCategory.skill,
        rarity: AchievementRarity.rare,
        titleEn: 'Perfect Drill',
        titleTh: 'ดริลเป๊ะ',
        descriptionEn: 'Complete a Vocab Drill with no mistakes.',
        descriptionTh: 'จบ Vocab Drill โดยไม่ผิดเลย',
        iconKey: 'crystal',
        target: 1,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'daily_life_explorer',
        category: AchievementCategory.explorer,
        rarity: AchievementRarity.common,
        titleEn: 'Daily Life Explorer',
        titleTh: 'นักสำรวจชีวิตประจำวัน',
        descriptionEn: 'Complete every Daily Life mission.',
        descriptionTh: 'จบมิชชันในหมวดชีวิตประจำวันครบทุกอัน',
        iconKey: 'coffee_cup',
        target: 5,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'travel_explorer',
        category: AchievementCategory.explorer,
        rarity: AchievementRarity.rare,
        titleEn: 'Travel Explorer',
        titleTh: 'นักสำรวจการเดินทาง',
        descriptionEn: 'Complete every Travel mission.',
        descriptionTh: 'จบมิชชันในหมวดการเดินทางครบทุกอัน',
        iconKey: 'airplane',
        target: 3,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'social_explorer',
        category: AchievementCategory.explorer,
        rarity: AchievementRarity.common,
        titleEn: 'Social Explorer',
        titleTh: 'นักสำรวจสังคม',
        descriptionEn: 'Complete every Social mission.',
        descriptionTh: 'จบมิชชันในหมวดสังคมครบทุกอัน',
        iconKey: 'two_speech_bubbles',
        target: 5,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'work_career_explorer',
        category: AchievementCategory.explorer,
        rarity: AchievementRarity.rare,
        titleEn: 'Work Explorer',
        titleTh: 'นักสำรวจงานและอาชีพ',
        descriptionEn: 'Complete every Work & Career mission.',
        descriptionTh: 'จบมิชชันในหมวดงานและอาชีพครบทุกอัน',
        iconKey: 'briefcase',
        target: 3,
        progress: 0,
        isUnlocked: false,
      ),
      const AchievementModel(
        achievementId: 'survival_explorer',
        category: AchievementCategory.explorer,
        rarity: AchievementRarity.epic,
        titleEn: 'Survival Explorer',
        titleTh: 'นักสำรวจเอาตัวรอด',
        descriptionEn: 'Complete every Survival mission.',
        descriptionTh: 'จบมิชชันในหมวดเอาตัวรอดครบทุกอัน',
        iconKey: 'emergency',
        target: 3,
        progress: 0,
        isUnlocked: false,
      ),
    ];

    // Fix say_hello unlockedAt for unlocked ones without date in const.
    final withDates = items.map((item) {
      if (item.achievementId == 'say_hello' && item.isUnlocked) {
        return AchievementModel(
          achievementId: item.achievementId,
          category: item.category,
          rarity: item.rarity,
          titleEn: item.titleEn,
          titleTh: item.titleTh,
          descriptionEn: item.descriptionEn,
          descriptionTh: item.descriptionTh,
          iconKey: item.iconKey,
          target: item.target,
          progress: item.progress,
          isUnlocked: true,
          unlockedAt: now.subtract(const Duration(days: 3)),
        );
      }
      return item;
    }).toList();

    final withRewards = withDates
        .map(
          (item) => AchievementModel(
            achievementId: item.achievementId,
            category: item.category,
            rarity: item.rarity,
            titleEn: item.titleEn,
            titleTh: item.titleTh,
            descriptionEn: item.descriptionEn,
            descriptionTh: item.descriptionTh,
            iconKey: item.iconKey,
            target: item.target,
            progress: item.progress,
            isUnlocked: item.isUnlocked,
            unlockedAt: item.unlockedAt,
            isClaimed: _claimedIds.contains(item.achievementId),
            claimedAt: _claimedIds.contains(item.achievementId) ? now : null,
            reward: mockRewards[item.achievementId],
          ),
        )
        .toList();

    final unlocked = withRewards.where((a) => a.isUnlocked).length;
    return AchievementsSummaryModel(
      unlockedCount: unlocked,
      totalCount: withRewards.length,
      claimableCount: withRewards.where((a) => a.isClaimable).length,
      items: withRewards,
    );
  }

  @override
  Future<AchievementClaimResult> claimReward(String achievementId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final reward = mockRewards[achievementId];
    if (reward == null) {
      throw StateError('No reward for $achievementId');
    }
    _claimedIds.add(achievementId);

    OutfitItem? outfit;
    final outfitId = reward.outfitId;
    if (outfitId != null) {
      MockOutfitRepository.ownedIds.add(outfitId);
      for (final def in MockOutfitRepository.catalog) {
        if (def.outfitId == outfitId) {
          outfit = def;
          break;
        }
      }
    }

    return AchievementClaimResultModel(
      achievementId: achievementId,
      reward: reward,
      outfit: outfit,
      balances: const RewardBalances(bananas: 3, xp: 420, seeds: 260),
    );
  }

  @override
  Future<AchievementsSummary> recordPerfectVocabDrill() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return getAchievements();
  }
}

class MockMiniGameRepository implements MiniGameRepository {
  static final Set<String> _claimed = <String>{};

  @override
  Future<MiniGameRewardResult> complete(
    String gameId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (_claimed.contains(gameId)) {
      return const MiniGameRewardResult(
        xpEarned: 0,
        seedsEarned: 0,
        alreadyClaimed: true,
      );
    }
    _claimed.add(gameId);
    return const MiniGameRewardResult(
      xpEarned: 20,
      seedsEarned: 10,
      alreadyClaimed: false,
    );
  }

  @override
  Future<StreakActivity?> recordStreakActivity() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return null;
  }

  @override
  Future<void> startEmojiSpeakPack(String poolId, {bool fromHub = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
  }

  @override
  Future<void> startNewWordsPack(String poolId) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
  }

  @override
  Future<void> startListenUpPack(String poolId) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
  }

  @override
  Future<void> recordEmojiSpeakPlay(String poolId) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }

  @override
  Future<void> startWordCardsPack(String poolId, {bool fromHub = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
  }

  @override
  Future<void> recordWordCardsPlay(String poolId) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }

  @override
  Future<List<EmojiSpeakItem>> fetchEmojiSpeakDeal(String poolId) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    return EmojiSpeakPools.deal(poolId);
  }

  @override
  Future<String?> evaluateDescribeItUtterance({
    required String transcript,
    required String targetEn,
    String? promptTh,
    String? acceptedEn,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    return 'retry';
  }

  @override
  Future<String?> evaluateSpeakChallengeUtterance({
    required String transcript,
    required String targetEn,
    String? promptTh,
    String? promptEn,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));

    final tier = evaluateSpeakChallengeAnswer(
      transcript,
      targetEn,
      promptTh: promptTh,
      promptEn: promptEn,
    );
    if (tier.passes) {
      return switch (tier) {
        SpeakChallengeAnswerTier.perfect => 'perfect',
        SpeakChallengeAnswerTier.alsoCorrect => 'also_correct',
        SpeakChallengeAnswerTier.closeEnough => 'close_enough',
        SpeakChallengeAnswerTier.retry => null,
      };
    }

    // Mock AI: a few extra lenient ordering variants.
    final t = transcript.toLowerCase();
    if (t.contains('cake') &&
        (t.contains('get') ||
            t.contains('have') ||
            t.contains('like') ||
            t.contains('please'))) {
      return 'also_correct';
    }
    return 'retry';
  }

  @override
  Future<String?> evaluateStoryBuilderUtterance({
    required String transcript,
    required String emojiSet,
    required String targetEn,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));

    final tier = evaluateStoryBuilderAnswer(transcript, emojiSet, targetEn);
    if (tier.passes) {
      return switch (tier) {
        StoryBuilderAnswerTier.perfect => 'perfect',
        StoryBuilderAnswerTier.alsoCorrect => 'also_correct',
        StoryBuilderAnswerTier.closeEnough => 'close_enough',
        StoryBuilderAnswerTier.retry => null,
      };
    }
    return 'retry';
  }

  @override
  Future<void> submitEmojiSpeakEndlessScore({
    required int score,
    String? avatarId,
    bool syncOnly = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }

  @override
  Future<EmojiSpeakEndlessWeeklyLeaderboard>
      fetchEmojiSpeakEndlessWeeklyLeaderboard() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return const EmojiSpeakEndlessWeeklyLeaderboard(
      weekKey: 'all',
      resetsIn: '',
      top: [
        EmojiSpeakEndlessLeaderboardEntry(
          rank: 1,
          name: 'Bogey',
          score: 127,
          avatarId: 'bogy',
        ),
        EmojiSpeakEndlessLeaderboardEntry(
          rank: 2,
          name: 'Minnie',
          score: 114,
          avatarId: 'nana',
        ),
        EmojiSpeakEndlessLeaderboardEntry(
          rank: 3,
          name: 'John',
          score: 98,
          avatarId: 'kenji',
        ),
        EmojiSpeakEndlessLeaderboardEntry(
          rank: 4,
          name: 'Sky',
          score: 86,
          avatarId: 'sky',
        ),
        EmojiSpeakEndlessLeaderboardEntry(
          rank: 5,
          name: 'Ray',
          score: 72,
          avatarId: 'ray',
        ),
      ],
      me: EmojiSpeakEndlessLeaderboardEntry(
        rank: 18,
        name: 'You',
        score: 42,
        isYou: true,
      ),
    );
  }

  @override
  Future<LessonRecentLearners> getRecentLearners(String gameId) async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
    return const LessonRecentLearners(
      total: 9,
      avatarIds: ['bogy', 'nana', 'kenji', 'sky', 'ray'],
    );
  }
}

class MockDailySpeakRepository implements DailySpeakRepository {
  static bool _claimedToday = false;

  static void resetClaimedForDebug() {
    _claimedToday = false;
  }

  MockDailySpeakRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _fallbackPool = <DailySpeakSentence>[
    DailySpeakSentence(
      dayNumber: 7,
      id: 'nothing_impossible',
      category: 'Courage & Challenges',
      en: "Nothing is impossible if you're willing to try.",
      reading: 'นะ-ธิง อิซ อิม-พอส-ซิ-เบิล อิฟ ยูว์ อาร์ วิล-ลิง ทู ทราย',
      th: 'ไม่มีอะไรเป็นไปไม่ได้ถ้าคุณพร้อมที่จะลอง',
      useWhen: 'ใช้เตือนตัวเองว่าแค่เริ่มลงมือก็เปิดโอกาสใหม่ ๆ ได้',
    ),
    DailySpeakSentence(
      dayNumber: 8,
      id: 'not_afraid_mistakes',
      category: 'Courage & Challenges',
      en: "I'm not afraid to make mistakes.",
      reading: 'ไอม์ น็อท อะ-เฟรย์ด ทู เมค มิส-เทคส์',
      th: 'ฉันไม่กลัวที่จะทำผิด',
      useWhen:
          'ความผิดพลาดเป็นส่วนหนึ่งของการเรียนรู้ ไม่ใช่สิ่งที่ต้องหลีกเลี่ยง',
    ),
    DailySpeakSentence(
      dayNumber: 12,
      id: 'hardest_step',
      category: 'Courage & Challenges',
      en: 'Sometimes, the hardest step is simply getting started.',
      reading:
          'ซัม-ไทม์ส เดอะ ฮาร์ด-ดิสท์ สเต็ป อิซ ซิม-พลี่ เก็ท-ติ้ง สตาร์ท-ทิด',
      th: 'บางครั้งขั้นตอนที่ยากที่สุดคือการเริ่มต้น',
      useWhen: 'เหมาะกับวันที่รู้ว่าต้องทำอะไร แต่ยังลังเลที่จะเริ่ม',
    ),
  ];

  @override
  Future<DailySpeakToday> fetchToday() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final count = _prefs.getInt(AppConstants.dailySpeakCountKey) ?? 0;
    final day = (count % 30) + 1;
    final fallbackDay = day < 7 ? day + 6 : (day > 30 ? 7 : day);
    final sentence = _fallbackPool.firstWhere(
      (s) => s.dayNumber == fallbackDay,
      orElse: () => _fallbackPool.first,
    );
    return DailySpeakToday(
      sentence: sentence,
      dayNumber: day,
      dailySpeakCount: count,
    );
  }

  @override
  Future<DailySpeakRewardResult> complete() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final previousCount = _prefs.getInt(AppConstants.dailySpeakCountKey) ?? 0;
    if (_claimedToday) {
      return DailySpeakRewardResult(
        alreadyClaimed: true,
        rewards: SessionRewardSummary(
          xpEarned: 0,
          seedsEarned: 0,
          ratingLabel: 'Speak Today',
          streakDays: 1,
          previousStreakDays: 1,
          balances: const RewardBalances(bananas: 2, xp: 100, seeds: 50),
          isDailyMission: false,
        ),
      );
    }
    _claimedToday = true;
    final nextCount = previousCount + 1;
    await _prefs.setInt(AppConstants.dailySpeakCountKey, nextCount);
    return DailySpeakRewardResult(
      alreadyClaimed: false,
      rewards: SessionRewardSummary(
        xpEarned: 10,
        seedsEarned: 1,
        ratingLabel: 'Speak Today',
        streakDays: 2,
        previousStreakDays: 1,
        balances: const RewardBalances(bananas: 2, xp: 110, seeds: 51),
        isDailyMission: false,
      ),
    );
  }

  @override
  Future<String> fetchFeedback({
    required Map<String, dynamic> diagnosis,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 280));
    final reviewCase = diagnosis['reviewCase'] as String? ?? '';

    if (reviewCase == 'great') {
      return 'ดีมากครับ! ประโยคนี้พูดได้ชัดเจนเลย';
    }
    if (reviewCase == 'rough') {
      return 'ไม่เป็นไรครับ ค่อย ๆ พูดไปทีละส่วนก็ได้';
    }
    return 'ใกล้แล้วครับ ลองพูดอีกครั้งให้ครบประโยคนะ';
  }
}

final Set<String> _claimedIds = <String>{};

const Map<String, AchievementReward> mockRewards = {
  'first_hello': AchievementReward(seeds: 20, bananas: 0),
  'first_lesson': AchievementReward(seeds: 20, bananas: 0),
  'first_mission': AchievementReward(seeds: 0, bananas: 1),
  'beginner': AchievementReward(
    seeds: 100,
    bananas: 0,
    outfitId: 'banana_cap',
    outfitNameEn: 'Banana Cap',
    outfitNameTh: 'หมวกกล้วย',
    outfitIconKey: 'banana_cap',
  ),
  'study_time': AchievementReward(seeds: 30, bananas: 0),
  'bookworm': AchievementReward(seeds: 50, bananas: 0),
  'scholar': AchievementReward(seeds: 100, bananas: 0),
  'banana_graduate': AchievementReward(
    seeds: 0,
    bananas: 0,
    outfitId: 'graduation_cap',
    outfitNameEn: 'Graduation Cap',
    outfitNameTh: 'หมวกบัณฑิต',
    outfitIconKey: 'graduation_cap',
  ),
  'say_hello': AchievementReward(seeds: 20, bananas: 0),
  'talkative': AchievementReward(seeds: 50, bananas: 0),
  'smooth_speaker': AchievementReward(seeds: 100, bananas: 0),
  'conversation_master': AchievementReward(
    seeds: 0,
    bananas: 0,
    outfitId: 'headphones',
    outfitNameEn: 'Headphones',
    outfitNameTh: 'หูฟัง',
    outfitIconKey: 'headphones',
  ),
  'streak_3': AchievementReward(seeds: 0, bananas: 2),
  'streak_7': AchievementReward(seeds: 100, bananas: 3),
  'streak_14': AchievementReward(seeds: 200, bananas: 4),
  'streak_30': AchievementReward(
    seeds: 400,
    bananas: 5,
    outfitId: 'flame_jacket',
    outfitNameEn: 'Flame Jacket',
    outfitNameTh: 'แจ็คเก็ตเปลวไฟ',
    outfitIconKey: 'flame_jacket',
  ),
  'crystal_clear': AchievementReward(seeds: 50, bananas: 0),
  'no_hint_hero': AchievementReward(seeds: 50, bananas: 0),
  'english_only': AchievementReward(seeds: 50, bananas: 0),
  'perfect_mission': AchievementReward(seeds: 50, bananas: 0),
  'clear_voice': AchievementReward(
    seeds: 0,
    bananas: 0,
    outfitId: 'studio_microphone',
    outfitNameEn: 'Studio Microphone',
    outfitNameTh: 'ไมค์สตูดิโอ',
    outfitIconKey: 'studio_microphone',
  ),
  'perfect_drill': AchievementReward(seeds: 50, bananas: 0),
  'daily_life_explorer': AchievementReward(seeds: 50, bananas: 0),
  'travel_explorer': AchievementReward(seeds: 50, bananas: 0),
  'work_career_explorer': AchievementReward(seeds: 50, bananas: 0),
  'social_explorer': AchievementReward(seeds: 50, bananas: 0),
  'survival_explorer': AchievementReward(seeds: 50, bananas: 0),
};

class MockOutfitRepository implements OutfitRepository {
  static final Set<String> ownedIds = <String>{'banana_cap'};

  static const List<OutfitItemModel> catalog = [
    OutfitItemModel(
      outfitId: 'banana_cap',
      slot: OutfitSlot.head,
      rarity: AchievementRarity.common,
      nameEn: 'Banana Cap',
      nameTh: 'หมวกกล้วย',
      descriptionEn: 'A cheerful cap for finishing the Basic Course.',
      descriptionTh: 'หมวกสุดสดใสจากการเรียนจบ Basic Course',
      iconKey: 'banana_cap',
      isOwned: true,
      sourceAchievementId: 'beginner',
    ),
    OutfitItemModel(
      outfitId: 'graduation_cap',
      slot: OutfitSlot.head,
      rarity: AchievementRarity.legendary,
      nameEn: 'Graduation Cap',
      nameTh: 'หมวกบัณฑิต',
      descriptionEn: 'Worn only by those who finished every lesson.',
      descriptionTh: 'สำหรับคนที่เรียนครบทุกบทเท่านั้น',
      iconKey: 'graduation_cap',
      isOwned: false,
      sourceAchievementId: 'banana_graduate',
    ),
    OutfitItemModel(
      outfitId: 'headphones',
      slot: OutfitSlot.accessory,
      rarity: AchievementRarity.legendary,
      nameEn: 'Headphones',
      nameTh: 'หูฟัง',
      descriptionEn: 'For a true conversation master.',
      descriptionTh: 'ของราชาการสนทนาตัวจริง',
      iconKey: 'headphones',
      isOwned: false,
      sourceAchievementId: 'conversation_master',
    ),
    OutfitItemModel(
      outfitId: 'flame_jacket',
      slot: OutfitSlot.body,
      rarity: AchievementRarity.legendary,
      nameEn: 'Flame Jacket',
      nameTh: 'แจ็คเก็ตเปลวไฟ',
      descriptionEn: 'Proof of a 30-day learning streak.',
      descriptionTh: 'เครื่องพิสูจน์การเรียนต่อเนื่อง 30 วัน',
      iconKey: 'flame_jacket',
      isOwned: false,
      sourceAchievementId: 'streak_30',
    ),
    OutfitItemModel(
      outfitId: 'studio_microphone',
      slot: OutfitSlot.accessory,
      rarity: AchievementRarity.epic,
      nameEn: 'Studio Microphone',
      nameTh: 'ไมค์สตูดิโอ',
      descriptionEn: 'For finishing the Pronunciation Course.',
      descriptionTh: 'สำหรับคนที่จบคอร์สออกเสียง',
      iconKey: 'studio_microphone',
      isOwned: false,
      sourceAchievementId: 'clear_voice',
    ),
  ];

  @override
  Future<OutfitCollection> getOutfits() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final items = catalog
        .map(
          (def) => OutfitItemModel(
            outfitId: def.outfitId,
            slot: def.slot,
            rarity: def.rarity,
            nameEn: def.nameEn,
            nameTh: def.nameTh,
            descriptionEn: def.descriptionEn,
            descriptionTh: def.descriptionTh,
            iconKey: def.iconKey,
            isOwned: ownedIds.contains(def.outfitId),
            sourceAchievementId: def.sourceAchievementId,
            acquiredAt: ownedIds.contains(def.outfitId)
                ? DateTime.now().subtract(const Duration(days: 2))
                : null,
          ),
        )
        .toList();
    return OutfitCollectionModel(
      ownedCount: items.where((item) => item.isOwned).length,
      totalCount: items.length,
      items: items,
    );
  }
}

class MockStatsRepository implements StatsRepository {
  @override
  Future<LearningStats> getLearningStats() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return const LearningStatsModel(
      lessonsCompleted: 28,
      sentencesSpoken: 845,
      minutesPracticed: 231,
      longestStreakDays: 12,
    );
  }
}

class MockPurchaseRepository implements PurchaseRepository {
  @override
  Future<List<BananaShopCatalogEntry>> fetchCatalog() async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    return BananaShopCatalog.fallback;
  }

  @override
  Future<void> recordStorePaid({
    required String productId,
    required String storeTransactionId,
    String? platform,
  }) async {}

  @override
  Future<PurchaseClaimResult> claimPurchase({
    required String productId,
    required String storeTransactionId,
    String? platform,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final bananas = BananaShopCatalog.fallback
            .where((pack) => pack.productId == productId)
            .map((pack) => pack.bananas)
            .firstOrNull ??
        0;
    return PurchaseClaimResult(
      bananasGranted: bananas,
      bananaBalance: bananas,
      alreadyClaimed: false,
    );
  }

  @override
  Future<SubscriptionStatus> syncSubscriptions() async =>
      SubscriptionStatus.free;

  @override
  Future<EarlyBirdReservation> reserveEarlyBird({
    required String source,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return EarlyBirdReservation(reserved: true, reservedAt: DateTime.now());
  }
}
