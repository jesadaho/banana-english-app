import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../conversation_films/conversation_film.dart';
import '../../conversation_opening/conversation_opening.dart';
import '../../../core/analytics/analytics_service.dart';
import '../../../core/analytics/lesson_session_tracker.dart';
import '../../../core/analytics/mission_session_tracker.dart';
import '../../../core/config/api_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/session_routing.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/audio_playback_service.dart';
import '../../../core/services/named_sentence_speech.dart';
import '../../../core/services/audio_recording_service.dart';
import '../../../core/services/gemini_tts_voices.dart';
import '../../../core/services/groq_stt_service.dart';
import '../../../core/stt_word_log.dart';
import '../../../core/services/mic_session_flow.dart';
import '../../../core/services/playback_clip.dart';
import '../../../core/services/tts_style_prompt.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/repositories/repositories.dart';
import '../../../domain/simulation_display.dart';
import '../../learn/domain/foundation_path.dart' show isFoundationPathContentId;
import '../../learn/domain/free_talk_options.dart';
import '../../learn/domain/lesson_briefings.dart';
import '../../learn/domain/lesson_teaching_language.dart';
import '../../emoji_speak/domain/emoji_speak_match.dart';
import '../domain/chat_character_state.dart';
import '../domain/conversation_hints.dart';
import '../domain/lesson_talking_teacher.dart';
import '../services/mouth_sync_controller.dart';
import '../domain/intro_script.dart';
import '../domain/roleplay_npc_avatars.dart';
import '../domain/speaking_turn_metrics.dart';
import '../domain/tutor_turn_category.dart';
import '../../describe_it/presentation/widgets/describe_it_prompt_card.dart';
import '../../onboarding_v2/domain/onboarding_v2_state.dart';
import '../../onboarding_v2/domain/onboarding_version.dart';
import '../../tap_mode/tap_mode.dart';

class HintsLoadResult {
  const HintsLoadResult({
    required this.hints,
    this.error,
  });

  final List<HintOption> hints;
  final String? error;

  bool get hasHints => hints.isNotEmpty;
}

const _fallbackHints = [
  HintOption(
    id: 'hint_fallback_1',
    label: 'ตอบสั้นๆ',
    sentenceEn: 'Yes, that sounds good.',
    pronunciation: 'เย็ส, แดท ซาวนด์ส กู้ด',
  ),
  HintOption(
    id: 'hint_fallback_2',
    label: 'ถามเพิ่ม',
    sentenceEn: 'Could you tell me more?',
    pronunciation: 'คูด ยู เทล มี มอร์?',
  ),
  HintOption(
    id: 'hint_fallback_3',
    label: 'ขอความช่วยเหลือ',
    sentenceEn: 'Could you help me with that?',
    pronunciation: 'คูด ยู เฮลพ์ มี วิธ แดท?',
  ),
];

/// Sentinel the API maps to a Continue tap instead of a spoken attempt.
const _tapToContinueText = '[continue]';
const _lessonSkipText = '[skip]';

/// Sentinel after local Emoji Speak finishes — must not reuse Continue, or the
/// model may re-open the Intro listen turn.
const _emojiSpeakCompleteText = '[emoji-speak-complete]';

class ChatRoomState {
  const ChatRoomState({
    this.characterState = ChatCharacterState.idle,
    this.currentTurn,
    this.showTranslation = false,
    this.thaiMixEnabled = false,
    this.isLoading = true,
    this.sessionId,
    this.session,
    this.remainingTime,
    this.hints = const [],
    this.selectedHint,
    this.lastTranscript,
    this.micNotice,
    this.error,
    this.ttsDebugMessage,
    this.introSessionComplete = false,
    this.introUserTurnCount = 0,
    this.introCaptionSegment = 0,
    this.introTurn2UserName,
    this.isEndingSession = false,
    this.simulationConfig,
    this.simulationCurrentTurn = 0,
    this.maxTurns = 0,
    this.progressTurn,
    this.progressMax,
    this.progressScores,
    this.placementResult,
    this.placementDebug,
    this.checkpointStates = const {},
    this.simulationSessionComplete = false,
    this.isClosingTurn = false,
    this.expectsUserSpeech = true,
    this.expectedSpeech,
    this.lessonAnswerRevealed = false,
    this.canSkipTurn = false,
    this.emojiSpeak,
    this.emojiSpeakRevealed = false,
    this.emojiSpeakFailCount = 0,
    this.emojiSpeakNeedsRetry = false,
    this.emojiSpeakSet,
    this.emojiSpeakSetIndex = 0,
    this.emojiSpeakLocalActive = false,
    this.pendingEmojiSpeakSetStart = false,
    this.emojiSpeakSetConsumed = false,
    this.emojiChoice,
    this.selectedEmojiChoiceIndex,
    this.guidedSpeaking,
    this.roleplayIntro,
    this.roleplayNpc,
    this.roleplayProgressExtraTurns = 0,
    this.conversationHistory = const [],
    this.grammarTip,
    this.isFetchingReport = false,
    this.reportNavigationSessionId,
    this.initStartedAt,
    this.initDebugPhase = 'starting',
    this.initDebugLog = const [],
    this.scenarioConfig,
    this.turnVisual,
  });

  final ChatCharacterState characterState;
  final ChatTurn? currentTurn;
  final bool showTranslation;
  final bool thaiMixEnabled;
  final bool isLoading;
  final String? sessionId;
  final ConversationSession? session;
  final Duration? remainingTime;
  final List<HintOption> hints;
  final HintOption? selectedHint;
  final String? lastTranscript;

  /// Soft mic feedback (e.g. no speech heard) shown under the mic, not as an error.
  final String? micNotice;
  final String? error;
  final String? ttsDebugMessage;
  final bool introSessionComplete;
  final int introUserTurnCount;
  final int introCaptionSegment;
  final String? introTurn2UserName;
  final bool isEndingSession;
  final SimulationConfig? simulationConfig;
  final int simulationCurrentTurn;
  final int maxTurns;

  /// Core Flow progress step from API (lessons with [progressMax]).
  final int? progressTurn;

  /// Designed Core Flow beat count for the teaching progress bar.
  final int? progressMax;

  /// Placement 20-question scores (null / 0 / 1 / 2).
  final List<int?>? progressScores;

  /// Closing Teacher Bee placement payload.
  final Map<String, dynamic>? placementResult;

  /// Latest placement item debug line.
  final Map<String, dynamic>? placementDebug;

  final Map<String, bool> checkpointStates;
  final bool simulationSessionComplete;

  /// True while the closing lesson turn is being spoken, so the learner can
  /// skip ahead instead of waiting for the audio to finish.
  final bool isClosingTurn;

  /// False when the tutor asked the learner to listen rather than speak —
  /// the mic is swapped for a tap-to-continue button.
  final bool expectsUserSpeech;

  /// Exact English the learner should say this turn (from API).
  /// Used to bias Whisper on พูดตาม / pattern turns (word or short phrase).
  final String? expectedSpeech;

  /// True after the learner tapped คิดคำไม่ออก and the target English is shown.
  final bool lessonAnswerRevealed;

  /// Repeat-after-me lesson turn: show Skip next to the mic.
  final bool canSkipTurn;

  /// In-chat Emoji Speak card for the current tutor turn.
  final EmojiSpeakPrompt? emojiSpeak;

  /// True after the learner tapped ขอเฉลย on an Emoji Speak turn.
  final bool emojiSpeakRevealed;

  /// Local miss count for the current in-chat Emoji Speak word.
  final int emojiSpeakFailCount;

  /// Show "try again" on the puzzle card after a local miss.
  final bool emojiSpeakNeedsRetry;

  /// Full batch from API — progressed locally without per-word network calls.
  final List<EmojiSpeakPrompt>? emojiSpeakSet;

  /// 0-based index into [emojiSpeakSet].
  final int emojiSpeakSetIndex;

  /// True while the learner is inside a local emojiSpeakSet session.
  final bool emojiSpeakLocalActive;

  /// Intro delivered a set; start local puzzles after TTS finishes.
  final bool pendingEmojiSpeakSetStart;

  /// True after this session already ran (or finished) an emojiSpeakSet once.
  final bool emojiSpeakSetConsumed;

  /// Visual emoji scaffolds for the current speak turn.
  final EmojiChoicePrompt? emojiChoice;

  /// Selected option index for STT bias (tap highlight).
  final int? selectedEmojiChoiceIndex;

  /// Guided Speaking card (stem + single emoji).
  final GuidedSpeakingPrompt? guidedSpeaking;

  /// Roleplay Intro card (listen-only).
  final RoleplayIntroPrompt? roleplayIntro;

  /// Active roleplay NPC chrome (persists across staff turns).
  final RoleplayNpcPrompt? roleplayNpc;

  /// Extra API turns inside an active roleplay beyond the first — so the
  /// teaching progress bar can count the whole roleplay as one step.
  final int roleplayProgressExtraTurns;

  /// In-session transcript for the history sheet (AI + learner turns).
  final List<ChatTurn> conversationHistory;

  final String? grammarTip;
  final bool isFetchingReport;

  /// Set when Free Talk is fully ended on the server — UI navigates to report.
  final String? reportNavigationSessionId;

  /// Debug-only session open diagnostics (populated in kDebugMode).
  final DateTime? initStartedAt;
  final String initDebugPhase;
  final List<String> initDebugLog;

  final InteractiveScenarioConfig? scenarioConfig;
  final TurnVisualCue? turnVisual;

  bool get isSessionExpired =>
      remainingTime != null && remainingTime! <= Duration.zero;

  bool get isSimulation => simulationConfig != null;

  int get completedCheckpointCount =>
      checkpointStates.values.where((done) => done).length;

  /// Canonical English to show when the learner taps คิดคำไม่ออก.
  String? get revealableLessonAnswer {
    if (!expectsUserSpeech) return null;

    final emoji = emojiSpeak?.answer.trim();
    if (emoji != null && emoji.isNotEmpty) return emoji;

    final guided = guidedSpeaking;
    if (guided != null) {
      if (guided.hasMultipleOptions) {
        final selected = selectedEmojiChoiceIndex;
        if (selected != null &&
            selected >= 0 &&
            selected < guided.options.length) {
          final speak = guided.options[selected].speak.trim();
          if (speak.isNotEmpty) return speak;
        }
      } else {
        final speak = guided.speak.trim();
        if (speak.isNotEmpty) return speak;
      }
    }

    final choice = emojiChoice;
    if (choice != null) {
      final selected = selectedEmojiChoiceIndex;
      if (selected != null &&
          selected >= 0 &&
          selected < choice.options.length) {
        final speak = choice.options[selected].speak.trim();
        if (speak.isNotEmpty) return speak;
      }
    }

    final expected = expectedSpeech?.trim();
    if (expected != null && expected.isNotEmpty) return expected;
    return null;
  }

  ChatRoomState copyWith({
    ChatCharacterState? characterState,
    ChatTurn? currentTurn,
    bool? showTranslation,
    bool? thaiMixEnabled,
    bool? isLoading,
    String? sessionId,
    ConversationSession? session,
    Duration? remainingTime,
    List<HintOption>? hints,
    HintOption? selectedHint,
    String? lastTranscript,
    String? micNotice,
    String? error,
    String? ttsDebugMessage,
    bool? introSessionComplete,
    int? introUserTurnCount,
    int? introCaptionSegment,
    String? introTurn2UserName,
    bool? isEndingSession,
    SimulationConfig? simulationConfig,
    int? simulationCurrentTurn,
    int? maxTurns,
    int? progressTurn,
    int? progressMax,
    List<int?>? progressScores,
    Map<String, dynamic>? placementResult,
    Map<String, dynamic>? placementDebug,
    Map<String, bool>? checkpointStates,
    bool? simulationSessionComplete,
    bool? isClosingTurn,
    bool? expectsUserSpeech,
    String? expectedSpeech,
    bool? lessonAnswerRevealed,
    bool? canSkipTurn,
    EmojiSpeakPrompt? emojiSpeak,
    bool? emojiSpeakRevealed,
    int? emojiSpeakFailCount,
    bool? emojiSpeakNeedsRetry,
    List<EmojiSpeakPrompt>? emojiSpeakSet,
    int? emojiSpeakSetIndex,
    bool? emojiSpeakLocalActive,
    bool? pendingEmojiSpeakSetStart,
    bool? emojiSpeakSetConsumed,
    EmojiChoicePrompt? emojiChoice,
    int? selectedEmojiChoiceIndex,
    GuidedSpeakingPrompt? guidedSpeaking,
    RoleplayIntroPrompt? roleplayIntro,
    RoleplayNpcPrompt? roleplayNpc,
    int? roleplayProgressExtraTurns,
    List<ChatTurn>? conversationHistory,
    String? grammarTip,
    bool? isFetchingReport,
    String? reportNavigationSessionId,
    DateTime? initStartedAt,
    String? initDebugPhase,
    List<String>? initDebugLog,
    InteractiveScenarioConfig? scenarioConfig,
    TurnVisualCue? turnVisual,
    bool clearTurnVisual = false,
    bool clearIntroTurn2UserName = false,
    bool clearSelectedHint = false,
    bool clearError = false,
    bool clearLastTranscript = false,
    bool clearMicNotice = false,
    bool clearTtsDebugMessage = false,
    bool clearGrammarTip = false,
    bool clearExpectedSpeech = false,
    bool clearEmojiSpeak = false,
    bool clearEmojiSpeakSet = false,
    bool clearEmojiChoice = false,
    bool clearSelectedEmojiChoice = false,
    bool clearGuidedSpeaking = false,
    bool clearRoleplayIntro = false,
    bool clearRoleplayNpc = false,
    bool clearHints = false,
    bool clearReportNavigation = false,
  }) {
    return ChatRoomState(
      characterState: characterState ?? this.characterState,
      currentTurn: currentTurn ?? this.currentTurn,
      showTranslation: showTranslation ?? this.showTranslation,
      thaiMixEnabled: thaiMixEnabled ?? this.thaiMixEnabled,
      isLoading: isLoading ?? this.isLoading,
      sessionId: sessionId ?? this.sessionId,
      session: session ?? this.session,
      remainingTime: remainingTime ?? this.remainingTime,
      hints: clearHints ? const [] : (hints ?? this.hints),
      selectedHint:
          clearSelectedHint ? null : (selectedHint ?? this.selectedHint),
      lastTranscript:
          clearLastTranscript ? null : (lastTranscript ?? this.lastTranscript),
      micNotice: clearMicNotice ? null : (micNotice ?? this.micNotice),
      error: clearError ? null : (error ?? this.error),
      ttsDebugMessage: clearTtsDebugMessage
          ? null
          : (ttsDebugMessage ?? this.ttsDebugMessage),
      introSessionComplete: introSessionComplete ?? this.introSessionComplete,
      introUserTurnCount: introUserTurnCount ?? this.introUserTurnCount,
      introCaptionSegment: introCaptionSegment ?? this.introCaptionSegment,
      introTurn2UserName: clearIntroTurn2UserName
          ? null
          : (introTurn2UserName ?? this.introTurn2UserName),
      isEndingSession: isEndingSession ?? this.isEndingSession,
      simulationConfig: simulationConfig ?? this.simulationConfig,
      simulationCurrentTurn:
          simulationCurrentTurn ?? this.simulationCurrentTurn,
      maxTurns: maxTurns ?? this.maxTurns,
      progressTurn: progressTurn ?? this.progressTurn,
      progressMax: progressMax ?? this.progressMax,
      progressScores: progressScores ?? this.progressScores,
      placementResult: placementResult ?? this.placementResult,
      placementDebug: placementDebug ?? this.placementDebug,
      checkpointStates: checkpointStates ?? this.checkpointStates,
      simulationSessionComplete:
          simulationSessionComplete ?? this.simulationSessionComplete,
      isClosingTurn: isClosingTurn ?? this.isClosingTurn,
      expectsUserSpeech: expectsUserSpeech ?? this.expectsUserSpeech,
      expectedSpeech:
          clearExpectedSpeech ? null : (expectedSpeech ?? this.expectedSpeech),
      lessonAnswerRevealed: lessonAnswerRevealed ?? this.lessonAnswerRevealed,
      canSkipTurn: canSkipTurn ?? this.canSkipTurn,
      emojiSpeak: clearEmojiSpeak ? null : (emojiSpeak ?? this.emojiSpeak),
      emojiSpeakRevealed: emojiSpeakRevealed ?? this.emojiSpeakRevealed,
      emojiSpeakFailCount: emojiSpeakFailCount ?? this.emojiSpeakFailCount,
      emojiSpeakNeedsRetry: emojiSpeakNeedsRetry ?? this.emojiSpeakNeedsRetry,
      emojiSpeakSet:
          clearEmojiSpeakSet ? null : (emojiSpeakSet ?? this.emojiSpeakSet),
      emojiSpeakSetIndex: emojiSpeakSetIndex ?? this.emojiSpeakSetIndex,
      emojiSpeakLocalActive:
          emojiSpeakLocalActive ?? this.emojiSpeakLocalActive,
      pendingEmojiSpeakSetStart:
          pendingEmojiSpeakSetStart ?? this.pendingEmojiSpeakSetStart,
      emojiSpeakSetConsumed:
          emojiSpeakSetConsumed ?? this.emojiSpeakSetConsumed,
      emojiChoice: clearEmojiChoice ? null : (emojiChoice ?? this.emojiChoice),
      selectedEmojiChoiceIndex: clearSelectedEmojiChoice
          ? null
          : (selectedEmojiChoiceIndex ?? this.selectedEmojiChoiceIndex),
      guidedSpeaking:
          clearGuidedSpeaking ? null : (guidedSpeaking ?? this.guidedSpeaking),
      roleplayIntro:
          clearRoleplayIntro ? null : (roleplayIntro ?? this.roleplayIntro),
      roleplayNpc: clearRoleplayNpc ? null : (roleplayNpc ?? this.roleplayNpc),
      roleplayProgressExtraTurns:
          roleplayProgressExtraTurns ?? this.roleplayProgressExtraTurns,
      conversationHistory: conversationHistory ?? this.conversationHistory,
      grammarTip: clearGrammarTip ? null : (grammarTip ?? this.grammarTip),
      isFetchingReport: isFetchingReport ?? this.isFetchingReport,
      reportNavigationSessionId: clearReportNavigation
          ? null
          : (reportNavigationSessionId ?? this.reportNavigationSessionId),
      initStartedAt: initStartedAt ?? this.initStartedAt,
      initDebugPhase: initDebugPhase ?? this.initDebugPhase,
      initDebugLog: initDebugLog ?? this.initDebugLog,
      scenarioConfig: scenarioConfig ?? this.scenarioConfig,
      turnVisual: clearTurnVisual ? null : (turnVisual ?? this.turnVisual),
    );
  }
}

class ChatRoomNotifier extends StateNotifier<ChatRoomState> {
  ChatRoomNotifier(this._ref, this.topicId)
      : super(ChatRoomState(
          showTranslation: _initialShowTranslation(topicId, _ref),
        )) {
    _setupTeacherLipSync();
  }

  /// Starts (or restarts) a chat when [ChatRoomScreen] mounts with a new
  /// [launchKey] query param — avoids reusing stale session/TTS state.
  Future<void> startSession(
    String launchKey, {
    String? placementEntrySource,
  }) async {
    if (_startedLaunchKey == launchKey) return;
    _startedLaunchKey = launchKey;
    _placementEntrySource = placementEntrySource;
    _completingSession = false;
    _freeTalkOutcomeLogged = false;
    _chatBgmAllowed = true;
    _sessionTimer?.cancel();
    final stopping = _playbackService.stop(resetCloudTtsFallback: true);
    // A session already loaded opens the room at once; only its first line
    // waits for the old sound to stop.
    if (_ref.read(conversationPrefetchProvider).isReady(
          _simulationId ?? _scenarioId ?? '',
        )) {
      _soundStopping = stopping;
    } else {
      await stopping;
    }
    if (_disposed) return;
    state = ChatRoomState(
      showTranslation: _initialShowTranslation(topicId, _ref),
      isLoading: true,
    );
    await _init();
  }

  Future<void>? _soundStopping;

  Future<void> _oldSoundStopped() async {
    final stopping = _soundStopping;
    _soundStopping = null;
    await stopping;
  }

  /// Async TTS / timers may fire after [dispose]; ignore late state writes.
  @override
  set state(ChatRoomState value) {
    if (_disposed) return;
    super.state = value;
  }

  static bool _initialShowTranslation(String topicId, Ref ref) {
    // Free Talk / Final Interview: subtitles always start off (ignore SharedPreferences).
    if (topicId == AppConstants.freeTalkTopicId || isScenarioChatKey(topicId)) {
      return false;
    }
    // Lessons in Thai teaching mode: textEn is already Thai — hide subtitle.
    // English teaching mode: follow the global Thai Subtitle setting.
    if (isLessonChatKey(topicId)) {
      final lessonId = lessonIdFromChatKey(topicId);
      final foundationA1 =
          lessonId != null && isFoundationPathContentId(lessonId);
      final englishTeaching = !foundationA1 &&
          ref.read(lessonTeachingLanguageProvider) ==
              LessonTeachingLanguage.english;
      if (!englishTeaching) return false;
    }
    return ref
            .read(sharedPreferencesProvider)
            .getBool(AppConstants.subtitleEnabledKey) ??
        !IntroScript.isIntroTopic(topicId);
  }

  final Ref _ref;
  final String topicId;
  bool _disposed = false;
  /// Cleared on leave/end so late TTS `onComplete` cannot restart classroom BGM.
  bool _chatBgmAllowed = true;
  bool _completingSession = false;
  String? _startedLaunchKey;
  String? _placementEntrySource;
  Timer? _sessionTimer;
  Timer? _introTurn1TimeoutTimer;
  Timer? _introTurn2TimeoutTimer;
  Timer? _introCompleteTimer;
  Timer? _simulationCompleteFallbackTimer;
  bool _closingPlaybackStarted = false;
  Timer? _turnThinkingTimeoutTimer;
  static const _turnThinkingTimeout = Duration(seconds: 48);
  ProviderSubscription<MouthSyncController>? _mouthSyncKeepAlive;
  int get _introUserTurnCount => state.introUserTurnCount;

  void _setIntroUserTurnCount(int count) {
    state = state.copyWith(introUserTurnCount: count);
  }

  bool _simulationTaskComplete = false;
  IntroTurn3Case? _lastIntroTurn3Case;
  AudioPlaybackPhase? _lastPlaybackPhase;
  final SpeakingMetricsCollector _speakingMetrics = SpeakingMetricsCollector();
  final List<String> _lessonAssessmentTiers = [];
  MicSessionFlow? _micSession;

  /// Free Talk launch meta for analytics (survives pending options clear).
  String? _freeTalkLanguageLevel;
  int? _freeTalkDurationMinutes;
  int? _freeTalkBananaCost;
  bool _freeTalkOutcomeLogged = false;

  /// Interactive scenario analytics counters (session-scoped).
  int _scenarioAttempts = 0;
  int _scenarioHintsUsed = 0;

  /// Mic release → AI TTS start (Firebase Analytics).
  DateTime? _aiSpeakLatencyStartedAt;
  DateTime? _aiSpeakLatencySttFinishedAt;
  String? _aiSpeakLatencySessionType;

  static const _introResponseTimeout = Duration(minutes: 5);
  static const _introResultNavigateDelay = Duration(milliseconds: 1200);

  GroqSttService get _sttService => _ref.read(groqSttServiceProvider);

  MicSessionFlow get _micFlow => _micSession ??= MicSessionFlow(
        recorder: _ref.read(audioRecordingServiceProvider),
        stt: _sttService,
        playback: _playbackService,
      );

  AudioPlaybackService get _playbackService =>
      _ref.read(audioPlaybackServiceProvider);

  SessionRepository get _sessionRepo => _ref.read(sessionRepositoryProvider);
  ChatRepository get _chatRepo => _ref.read(chatRepositoryProvider);

  /// Local retries before auto-reveal on in-chat Emoji Speak (same as mini-game).
  static const _emojiSpeakMaxFails = 2;

  bool get _isSimulation => isSimulationChatKey(topicId);

  bool get _isScenario => isScenarioChatKey(topicId);

  bool get _isLesson => isLessonChatKey(topicId);

  bool get _isPlacement =>
      _scenarioId == OnboardingV2Routes.placementScenarioId;

  bool get _isStructuredExchange => _isSimulation || _isLesson || _isScenario;

  /// English teaching avatar/voice — Foundation A1 always stays Teacher B.
  bool get _isEnglishTeaching {
    if (!_isLesson) return false;
    final lessonId = _lessonId;
    if (lessonId != null && isFoundationPathContentId(lessonId)) return false;
    return _ref.read(lessonTeachingLanguageProvider) ==
        LessonTeachingLanguage.english;
  }

  String? get _simulationId => simulationIdFromChatKey(topicId);

  String? get _scenarioId => scenarioIdFromChatKey(topicId);

  String? get _lessonId => lessonIdFromChatKey(topicId);

  bool _isRecordableHistoryText(String text) {
    final t = text.trim();
    if (t.isEmpty) return false;
    if (t == _tapToContinueText || t == _emojiSpeakCompleteText) return false;
    if (t.startsWith('[') && t.endsWith(']')) return false;
    return true;
  }

  List<ChatTurn> _historyAppending(Iterable<ChatTurn> turns) {
    final next = turns
        .where((t) => _isRecordableHistoryText(t.textEn))
        .toList(growable: false);
    if (next.isEmpty) return state.conversationHistory;
    return [...state.conversationHistory, ...next];
  }

  /// Vocabulary / phrase bias for Groq Whisper (Thai-accent English).
  /// Prefer guidedSpeaking (selected multi option or single speak), selected
  /// emojiChoice, then [expectedSpeech], then all choice speaks.
  List<String> _sttExpectedWords() {
    final guided = state.guidedSpeaking;
    if (guided != null) {
      if (guided.hasMultipleOptions) {
        final selected = state.selectedEmojiChoiceIndex;
        if (selected != null &&
            selected >= 0 &&
            selected < guided.options.length) {
          final speak = guided.options[selected].speak.trim();
          if (speak.isNotEmpty && GroqSttService.isSttBiasTarget(speak)) {
            return _sttBiasWordsForTarget(speak);
          }
        }
        final words = <String>[];
        for (final opt in guided.options) {
          final speak = opt.speak.trim();
          if (speak.isEmpty) continue;
          if (!GroqSttService.isSttBiasTarget(speak)) continue;
          for (final part in _sttBiasWordsForTarget(speak)) {
            if (!words.contains(part)) words.add(part);
          }
        }
        if (words.isNotEmpty) return words;
      } else {
        final speak = guided.speak.trim();
        if (speak.isNotEmpty && GroqSttService.isSttBiasTarget(speak)) {
          return _sttBiasWordsForTarget(speak);
        }
      }
    }

    final selected = state.selectedEmojiChoiceIndex;
    final choice = state.emojiChoice;
    if (choice != null &&
        selected != null &&
        selected >= 0 &&
        selected < choice.options.length) {
      final speak = choice.options[selected].speak.trim();
      if (speak.isNotEmpty && GroqSttService.isSttBiasTarget(speak)) {
        return _sttBiasWordsForTarget(speak);
      }
    }

    final target = state.expectedSpeech?.trim();
    if (target != null &&
        target.isNotEmpty &&
        GroqSttService.isSttBiasTarget(target)) {
      return _sttBiasWordsForTarget(target);
    }

    if (choice != null && choice.options.isNotEmpty) {
      final words = <String>[];
      for (final opt in choice.options) {
        final speak = opt.speak.trim();
        if (speak.isEmpty) continue;
        if (!GroqSttService.isSttBiasTarget(speak)) continue;
        for (final part in _sttBiasWordsForTarget(speak)) {
          if (!words.any((w) => w.toLowerCase() == part.toLowerCase())) {
            words.add(part);
          }
        }
      }
      if (words.isNotEmpty) return words;
    }

    final words = <String>[];
    final lessonId = _lessonId;
    if (lessonId != null) {
      final briefing = LessonBriefings.byId(lessonId);
      if (briefing != null) {
        words.addAll(briefing.targetPhrases);
      }
    }
    final sim = state.simulationConfig;
    if (sim != null) {
      for (final v in sim.vocabDrill) {
        words.add(v.word);
      }
    }
    return words;
  }

  List<String> _sttBiasWordsForTarget(String target) {
    final words = <String>[target];
    for (final part in target.split(RegExp(r'\s+'))) {
      final p = part.trim();
      if (p.isEmpty) continue;
      if (!words.any((w) => w.toLowerCase() == p.toLowerCase())) {
        words.add(p);
      }
    }
    return words;
  }

  String? _sttLikelyPhrase() {
    final emoji = state.emojiSpeak?.answer.trim();
    if (emoji != null &&
        emoji.isNotEmpty &&
        GroqSttService.isSttBiasTarget(emoji)) {
      return sttLikelyPhraseForEmojiSpeak(emoji);
    }
    final guidedPrompt = state.guidedSpeaking;
    if (guidedPrompt != null) {
      if (guidedPrompt.hasMultipleOptions) {
        final selected = state.selectedEmojiChoiceIndex;
        if (selected != null &&
            selected >= 0 &&
            selected < guidedPrompt.options.length) {
          final speak = guidedPrompt.options[selected].speak.trim();
          if (speak.isNotEmpty && GroqSttService.isSttBiasTarget(speak)) {
            return speak;
          }
        }
      } else {
        final guided = guidedPrompt.speak.trim();
        if (guided.isNotEmpty && GroqSttService.isSttBiasTarget(guided)) {
          return guided;
        }
      }
    }
    final selected = state.selectedEmojiChoiceIndex;
    final choice = state.emojiChoice;
    if (choice != null &&
        selected != null &&
        selected >= 0 &&
        selected < choice.options.length) {
      final speak = choice.options[selected].speak.trim();
      if (speak.isNotEmpty && GroqSttService.isSttBiasTarget(speak)) {
        return speak;
      }
    }
    final target = state.expectedSpeech?.trim();
    if (target != null &&
        target.isNotEmpty &&
        GroqSttService.isSttBiasTarget(target)) {
      return target;
    }
    return null;
  }

  /// Mini Quiz / single-hint recall: play the same success chime as Emoji Speak.
  bool _shouldPlayGuidedQuizSuccessSfx(String transcript) {
    final guided = state.guidedSpeaking;
    if (guided == null || !state.expectsUserSpeech) return false;

    final targets = <String>[];
    final expected = state.expectedSpeech?.trim() ?? '';

    if (!guided.hasMultipleOptions) {
      // Single-hint recall (Home / People / combo cards).
      if (expected.isNotEmpty) targets.add(expected);
      final speak = guided.speak.trim();
      if (speak.isNotEmpty) targets.add(speak);
    } else {
      // Multi-option quiz with short distractors (Food Emoji Quiz, Hobbies freq quiz).
      final hasShortDistractor = guided.options.any((o) {
        final words = o.speak
            .trim()
            .toLowerCase()
            .replaceAll(RegExp(r'[.!?]+$'), '')
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .length;
        return words <= 2;
      });
      if (!hasShortDistractor || expected.isEmpty) return false;
      targets.add(expected);
    }

    for (final target in targets) {
      if (matchesEmojiSpeakAnswer(transcript, target)) return true;
    }
    return false;
  }

  /// Play success chime after a lesson turn when the learner answered correctly.
  bool _shouldPlayLessonCorrectSfx({
    required TurnExchangeResponse response,
    required String transcript,
    int? prevProgressTurn,
  }) {
    if (transcript == _tapToContinueText ||
        transcript == _lessonSkipText ||
        transcript == _emojiSpeakCompleteText) {
      return false;
    }

    final tier = response.assessmentTier;
    if (tier == 'correct' || tier == 'close') return true;
    if (tier == 'incorrect') return false;
    if (_scenarioId == OnboardingV2Routes.placementScenarioId) {
      final raw = response.placementDebug?['score'];
      final score = raw is num ? raw.toInt() : int.tryParse('$raw');
      return score == 2 || score == 1;
    }

    // Legacy lessons without assessmentTier — avoid soft-advance / retry beats.
    if (_looksLikeLessonSoftAdvance(response.aiResponse)) return false;
    if (TutorTurnClassifier.looksLikeRetry(response.aiResponse)) return false;

    if (prevProgressTurn != null &&
        response.progressTurn != null &&
        response.progressTurn! > prevProgressTurn) {
      return true;
    }

    return _shouldPlayGuidedQuizSuccessSfx(transcript);
  }

  static final RegExp _lessonSoftAdvanceCue = RegExp(r'ไปต่อกันเลย\s*—');

  bool _looksLikeLessonSoftAdvance(String textEn) {
    return textEn.contains('คำตอบนี้เราพูดว่า') ||
        _lessonSoftAdvanceCue.hasMatch(textEn);
  }

  TtsMode get _ttsMode => _ref.read(ttsModeProvider);

  /// Effective TTS for this session (Remote Config / Settings — no lesson override).
  TtsMode get _playbackTtsMode => _ttsMode;

  TtsMode? get _sessionTtsOverride => null;

  String? get _ttsVoiceOverride {
    if (_isSimulation) {
      final id = _simulationId;
      if (id == null) return null;
      return SimulationBriefings.ttsVoiceFor(id);
    }
    // Lesson roleplay: NPC voice by gender — never Teacher B.
    // Intro still preloads roleplayNpc for the card fade; keep Teacher B until
    // the learner taps Start Roleplay.
    if (_isLesson &&
        RoleplayNpcAvatars.usesNpcVoice(
          roleplayIntro: state.roleplayIntro,
          roleplayNpc: state.roleplayNpc,
        )) {
      final npc = state.roleplayNpc!;
      return GeminiTtsVoices.forRoleplayNpc(
        female: RoleplayNpcAvatars.isFemale(
          name: npc.name,
          emoji: npc.emoji,
        ),
      );
    }
    if (_isScenario) {
      return _scenarioTalkingTeacher()?.ttsVoice;
    }
    if (_isEnglishTeaching) {
      return _ref.read(englishTalkingTeacherProvider).ttsVoice;
    }
    return null;
  }

  LessonTalkingTeacher? _scenarioTalkingTeacher() {
    final teacher = state.scenarioConfig?.teacher.trim().toLowerCase();
    return switch (teacher) {
      'john' => LessonTalkingTeacher.john,
      'minnie' => LessonTalkingTeacher.minnie,
      'nina' => LessonTalkingTeacher.nina,
      'banana' => LessonTalkingTeacher.banana,
      _ => LessonTalkingTeacher.john,
    };
  }

  String? get _ttsPromptOverride {
    if (_isSimulation) {
      final id = _simulationId;
      if (id == null) return null;
      final name = SimulationBriefings.speakerNameFor(id);
      if (name == 'May') return TtsStylePrompt.may;
      if (name == 'Max') return TtsStylePrompt.max;
      final base = (name == null || name.isEmpty)
          ? 'Speak naturally as a friendly person in this English practice '
              'conversation.'
          : 'Speak naturally as $name, a friendly character in this English '
              'practice conversation. Sound warm, casual, and clear.';
      return base;
    }
    if (_isScenario) {
      return _scenarioTalkingTeacher()?.ttsPrompt;
    }
    if (_isLesson &&
        RoleplayNpcAvatars.usesNpcVoice(
          roleplayIntro: state.roleplayIntro,
          roleplayNpc: state.roleplayNpc,
        )) {
      return TtsStylePrompt.roleplayNpc(state.roleplayNpc!.name);
    }
    if (_isEnglishTeaching) {
      return _ref.read(englishTalkingTeacherProvider).ttsPrompt;
    }
    return null;
  }

  /// Lesson-specific reading rules from the API, else FE/session default.
  /// Cloud TTS then falls back to Teacher B when this is null/empty.
  String? _promptForTurn(String? ttsInstruction) {
    final instruction = ttsInstruction?.trim();
    if (instruction != null && instruction.isNotEmpty) return instruction;
    return _ttsPromptOverride;
  }

  AnalyticsService get _analytics => _ref.read(analyticsServiceProvider);

  String _analyticsSessionType() {
    if (IntroScript.isIntroTopic(topicId)) return 'intro';
    if (topicId == AppConstants.freeTalkTopicId) return 'free_talk';
    if (_isLesson) return 'lesson';
    if (_isSimulation) return 'mission';
    if (_isScenario) return 'interactive_scenario';
    return 'conversation';
  }

  void _beginAiSpeakLatencyTracking() {
    _aiSpeakLatencyStartedAt = DateTime.now();
    _aiSpeakLatencySttFinishedAt = null;
    _aiSpeakLatencySessionType = _analyticsSessionType();
  }

  void _markAiSpeakLatencySttFinished() {
    if (_aiSpeakLatencyStartedAt == null) return;
    _aiSpeakLatencySttFinishedAt ??= DateTime.now();
  }

  void _clearAiSpeakLatencyTracking() {
    _aiSpeakLatencyStartedAt = null;
    _aiSpeakLatencySttFinishedAt = null;
    _aiSpeakLatencySessionType = null;
  }

  void _logAiSpeakLatencyIfPending() {
    final startedAt = _aiSpeakLatencyStartedAt;
    if (startedAt == null) return;

    final speakStartedAt = DateTime.now();
    final latencyMs = speakStartedAt.difference(startedAt).inMilliseconds;
    final sttFinishedAt = _aiSpeakLatencySttFinishedAt;
    final sttMs = sttFinishedAt?.difference(startedAt).inMilliseconds;
    final responseMs = sttFinishedAt == null
        ? null
        : speakStartedAt.difference(sttFinishedAt).inMilliseconds;

    final params = <String, Object>{
      AnalyticsParams.latencyMs: latencyMs,
      AnalyticsParams.latencySec: _latencyMsToSec(latencyMs),
      AnalyticsParams.sessionType: _aiSpeakLatencySessionType ?? 'unknown',
      AnalyticsParams.topicId: topicId,
      if (sttMs != null) ...{
        AnalyticsParams.sttMs: sttMs,
        AnalyticsParams.sttSec: _latencyMsToSec(sttMs),
      },
      if (responseMs != null) ...{
        AnalyticsParams.responseMs: responseMs,
        AnalyticsParams.responseSec: _latencyMsToSec(responseMs),
      },
      if (_isStructuredExchange)
        AnalyticsParams.turnCount: state.simulationCurrentTurn,
    };

    unawaited(_analytics.log(AnalyticsEvents.aiSpeakLatency, params));
    _clearAiSpeakLatencyTracking();
  }

  /// Rounded to 0.1s for GA4 charts (ms kept for BigQuery percentiles).
  static double _latencyMsToSec(int ms) => (ms / 100).round() / 10.0;

  MissionSessionTracker get _tracker =>
      _ref.read(missionSessionTrackerProvider);

  LessonSessionTracker get _lessonTracker =>
      _ref.read(lessonSessionTrackerProvider);

  int get lessonSpokenTurnCount => _tracker.turnCount;

  int get lessonElapsedSec {
    final lessonSec = _lessonTracker.elapsedSec;
    if (lessonSec > 0) return lessonSec;
    return _tracker.elapsedSec;
  }

  List<String> get lessonAssessmentTiers =>
      List<String>.unmodifiable(_lessonAssessmentTiers);

  int _completionPercent(ChatRoomState roomState) {
    final checkpoints = roomState.checkpointStates;
    if (checkpoints.isEmpty) return 0;
    final done = checkpoints.values.where((completed) => completed).length;
    return ((done / checkpoints.length) * 100).round();
  }

  void _logLessonTutorTurn(TurnExchangeResponse response) {
    if (!_isLesson) return;
    final lessonId = _lessonId;
    if (lessonId == null) return;

    final category = TutorTurnClassifier.classify(
      response.aiResponse,
      textTh: response.textTh,
      isLessonComplete: response.isTaskComplete,
      expectsUserSpeech: response.expectsUserSpeech,
      hasEmojiChoice: response.emojiChoice != null,
      hasGuidedSpeaking: response.guidedSpeaking != null,
    );
    final step = category.analyticsStep;
    _lastLessonStep = step;
    _lessonTutorTurns++;

    // Only count soft retries ("ลองใหม่ / try again"), not every normal
    // "พูดตาม" teaching turn — those used to inflate retry_count.
    if (category == TutorTurnCategory.repeat &&
        TutorTurnClassifier.looksLikeRetry(response.aiResponse)) {
      _lessonTracker.recordRetry();
      unawaited(
        _analytics.log(
          AnalyticsEvents.lessonRetry,
          {
            AnalyticsParams.lessonId: lessonId,
            AnalyticsParams.step: step,
          },
        ),
      );
      return;
    }

    if (category == TutorTurnCategory.explainOnly) return;

    unawaited(
      _analytics.log(
        AnalyticsEvents.lessonStepCompleted,
        {
          AnalyticsParams.lessonId: lessonId,
          AnalyticsParams.step: step,
        },
      ),
    );
  }

  /// Last tutor step and tutor turns so far, for [logLessonAbandoned].
  String? _lastLessonStep;
  int _lessonTutorTurns = 0;

  void logLessonAbandoned() {
    if (!_isLesson) return;
    final lessonId = _lessonId;
    if (lessonId == null) return;
    unawaited(
      _analytics.log(
        AnalyticsEvents.lessonAbandoned,
        {
          AnalyticsParams.lessonId: lessonId,
          AnalyticsParams.step: _lastLessonStep ?? 'none',
          AnalyticsParams.turnCount: _lessonTutorTurns,
          AnalyticsParams.durationSec: _lessonTracker.elapsedSec > 0
              ? _lessonTracker.elapsedSec
              : _tracker.elapsedSec,
          AnalyticsParams.retryCount: _lessonTracker.retryCount,
          AnalyticsParams.completion: _completionPercent(state),
        },
      ),
    );
  }

  void logLessonCompleted() {
    if (!_isLesson) return;
    final lessonId = _lessonId;
    if (lessonId == null) return;

    unawaited(
      _analytics.log(
        AnalyticsEvents.lessonCompleted,
        {
          AnalyticsParams.lessonId: lessonId,
          AnalyticsParams.durationSec: _lessonTracker.elapsedSec > 0
              ? _lessonTracker.elapsedSec
              : _tracker.elapsedSec,
          AnalyticsParams.retryCount: _lessonTracker.retryCount,
        },
      ),
    );
    _lessonTracker.reset();
  }

  void _onSessionReady({
    SimulationConfig? simulation,
    InteractiveScenarioConfig? scenario,
  }) {
    _tracker.reset();
    _speakingMetrics.reset();
    _lessonAssessmentTiers.clear();
    _tracker.recordConversationStarted();
    unawaited(_analytics.log(AnalyticsEvents.conversationStarted));

    if (simulation != null) {
      unawaited(
        _analytics.log(
          AnalyticsEvents.missionStarted,
          {
            AnalyticsParams.missionId: simulation.simulationId,
            AnalyticsParams.difficulty: simulation.difficulty,
            AnalyticsParams.bananaCost: simulation.bananaCost,
          },
        ),
      );
    }

    if (scenario != null) {
      _scenarioAttempts = 0;
      _scenarioHintsUsed = 0;
      unawaited(
        _analytics.log(
          AnalyticsEvents.scenarioStarted,
          {
            AnalyticsParams.scenarioId: scenario.id,
            AnalyticsParams.scenarioMode: scenario.mode,
          },
        ),
      );
    }

    if (_isFreeTalk) {
      unawaited(
        _analytics.log(
          AnalyticsEvents.freeTalkStarted,
          _freeTalkBaseParams(),
        ),
      );
    }
  }

  void _startChatBgmIfNeeded() {
    if (_disposed ||
        !_chatBgmAllowed ||
        (!_isFreeTalk && !_isLesson && !_isScenario)) {
      return;
    }
    if (!_ref.read(lessonBgmEnabledProvider)) return;
    final bgm = _ref.read(freeTalkBgmServiceProvider);
    if (bgm.isStarted) return;
    unawaited(() async {
      await bgm.start();
      // Leave/end can land while start() is in flight — don't keep playing.
      if (_disposed || !_chatBgmAllowed) {
        await bgm.stop();
        return;
      }
      bgm.updateForCharacterState(state.characterState);
    }());
  }

  void suppressChatBgm() {
    _chatBgmAllowed = false;
  }

  bool get _isFreeTalk => topicId == AppConstants.freeTalkTopicId;

  bool get _isFreeTalkEnglishOnly =>
      _isFreeTalk &&
      _freeTalkLanguageLevel == FreeTalkLanguageLevel.englishOnly.apiValue;

  /// Free Talk only: ask API to repair Thai-mixed STT when the level allows it.
  bool _shouldRequestThaiMixCorrection(String transcript) {
    if (!_isFreeTalk || !state.thaiMixEnabled) return false;
    return AppTheme.containsThai(transcript);
  }

  bool get _collectsSpeakingMetrics => _isSimulation || _isFreeTalk;

  bool get _usesTeacherLipSync =>
      _isFreeTalk ||
      IntroScript.isIntroTopic(topicId) ||
      _isLesson ||
      _isScenario ||
      ConversationFilm.forSimulation(_simulationId) != null;

  void _setupTeacherLipSync() {
    if (!_usesTeacherLipSync) return;
    _mouthSyncKeepAlive = _ref.listen(
      mouthSyncControllerProvider(topicId),
      (_, __) {},
    );
  }

  void _teardownTeacherLipSync() {
    if (!_usesTeacherLipSync) return;
    _mouthSyncKeepAlive?.close();
    _mouthSyncKeepAlive = null;
    _ref.read(mouthSyncControllerProvider(topicId)).onIdleScene(visible: false);
    _ref.read(mouthSyncControllerProvider(topicId)).reset();
  }

  Map<String, Object?> _freeTalkBaseParams() {
    return {
      AnalyticsParams.languageLevel:
          _freeTalkLanguageLevel ?? FreeTalkLanguageLevel.balanced.apiValue,
      AnalyticsParams.durationMinutes: _freeTalkDurationMinutes ?? 5,
      AnalyticsParams.bananaCost: _freeTalkBananaCost ??
          AppConstants.freeTalkBananaCost(_freeTalkDurationMinutes ?? 5),
    };
  }

  Map<String, Object?> _freeTalkOutcomeParams() {
    return {
      ..._freeTalkBaseParams(),
      AnalyticsParams.conversationSec: _tracker.elapsedSec,
      AnalyticsParams.turnCount: _tracker.turnCount,
    };
  }

  void _logConversationFinished() {
    _tracker.recordConversationFinished();
    unawaited(
      _analytics.log(
        AnalyticsEvents.conversationFinished,
        {
          AnalyticsParams.durationSec: _tracker.elapsedSec,
          AnalyticsParams.turnCount: _tracker.turnCount,
        },
      ),
    );
  }

  void logMissionCompleted() {
    final simulation = state.simulationConfig;
    if (simulation == null) return;

    unawaited(
      _analytics.log(
        AnalyticsEvents.missionCompleted,
        {
          AnalyticsParams.missionId: simulation.simulationId,
          AnalyticsParams.difficulty: simulation.difficulty,
          AnalyticsParams.bananaCost: simulation.bananaCost,
          AnalyticsParams.conversationSec: _tracker.elapsedSec,
          AnalyticsParams.completion: _completionPercent(state),
        },
      ),
    );
  }

  void logMissionAbandoned() {
    final simulation = state.simulationConfig;
    if (simulation == null) return;

    unawaited(
      _analytics.log(
        AnalyticsEvents.missionAbandoned,
        {
          AnalyticsParams.missionId: simulation.simulationId,
          AnalyticsParams.difficulty: simulation.difficulty,
          AnalyticsParams.bananaCost: simulation.bananaCost,
          AnalyticsParams.conversationSec: _tracker.elapsedSec,
          AnalyticsParams.completion: _completionPercent(state),
        },
      ),
    );
  }

  void logScenarioCompleted() {
    final scenario = state.scenarioConfig;
    if (scenario == null) return;

    unawaited(
      _analytics.log(
        AnalyticsEvents.scenarioCompleted,
        {
          AnalyticsParams.scenarioId: scenario.id,
          AnalyticsParams.scenarioMode: scenario.mode,
          AnalyticsParams.goalsDone: state.completedCheckpointCount,
          AnalyticsParams.hintsUsed: _scenarioHintsUsed,
          AnalyticsParams.attempts: _scenarioAttempts,
          AnalyticsParams.conversationSec: _tracker.elapsedSec,
          AnalyticsParams.completion: _completionPercent(state),
        },
      ),
    );
  }

  void logScenarioAbandoned() {
    final scenario = state.scenarioConfig;
    if (scenario == null) return;

    unawaited(
      _analytics.log(
        AnalyticsEvents.scenarioAbandoned,
        {
          AnalyticsParams.scenarioId: scenario.id,
          AnalyticsParams.scenarioMode: scenario.mode,
          AnalyticsParams.goalsDone: state.completedCheckpointCount,
          AnalyticsParams.hintsUsed: _scenarioHintsUsed,
          AnalyticsParams.attempts: _scenarioAttempts,
          AnalyticsParams.conversationSec: _tracker.elapsedSec,
          AnalyticsParams.completion: _completionPercent(state),
        },
      ),
    );
  }

  String? _nextIncompleteScenarioGoalId() {
    final scenario = state.scenarioConfig;
    if (scenario == null) return null;
    for (final key in scenario.successCriteria) {
      if (state.checkpointStates[key] != true) return key;
    }
    return scenario.successCriteria.isEmpty
        ? null
        : scenario.successCriteria.last;
  }

  void _logScenarioGoalCompletions(
    Map<String, bool> before,
    Map<String, bool> after,
  ) {
    final scenarioId = state.scenarioConfig?.id;
    if (scenarioId == null) return;
    for (final entry in after.entries) {
      if (entry.value != true) continue;
      if (before[entry.key] == true) continue;
      unawaited(
        _analytics.log(
          AnalyticsEvents.scenarioGoalCompleted,
          {
            AnalyticsParams.scenarioId: scenarioId,
            AnalyticsParams.goalId: entry.key,
          },
        ),
      );
    }
  }

  void returnToTeacherVisual() {
    state = state.copyWith(clearTurnVisual: true);
  }

  void logFreeTalkCompleted() {
    if (!_isFreeTalk || _freeTalkOutcomeLogged) return;
    _freeTalkOutcomeLogged = true;
    unawaited(
      _analytics.log(
        AnalyticsEvents.freeTalkCompleted,
        _freeTalkOutcomeParams(),
      ),
    );
  }

  void logFreeTalkAbandoned() {
    if (!_isFreeTalk || _freeTalkOutcomeLogged) return;
    _freeTalkOutcomeLogged = true;
    unawaited(
      _analytics.log(
        AnalyticsEvents.freeTalkAbandoned,
        _freeTalkOutcomeParams(),
      ),
    );
  }

  Future<void> _init() async {
    _debugInit(
      'route',
      'topicId=$topicId api=${ApiConfig.baseUrl} mock=${_ref.read(useMockProvider)}',
    );

    if (IntroScript.isIntroTopic(topicId)) {
      _debugInit('branch', 'intro (local script)');
      _startIntroSession();
      return;
    }

    if (_isSimulation) {
      _debugInit('branch', 'simulation id=${_simulationId}');
      await _initSimulationSession();
      return;
    }

    if (_isScenario) {
      _debugInit('branch', 'interactive_scenario id=${_scenarioId}');
      await _initInteractiveScenarioSession();
      return;
    }

    if (_isLesson) {
      _debugInit('branch', 'training lessonId=${_lessonId}');
      await _initTrainingSession();
      return;
    }

    try {
      _debugInit('api', 'POST /sessions topicId=$topicId');
      final freeTalkOptions = topicId == AppConstants.freeTalkTopicId
          ? _ref.read(pendingFreeTalkOptionsProvider)
          : null;
      if (freeTalkOptions != null) {
        _freeTalkLanguageLevel = freeTalkOptions.languageLevelApiValue;
        _freeTalkDurationMinutes = freeTalkOptions.durationMinutes;
        _freeTalkBananaCost = freeTalkOptions.bananaCost;
      } else if (topicId == AppConstants.freeTalkTopicId) {
        // Pending launch options can be cleared on autoDispose re-init —
        // fall back to the last choice saved in SharedPreferences.
        final savedLevel = _ref.read(freeTalkLanguageLevelProvider);
        final savedDuration = _ref.read(freeTalkDurationProvider);
        _freeTalkLanguageLevel = savedLevel.apiValue;
        _freeTalkDurationMinutes = savedDuration.minutes;
        _freeTalkBananaCost = savedDuration.bananaCost;
      }
      final session = await _sessionRepo.startSession(
        topicId,
        durationMinutes: topicId == AppConstants.freeTalkTopicId
            ? (_freeTalkDurationMinutes ??
                freeTalkOptions?.durationMinutes ??
                5)
            : freeTalkOptions?.durationMinutes,
        languageLevel: topicId == AppConstants.freeTalkTopicId
            ? (_freeTalkLanguageLevel ??
                freeTalkOptions?.languageLevelApiValue ??
                'balanced')
            : freeTalkOptions?.languageLevelApiValue,
      );
      if (topicId == AppConstants.freeTalkTopicId) {
        _ref.read(pendingFreeTalkOptionsProvider.notifier).state = null;
        _ref.invalidate(userProfileProvider);
      }
      _debugInit('api', 'session ok id=${session.id}');
      final opening = await _chatRepo.getOpeningMessage(
        sessionId: session.id,
        topicId: topicId,
      );
      _debugInit('opening', 'cached/opening ready');

      if (_disposed) return;

      state = state.copyWith(
        session: session,
        sessionId: session.id,
        currentTurn: opening,
        conversationHistory: _historyAppending([opening]),
        isLoading: false,
        remainingTime: session.durationLimit,
        thaiMixEnabled: topicId == AppConstants.freeTalkTopicId
            ? (freeTalkOptions?.thaiMixEnabled ??
                _ref.read(freeTalkLanguageLevelProvider).thaiMixEnabled)
            : false,
        clearError: true,
        initDebugPhase: 'ready',
      );

      _startSessionTimer(session);
      _onSessionReady();
      if (!_disposed) {
        await _speakAiTurn(opening);
        if (!_disposed) {
          _startChatBgmIfNeeded();
          // Prime the mic after opening TTS — warmUp during entry races playback
          // on Android (audio focus) and the first Teacher B line stays silent.
          unawaited(_ref.read(audioRecordingServiceProvider).warmUp());
        }
      }
    } catch (e) {
      _startedLaunchKey = null;
      _debugInit('error', e.toString());
      _ref.invalidate(userProfileProvider);
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: _formatError(e),
        initDebugPhase: 'failed',
      );
    }
  }

  Future<void> _initSimulationSession() async {
    final simulationId = _simulationId;
    if (simulationId == null) {
      _debugInit('error', 'missing simulation id');
      state = state.copyWith(
        isLoading: false,
        error: 'ไม่พบ simulation id',
        initDebugPhase: 'failed',
      );
      return;
    }

    try {
      final isDailyMission = _ref.read(pendingDailyMissionProvider);
      _debugInit(
        'api',
        'POST /sessions simulationId=$simulationId daily=$isDailyMission',
      );
      final result = await (_ref
              .read(conversationPrefetchProvider)
              .take<StartSimulationResult>(simulationId) ??
          _sessionRepo.startSimulation(
            simulationId,
            isDailyMission: isDailyMission,
          ));
      _ref.read(pendingDailyMissionProvider.notifier).state = false;
      _ref.invalidate(userProfileProvider);
      final opening = result.opening;
      _debugInit(
        'opening',
        'session=${result.session.id} turn=${opening.currentTurn}',
      );

      state = state.copyWith(
        session: result.session,
        sessionId: result.session.id,
        simulationConfig: result.simulation,
        currentTurn: opening.toChatTurn(),
        conversationHistory: _historyAppending([opening.toChatTurn()]),
        simulationCurrentTurn: opening.currentTurn,
        maxTurns: result.simulation.maxTurns,
        checkpointStates: opening.updatedCheckpoints,
        isLoading: false,
        clearError: true,
        initDebugPhase: 'ready',
      );

      _onSessionReady(simulation: result.simulation);
      await _oldSoundStopped();
      if (_disposed) return;
      _speakSimulationTurn(opening);
    } catch (e) {
      _startedLaunchKey = null;
      _debugInit('error', e.toString());
      _ref.invalidate(userProfileProvider);
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: formatChatRoomError(
          e,
          showDebug: _ref.read(chatDebugLogsProvider),
        ),
        initDebugPhase: 'failed',
      );
    }
  }

  Future<void> _initInteractiveScenarioSession() async {
    final scenarioId = _scenarioId;
    if (scenarioId == null) {
      _debugInit('error', 'missing scenario id');
      state = state.copyWith(
        isLoading: false,
        error: 'ไม่พบ scenario id',
        initDebugPhase: 'failed',
      );
      return;
    }

    try {
      _debugInit('api', 'POST /sessions interactive_scenario=$scenarioId');
      final isPlacement = scenarioId == OnboardingV2Routes.placementScenarioId;
      final result = await (_ref
              .read(conversationPrefetchProvider)
              .take<StartInteractiveScenarioResult>(scenarioId) ??
          _sessionRepo.startInteractiveScenario(
            scenarioId,
            entrySource: isPlacement
                ? (_placementEntrySource ?? 'onboarding')
                : null,
            learnerName: isPlacement
                ? _ref.read(onboardingV2Provider).displayName
                : null,
            introduced: isPlacement && _ref.read(onboardingV2Provider).beach,
          ));
      _ref.invalidate(userProfileProvider);
      final opening = result.opening;
      _debugInit(
        'opening',
        'session=${result.session.id} turn=${opening.currentTurn}',
      );
      for (final url in result.scenario.imageUrls) {
        unawaited(DescribeItSceneImage.prefetch(url));
      }

      state = state.copyWith(
        session: result.session,
        sessionId: result.session.id,
        scenarioConfig: result.scenario,
        currentTurn: opening.toChatTurn(),
        conversationHistory: _historyAppending([opening.toChatTurn()]),
        simulationCurrentTurn: opening.currentTurn,
        progressTurn: opening.progressTurn ?? result.session.progressTurn,
        progressMax: opening.progressMax ?? result.session.progressMax,
        progressScores: opening.progressScores,
        checkpointStates: opening.updatedCheckpoints,
        turnVisual: opening.visual,
        expectsUserSpeech: opening.expectsUserSpeech,
        canSkipTurn: opening.canSkip,
        isLoading: false,
        clearError: true,
        initDebugPhase: 'ready',
      );

      _onSessionReady(scenario: result.scenario);
      await _oldSoundStopped();
      if (_disposed) return;
      _speakSimulationTurn(opening, onComplete: _startChatBgmIfNeeded);
    } catch (e) {
      _startedLaunchKey = null;
      _debugInit('error', e.toString());
      _ref.invalidate(userProfileProvider);
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: formatChatRoomError(
          e,
          showDebug: _ref.read(chatDebugLogsProvider),
        ),
        initDebugPhase: 'failed',
      );
    }
  }

  Future<void> _initTrainingSession() async {
    final lessonId = _lessonId;
    if (lessonId == null) {
      _debugInit('error', 'missing lesson id');
      state = state.copyWith(
        isLoading: false,
        error: 'ไม่พบ lesson id',
        initDebugPhase: 'failed',
      );
      return;
    }

    try {
      _debugInit('api', 'POST /sessions training lessonId=$lessonId');
      // Prime the mic while the lesson loads. The first teacher line waits
      // until this finishes, so warmup cannot steal the opening audio.
      final micWarm = _ref.read(audioRecordingServiceProvider).warmUp();
      // A1 Foundation always Thai teaching (Teacher B + bank); ignore Settings.
      final teachingLanguage = isFoundationPathContentId(lessonId)
          ? LessonTeachingLanguage.thai.apiValue
          : _ref.read(lessonTeachingLanguageProvider).apiValue;
      final talkingTeacher = teachingLanguage == LessonTeachingLanguage.english.apiValue
          ? _ref.read(englishTalkingTeacherProvider).storageValue
          : null;
      final result = await _sessionRepo.startTraining(
        lessonId,
        teachingLanguage: teachingLanguage,
        talkingTeacher: talkingTeacher,
      );
      _ref.invalidate(userProfileProvider);
      final opening = result.opening;
      _debugInit(
        'opening',
        'session=${result.session.id} turn=${opening.currentTurn}',
      );
      await micWarm;
      if (_disposed) return;
      _debugInit('mic', 'warm');

      state = state.copyWith(
        session: result.session,
        sessionId: result.session.id,
        currentTurn: opening.toChatTurn(),
        conversationHistory: _historyAppending([opening.toChatTurn()]),
        simulationCurrentTurn: opening.currentTurn,
        maxTurns: result.session.maxTurns,
        progressTurn: opening.progressTurn ?? result.session.progressTurn,
        progressMax: opening.progressMax ?? result.session.progressMax,
        expectsUserSpeech: opening.expectsUserSpeech,
        expectedSpeech: opening.expectedSpeech,
        lessonAnswerRevealed: false,
        canSkipTurn: opening.canSkip,
        emojiSpeak: opening.emojiSpeak,
        clearEmojiSpeak: opening.emojiSpeak == null,
        emojiSpeakRevealed: false,
        emojiSpeakFailCount: 0,
        emojiSpeakNeedsRetry: false,
        emojiChoice: opening.emojiChoice,
        clearEmojiChoice: opening.emojiChoice == null,
        guidedSpeaking: opening.guidedSpeaking,
        clearGuidedSpeaking: opening.guidedSpeaking == null,
        roleplayIntro: opening.roleplayIntro,
        clearRoleplayIntro: opening.roleplayIntro == null,
        roleplayNpc: opening.roleplayNpc,
        clearRoleplayNpc: opening.roleplayNpc == null,
        clearSelectedEmojiChoice: true,
        // Pronunciation matches exact target words — Thai-mix repair can
        // rewrite a correct "Seat." and make the tutor falsely ask to retry.
        thaiMixEnabled: false,
        isLoading: false,
        clearError: true,
        initDebugPhase: 'ready',
      );

      _onSessionReady();
      _logLessonTutorTurn(opening);
      _speakSimulationTurn(opening, onComplete: _startChatBgmIfNeeded);
    } catch (e) {
      _startedLaunchKey = null;
      _debugInit('error', e.toString());
      _ref.invalidate(userProfileProvider);
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        error: formatChatRoomError(
          e,
          showDebug: _ref.read(chatDebugLogsProvider),
        ),
        initDebugPhase: 'failed',
      );
    }
  }

  void _logAiDebug(AiDebug? aiDebug) {
    if (aiDebug == null || !_ref.read(chatDebugLogsProvider)) return;
    debugPrint(
      'AiDebug ${aiDebug.displayText.replaceAll('\n', ' | ')}',
    );
  }

  void _debugInit(String phase, [String? detail]) {
    if (!kDebugMode) return;
    final started = state.initStartedAt ?? DateTime.now();
    final elapsedMs = DateTime.now().difference(started).inMilliseconds;
    final line = detail == null
        ? '+${elapsedMs}ms  [$phase]'
        : '+${elapsedMs}ms  [$phase] $detail';
    debugPrint('ChatRoomInit $line');
    final log = [...state.initDebugLog, line];
    // Keep the panel readable.
    final trimmed = log.length > 40 ? log.sublist(log.length - 40) : log;
    state = state.copyWith(
      initStartedAt: started,
      initDebugPhase: phase,
      initDebugLog: trimmed,
    );
  }

  void _startIntroSession() {
    _debugInit('intro', 'local opening + audio');
    const opening = IntroScript.turn1Opening;

    state = state.copyWith(
      currentTurn: opening,
      conversationHistory: _historyAppending([opening]),
      isLoading: false,
      clearError: true,
      initDebugPhase: 'ready',
    );

    unawaited(_analytics.log(AnalyticsEvents.placementTestStarted));
    unawaited(_playIntroOpening(opening));
    _bootstrapIntroSession();
  }

  Future<void> _playIntroOpening(ChatTurn opening) async {
    final cache = _ref.read(introTurn1AudioCacheProvider);
    final bytes = await cache.loadAssetBytes();

    await _playbackService.playTurn(
      textEn: opening.textEn,
      textTh: opening.textTh,
      audioUrl: opening.audioUrl,
      prefetchedAudio: bytes.isNotEmpty ? bytes : null,
      onPhaseChanged: _onPlaybackPhaseChanged,
      onTtsError: _onTtsError,
      // Turn 1 is pre-mic: BytesSource + focus first (cold PCM can finish
      // silently). PCM then gRPC TTS only if BytesSource fails. Never wavOnly.
      preferBytesSourceForWav: true,
      ttsModeOverride: TtsMode.cloudGrpc,
      onComplete: () {
        state = state.copyWith(characterState: ChatCharacterState.idle);
        _startIntroTurn1Timeout();
        // After opening audio — warmUp earlier races AVAudioSession and
        // keeps Teacher B silent on the first line (seen on iOS + Android).
        unawaited(_ref.read(audioRecordingServiceProvider).warmUp());
      },
    );
  }

  void _onTtsError(String message) {
    // Defer — may be invoked from PCM / Dio completions mid-frame (Cloud TTS).
    scheduleMicrotask(() {
      if (_disposed) return;
      state = state.copyWith(ttsDebugMessage: message);
    });
  }

  void _onPlaybackPhaseChanged(AudioPlaybackPhase phase) {
    void apply() {
      if (_disposed) return;
      if (_usesTeacherLipSync) {
        _ref.read(mouthSyncControllerProvider(topicId)).onPlaybackPhase(phase);
      }
      if (phase == AudioPlaybackPhase.speaking) {
        _logAiSpeakLatencyIfPending();
        _tracker.recordTeacherSpeakStarted();
      } else if (_lastPlaybackPhase == AudioPlaybackPhase.speaking &&
          phase == AudioPlaybackPhase.idle) {
        final durationSec = _tracker.recordTeacherSpoke();
        if (_collectsSpeakingMetrics) {
          _speakingMetrics.onTeacherSpeakEnded();
        }
        unawaited(
          _analytics.log(
            AnalyticsEvents.teacherSpoke,
            {AnalyticsParams.durationSec: durationSec},
          ),
        );
      }
      _lastPlaybackPhase = phase;

      // Closing speech can finish without the play callback. Once that
      // clip has actually started, idle means the summary can open.
      if (state.isClosingTurn && !state.simulationSessionComplete) {
        if (phase == AudioPlaybackPhase.loadingTts ||
            phase == AudioPlaybackPhase.speaking) {
          _closingPlaybackStarted = true;
        } else if (phase == AudioPlaybackPhase.idle &&
            _closingPlaybackStarted) {
          _completeSimulationSession();
        }
      }

      // Don't let a late TTS phase steal the mic after barge-in.
      final bargeIn = state.characterState == ChatCharacterState.preparingMic ||
          state.characterState == ChatCharacterState.listening;
      if (bargeIn) return;

      // Stale idle from stop()/playClipSequence must not clear the
      // "waiting for API" thinking spinner. loadingTts / speaking may —
      // otherwise the UI stays on loading for the whole teacher line and
      // Tap Mode stays locked until playback ends.
      if (phase == AudioPlaybackPhase.idle &&
          state.characterState == ChatCharacterState.thinking) {
        return;
      }

      final characterState = switch (phase) {
        AudioPlaybackPhase.loadingTts => ChatCharacterState.preparingSpeech,
        AudioPlaybackPhase.speaking => ChatCharacterState.speaking,
        AudioPlaybackPhase.idle => ChatCharacterState.idle,
      };
      state = state.copyWith(characterState: characterState);
    }

    // Cloud / Gemini PCM onStart can land during a build; defer the rebuild.
    final binding = WidgetsBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.idle) {
      apply();
    } else {
      binding.addPostFrameCallback((_) {
        if (_disposed) return;
        apply();
      });
    }
  }

  Future<void> _bootstrapIntroSession() async {
    try {
      final session = await _sessionRepo.startSession(topicId);

      state = state.copyWith(
        session: session,
        sessionId: session.id,
        remainingTime: session.durationLimit,
        clearError: true,
      );

      _startSessionTimer(session);
      _onSessionReady();
    } catch (e) {
      state = state.copyWith(error: _formatError(e));
    }
  }

  void _startIntroTurn1Timeout() {
    if (!IntroScript.isIntroTopic(topicId)) return;

    _introTurn1TimeoutTimer?.cancel();
    _introTurn1TimeoutTimer = Timer(_introResponseTimeout, () {
      if (_introUserTurnCount > 0) return;
      unawaited(_advanceIntroTurn2OnTimeout());
    });
  }

  void _cancelIntroTurn1Timeout() {
    _introTurn1TimeoutTimer?.cancel();
    _introTurn1TimeoutTimer = null;
  }

  Future<void> _advanceIntroTurn2OnTimeout() async {
    if (_introUserTurnCount > 0) return;

    _setIntroUserTurnCount(1);
    const scriptedReply = IntroScript.turn2;

    state = state.copyWith(
      currentTurn: scriptedReply,
      clearSelectedHint: true,
      clearError: true,
    );

    await _playIntroTurn2(scriptedReply);
  }

  void _onIntroTurn2PlaybackComplete() {
    state = state.copyWith(characterState: ChatCharacterState.idle);
    _startIntroTurn2Timeout();
  }

  void _startIntroTurn2Timeout() {
    if (!IntroScript.isIntroTopic(topicId)) return;

    _introTurn2TimeoutTimer?.cancel();
    _introTurn2TimeoutTimer = Timer(_introResponseTimeout, () {
      if (_introUserTurnCount > 1) return;
      unawaited(_advanceIntroTurn3Silent());
    });
  }

  void _cancelIntroTurn2Timeout() {
    _introTurn2TimeoutTimer?.cancel();
    _introTurn2TimeoutTimer = null;
  }

  Future<void> _advanceIntroTurn3Silent() async {
    if (_introUserTurnCount > 1) return;

    _setIntroUserTurnCount(2);
    const turnCase = IntroTurn3Case.silent;
    final scriptedReply = IntroScript.getTurn3ScriptForCase(turnCase);

    state = state.copyWith(
      currentTurn: scriptedReply,
      clearSelectedHint: true,
      clearError: true,
    );

    await _playIntroTurn3(scriptedReply, turnCase);
  }

  Future<void> _playIntroTurn2(ChatTurn turn) async {
    final prefetched =
        await _ref.read(introTurn2AudioCacheProvider).cachedBytes();

    await _playbackService.playTurn(
      textEn: turn.textEn,
      textTh: turn.textTh,
      audioUrl: turn.audioUrl,
      prefetchedAudio: prefetched,
      onPhaseChanged: _onPlaybackPhaseChanged,
      onTtsError: _onTtsError,
      // Prefer bundled WAV (via PCM). If it fails after mic release, fall
      // back to gRPC TTS instead of finishing silently (wavOnly dead-end).
      ttsModeOverride: TtsMode.cloudGrpc,
      onComplete: _onIntroTurn2PlaybackComplete,
    );
  }

  void _scheduleIntroSessionComplete() {
    _introCompleteTimer?.cancel();
    _introCompleteTimer = Timer(_introResultNavigateDelay, () {
      state = state.copyWith(introSessionComplete: true);
    });
  }

  bool _introTurn3Ended = false;

  void _finishIntroTurn3() {
    if (_introTurn3Ended) return;
    _introTurn3Ended = true;

    _sessionTimer?.cancel();
    state = state.copyWith(
      characterState: ChatCharacterState.idle,
      remainingTime: Duration.zero,
    );
    _scheduleIntroSessionComplete();
  }

  Future<void> _playIntroTurn3(ChatTurn turn, IntroTurn3Case turnCase) async {
    _introTurn3Ended = false;
    _lastIntroTurn3Case = turnCase;

    final introName = state.introTurn2UserName?.trim();
    if (turnCase == IntroTurn3Case.named &&
        await _playStitchedNameLine(
          turn.textEn,
          name: (introName == null || introName.isEmpty) ? 'Newbie' : introName,
          ttsModeOverride: TtsMode.cloudGrpc,
          onComplete: _finishIntroTurn3,
        )) {
      return;
    }

    await _playbackService.playTurn(
      textEn: turn.textEn,
      textTh: turn.textTh,
      audioUrl: turn.audioUrl,
      onPhaseChanged: _onPlaybackPhaseChanged,
      onTtsError: _onTtsError,
      ttsModeOverride: TtsMode.cloudGrpc,
      onComplete: _finishIntroTurn3,
    );
  }

  Future<void> _speakAiTurn(ChatTurn turn, {String? audioBase64}) async {
    if (_disposed) return;
    final scene = turn.scene;
    if (scene != null && scene.lines.isNotEmpty) {
      unawaited(_playLessonScene(scene, onComplete: () {
        state = state.copyWith(characterState: ChatCharacterState.idle);
      }));
      return;
    }

    if (await _playStitchedNameLine(
      turn.speechText,
      name: _savedLessonFirstName(),
      prompt: _promptForTurn(turn.ttsInstruction),
      audioUrl: turn.audioUrl,
      praiseAudioUrl: turn.praiseAudioUrl,
      ttsModeOverride: _sessionTtsOverride,
      onComplete: () {
        state = state.copyWith(characterState: ChatCharacterState.idle);
      },
    )) {
      return;
    }

    await _playbackService.playTurn(
      textEn: turn.speechText,
      textTh: _isFreeTalkEnglishOnly ? null : turn.textTh,
      audioUrl: turn.audioUrl,
      praiseAudioUrl: turn.praiseAudioUrl,
      audioBase64: audioBase64,
      ttsModeOverride: _sessionTtsOverride,
      ttsVoiceOverride: _ttsVoiceOverride,
      ttsPromptOverride: _promptForTurn(turn.ttsInstruction),
      expandDigits: !turn.hasBackendTtsCopy,
      preferThaiDeviceVoice: (_isLesson || _isSimulation) &&
          !_isEnglishTeaching &&
          _playbackTtsMode == TtsMode.device,
      onPhaseChanged: _onPlaybackPhaseChanged,
      onTtsError: _onTtsError,
      onComplete: () {
        state = state.copyWith(characterState: ChatCharacterState.idle);
      },
    );
  }

  String _savedLessonFirstName() {
    final saved = _ref
        .read(sharedPreferencesProvider)
        .getString(AppConstants.userDisplayNameKey);
    if (saved == null) return '';
    return lessonFirstName(saved);
  }

  /// Plays a name-bearing Teacher B line as cached fragments plus one name
  /// clip. Returns false when [spoken] is not one of those lines, so the
  /// caller uses ordinary playback. A rename while this is synthesizing
  /// drops the old clip and does not speak it.
  Future<bool> _playStitchedNameLine(
    String spoken, {
    required String name,
    String? prompt,
    String? audioUrl,
    String? praiseAudioUrl,
    TtsMode? ttsModeOverride,
    PlaybackCompleteCallback? onComplete,
  }) async {
    // Name-stitch (split the teacher line and paste a name clip) is still
    // untested. Keep full-line TTS until we verify it.
    return false;
    // ignore: dead_code
    if (name.trim().isEmpty) return false;
    if ((audioUrl != null && audioUrl.isNotEmpty) ||
        (praiseAudioUrl != null && praiseAudioUrl.isNotEmpty)) {
      return false;
    }
    final parts = splitNamedTeacherLine(spoken, name);
    if (parts == null || parts.isEmpty) return false;

    final cache = NameSpeechCache.instance;
    final ticket = cache.ticket;
    _onPlaybackPhaseChanged(AudioPlaybackPhase.loadingTts);
    try {
      final cloud = _ref.read(cloudTtsServiceProvider);
      final identity = await cloud.speechIdentity();
      if (!cache.sameTicket(ticket)) throw const NameSpeechSuperseded();
      final spokenPrompt = TtsStylePrompt.orDefault(prompt);
      final clips = <PlaybackClip>[];
      for (final part in parts) {
        final bytes = await cache.wavFor(
          text: part.text,
          isName: part.isName,
          ticket: ticket,
          cacheIdentity: '$identity\n$spokenPrompt',
          synth: () => cloud.synthesizeWav(part.text, prompt: spokenPrompt),
        );
        if (!cache.sameTicket(ticket)) throw const NameSpeechSuperseded();
        clips.add(WavePlaybackClip(bytes));
      }
      await _playbackService.playClipSequence(
        clips: clips,
        textEn: spoken,
        ttsPromptOverride: spokenPrompt,
        ttsModeOverride: ttsModeOverride,
        // If a name/fragment WAV fails, fall back to the full line.
        // wavOnly would finish silently and the lesson sounds broken.
        wavOnly: false,
        debugSource: 'stitch',
        shouldContinue: () => cache.sameTicket(ticket),
        onPhaseChanged: _onPlaybackPhaseChanged,
        onTtsError: _onTtsError,
        onComplete: onComplete,
      );
      return true;
    } on NameSpeechSuperseded {
      onComplete?.call();
      return true;
    } catch (e) {
      debugPrint('Name stitch failed, using full line: $e');
      return false;
    }
  }

  void _speakSimulationTurn(
    TurnExchangeResponse response, {
    VoidCallback? onComplete,
  }) {
    var finished = false;
    void finish() {
      if (finished || _disposed) return;
      finished = true;
      onComplete?.call();
    }

    final scene = response.scene;
    if (scene != null && scene.lines.isNotEmpty) {
      unawaited(() async {
        try {
          await _playLessonScene(scene, onComplete: () {
            state = state.copyWith(characterState: ChatCharacterState.idle);
            finish();
          });
        } catch (e) {
          debugPrint('Lesson scene playback failed: $e');
        } finally {
          finish();
        }
      }());
      return;
    }

    unawaited(() async {
      try {
        await _playbackService.playTurn(
          textEn: response.speechText,
          textTh: response.textTh,
          audioUrl: response.audioUrl,
          praiseAudioUrl: response.praiseAudioUrl,
          audioBase64: response.audioBase64,
          ttsModeOverride: _sessionTtsOverride,
          ttsVoiceOverride: _ttsVoiceOverride,
          ttsPromptOverride: _promptForTurn(response.ttsInstruction),
          expandDigits: !response.hasBackendTtsCopy,
          preferThaiDeviceVoice: (_isLesson || _isSimulation) &&
              !_isEnglishTeaching &&
              _playbackTtsMode == TtsMode.device,
          onPhaseChanged: _onPlaybackPhaseChanged,
          onTtsError: _onTtsError,
          onComplete: () {
            if (!state.emojiSpeakSetConsumed &&
                state.pendingEmojiSpeakSetStart &&
                state.emojiSpeakSet != null &&
                state.emojiSpeakSet!.isNotEmpty &&
                !state.emojiSpeakLocalActive) {
              _startLocalEmojiSpeakSet();
            } else {
              state = state.copyWith(characterState: ChatCharacterState.idle);
            }
            finish();
          },
        );
      } catch (e) {
        debugPrint('Turn playback failed: $e');
      } finally {
        // playTurn resolves when the clip ends or its safety timeout fires,
        // even if the player never sends onPlayerComplete.
        finish();
      }
    }());
  }

  Future<void> _playLessonScene(
    LessonScene scene, {
    VoidCallback? onComplete,
  }) async {
    final clips = <PlaybackClip>[
      for (final line in scene.lines)
        TtsPlaybackClip(
          line.textEn,
          voice: _voiceForSceneLine(line),
          prompt: _promptForSceneLine(line),
        ),
    ];

    await _playbackService.playClipSequence(
      clips: clips,
      ttsModeOverride: _sessionTtsOverride,
      onPhaseChanged: _onPlaybackPhaseChanged,
      onTtsError: _onTtsError,
      onComplete: onComplete,
    );
  }

  String? _voiceForSceneLine(LessonSceneLine line) {
    final explicit = line.voice?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (line.isTeacher) {
      if (_isEnglishTeaching) {
        return _ref.read(englishTalkingTeacherProvider).ttsVoice;
      }
      return null; // default Teacher B voice
    }
    if (line.speaker == 'May') return GeminiTtsVoices.may;
    return GeminiTtsVoices.femaleNpc;
  }

  String _promptForSceneLine(LessonSceneLine line) {
    if (line.isTeacher) {
      if (_isEnglishTeaching) {
        return _ref.read(englishTalkingTeacherProvider).ttsPrompt;
      }
      return TtsStylePrompt.teacherB;
    }
    if (line.speaker == 'May') return TtsStylePrompt.may;
    if (line.speaker == 'Max') return TtsStylePrompt.max;
    return TtsStylePrompt.roleplayNpc(line.speaker);
  }

  void _cancelSimulationCompleteFallback() {
    _simulationCompleteFallbackTimer?.cancel();
    _simulationCompleteFallbackTimer = null;
  }

  void _scheduleSimulationCompleteFallback() {
    _cancelSimulationCompleteFallback();
    final delay = _isSimulation
        ? const Duration(seconds: 20)
        : const Duration(seconds: 45);
    _simulationCompleteFallbackTimer = Timer(
      delay,
      _completeSimulationSession,
    );
  }

  void _completeSimulationSession() {
    if (state.simulationSessionComplete) return;
    _cancelSimulationCompleteFallback();
    state = state.copyWith(simulationSessionComplete: true);
  }

  void replayCurrentTurn() {
    unawaited(_analytics.log(AnalyticsEvents.pronunciationReplay));

    final turn = state.currentTurn;
    if (turn == null) return;

    if (IntroScript.isIntroTopic(topicId) &&
        turn.textEn == IntroScript.turn1Opening.textEn) {
      unawaited(_playIntroOpening(turn));
      return;
    }

    if (IntroScript.isIntroTopic(topicId) &&
        turn.textEn == IntroScript.turn2.textEn) {
      unawaited(_playIntroTurn2(turn));
      return;
    }

    if (IntroScript.isIntroTopic(topicId) && _lastIntroTurn3Case != null) {
      unawaited(_playIntroTurn3(turn, _lastIntroTurn3Case!));
      return;
    }

    _speakAiTurn(turn);
  }

  void _startSessionTimer(ConversationSession session) {
    final limit = session.durationLimit;
    if (limit == null) return;

    _sessionTimer?.cancel();
    var remaining = limit;

    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      remaining -= const Duration(seconds: 1);
      if (remaining <= Duration.zero) {
        timer.cancel();
        if (_isFreeTalk) {
          unawaited(completeSessionForReport());
        } else {
          state = state.copyWith(remainingTime: Duration.zero);
        }
        return;
      }
      state = state.copyWith(remainingTime: remaining);
    });
  }

  Future<void> startListening() async {
    if (state.sessionId == null ||
        state.characterState == ChatCharacterState.thinking ||
        state.characterState == ChatCharacterState.listening ||
        state.characterState == ChatCharacterState.preparingMic ||
        state.isEndingSession ||
        _simulationTaskComplete ||
        state.simulationSessionComplete) {
      return;
    }
    _cancelIntroTurn1Timeout();
    _cancelIntroTurn2Timeout();
    _tracker.recordMicPressed();
    if (_collectsSpeakingMetrics) {
      _speakingMetrics.onMicPressed();
    }
    unawaited(
      _analytics.log(
        AnalyticsEvents.micPressed,
        {AnalyticsParams.source: 'chat'},
      ),
    );

    state = state.copyWith(
      characterState: ChatCharacterState.preparingMic,
      clearSelectedHint: true,
      clearError: true,
      clearMicNotice: true,
      clearLastTranscript: true,
    );

    final flow = _micFlow;
    try {
      final ok = await flow.begin(
        stopPlaybackFirst: true,
        onPhaseChanged: (phase) {
          switch (phase) {
            case MicSessionPhase.listening:
              state = state.copyWith(
                characterState: ChatCharacterState.listening,
              );
            case MicSessionPhase.idle:
              state = state.copyWith(characterState: ChatCharacterState.idle);
            case MicSessionPhase.preparing:
              break;
          }
        },
      );
      if (!ok) return;
      if (flow.consumeReleasePending()) {
        await stopListening();
      }
    } on RecordingException catch (e) {
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error: e.message,
      );
    } catch (e, st) {
      debugPrint('Microphone start failed: $e\n$st');
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error: kIsWeb
            ? 'เปิดไมโครโฟนไม่ได้ — ตรวจสอบ permission ของ browser'
            : 'เปิดไมโครโฟนไม่ได้ — ตรวจสอบว่าให้สิทธิ์ไมโครโฟนแล้ว',
      );
    }
  }

  Future<void> _syncUserTurnToApi(String transcript) async {
    final sessionId = state.sessionId;
    if (sessionId == null) return;

    try {
      await _chatRepo.sendUserUtterance(
        sessionId: sessionId,
        transcript: transcript,
        thaiMixEnabled: false,
        remainingSeconds: topicId == AppConstants.freeTalkTopicId
            ? state.remainingTime?.inSeconds
            : null,
      );
    } catch (e, st) {
      debugPrint('Intro turn API sync failed (non-blocking): $e\n$st');
    }
  }

  /// Regex first; Gemini only when local parse misses (กันเหนียว).
  Future<String?> _resolveIntroUserName(String transcript) async {
    final local = IntroScript.extractUserName(transcript);
    if (local != null) return local;
    if (transcript.trim().length < 2) return null;

    final sessionId = state.sessionId;
    if (sessionId == null) return null;

    try {
      return await _chatRepo
          .extractIntroUserName(
            sessionId: sessionId,
            transcript: transcript,
          )
          .timeout(const Duration(seconds: 5));
    } catch (e, st) {
      debugPrint('Intro AI name extract failed: $e\n$st');
      return null;
    }
  }

  Future<void> stopListening() async {
    if (state.sessionId == null) return;
    if (_simulationTaskComplete || state.simulationSessionComplete) {
      state = state.copyWith(characterState: ChatCharacterState.idle);
      return;
    }
    if (state.characterState == ChatCharacterState.preparingMic) {
      _micFlow.noteReleaseWhilePreparing();
      return;
    }
    if (state.characterState != ChatCharacterState.listening) return;

    state = state.copyWith(characterState: ChatCharacterState.thinking);
    if (_isStructuredExchange) {
      _startTurnThinkingTimeout();
    }
    if (_isFreeTalk) {
      unawaited(_playbackService.playSuccessSfx());
    }
    _beginAiSpeakLatencyTracking();

    try {
      String transcript;
      List<SttWordMetric> sttWords = const [];
      final usedHint = state.selectedHint != null;

      if (usedHint) {
        transcript = state.selectedHint!.sentenceEn;
      } else {
        try {
          final hearsThai = _isFreeTalk || IntroScript.isIntroTopic(topicId);
          final isIntroNameTurn =
              IntroScript.isIntroTopic(topicId) && _introUserTurnCount == 1;
          final spellingTarget = GroqSttService.isNameSpellingTarget(
            state.expectedSpeech,
          );
          final sttPrompt = hearsThai
              ? (isIntroNameTurn
                  ? IntroScript.nameTurnSttPrompt
                  : GroqSttService.thaiEnglishMixContext)
              : (spellingTarget
                  ? GroqSttService.nameSpellingPrompt(state.expectedSpeech!)
                  : null);
          final sttLikely =
              hearsThai || spellingTarget ? null : _sttLikelyPhrase();
          final sttExpected = hearsThai || spellingTarget
              ? const <String>[]
              : _sttExpectedWords();
          if (_collectsSpeakingMetrics) {
            final verbose = await _sttService.stopAndTranscribeVerbose(
              expectedWords: sttExpected,
              likelyPhrase: sttLikely,
              prompt: sttPrompt,
              language: hearsThai ? null : 'en',
            );
            transcript = verbose.text;
            sttWords = verbose.words
                .map(
                  (w) => SttWordMetric(
                    word: w.word,
                    start: w.start,
                    end: w.end,
                    segmentAvgLogprob: w.segmentAvgLogprob,
                  ),
                )
                .toList();
          } else {
            transcript = await _sttService.stopAndTranscribe(
              expectedWords: sttExpected,
              likelyPhrase: sttLikely,
              prompt: sttPrompt,
              language: hearsThai ? null : 'en',
            );
          }
        } on SttException catch (e) {
          if (state.emojiSpeak != null &&
              state.expectsUserSpeech &&
              _isLesson) {
            if (e.kind == 'no_speech') {
              reportSttWordAttempt(
                _ref.read,
                activity: 'lesson_emoji_speak',
                contentId: _lessonId,
                expected: state.emojiSpeak!.answer,
                heard: '',
                matched: false,
                reason: 'no_speech',
              );
            }
            final handled = await _tryHandleEmojiSpeakLocally(e.message);
            if (handled) return;
          }
          if (IntroScript.isIntroTopic(topicId) && _introUserTurnCount == 1) {
            transcript = '';
          } else {
            rethrow;
          }
        }
      }

      _markAiSpeakLatencySttFinished();

      state = state.copyWith(lastTranscript: transcript);
      if (_collectsSpeakingMetrics) {
        _speakingMetrics.recordTurn(
          transcript: transcript,
          usedHint: usedHint,
          sttWords: sttWords,
        );
      }
      final speakDurationSec = _tracker.recordUserSpoke();
      unawaited(
        _analytics.log(
          AnalyticsEvents.userSpoke,
          {AnalyticsParams.durationSec: speakDurationSec},
        ),
      );

      if (IntroScript.isIntroTopic(topicId)) {
        _cancelIntroTurn1Timeout();
        _cancelIntroTurn2Timeout();
        _setIntroUserTurnCount(_introUserTurnCount + 1);

        if (_introUserTurnCount == 1) {
          unawaited(_analytics.log(AnalyticsEvents.userTurn1Completed));

          // Said a name instead of Hello on the first beat — greet them now.
          // Local parse only here (avoid Gemini latency on every warm-up miss).
          final earlyName = IntroScript.extractUserName(transcript);
          if (earlyName != null && !IntroScript.matchesHello(transcript)) {
            unawaited(_playbackService.playSuccessSfx());
            final scriptedReply = IntroScript.getTurn3ScriptForCase(
              IntroTurn3Case.named,
              userName: earlyName,
            );
            _setIntroUserTurnCount(2);
            state = state.copyWith(
              currentTurn: scriptedReply,
              conversationHistory: _historyAppending([
                ChatTurn(speaker: ChatSpeaker.user, textEn: transcript),
                scriptedReply,
              ]),
              introTurn2UserName: earlyName,
              clearSelectedHint: true,
              clearError: true,
            );
            unawaited(_syncUserTurnToApi(transcript));
            await _playIntroTurn3(scriptedReply, IntroTurn3Case.named);
            return;
          }

          if (IntroScript.matchesHello(transcript)) {
            unawaited(_playbackService.playSuccessSfx());
          }
          const scriptedReply = IntroScript.turn2;

          state = state.copyWith(
            currentTurn: scriptedReply,
            conversationHistory: _historyAppending([
              ChatTurn(speaker: ChatSpeaker.user, textEn: transcript),
              scriptedReply,
            ]),
            clearSelectedHint: true,
            clearError: true,
          );

          unawaited(_syncUserTurnToApi(transcript));
          await _playIntroTurn2(scriptedReply);
          return;
        }

        if (_introUserTurnCount == 2) {
          unawaited(_analytics.log(AnalyticsEvents.userTurn2Completed));

          final userName = await _resolveIntroUserName(transcript);
          final turnCase = userName != null
              ? IntroTurn3Case.named
              : IntroScript.classifyTurn3Case(
                  transcript,
                  afterMicAttempt: true,
                );
          if (turnCase == IntroTurn3Case.named) {
            unawaited(_playbackService.playSuccessSfx());
          }
          final scriptedReply = IntroScript.getTurn3ScriptForCase(
            turnCase,
            userName: userName,
          );

          state = state.copyWith(
            currentTurn: scriptedReply,
            conversationHistory: _historyAppending([
              ChatTurn(speaker: ChatSpeaker.user, textEn: transcript),
              scriptedReply,
            ]),
            introTurn2UserName: userName,
            clearSelectedHint: true,
            clearError: true,
          );

          unawaited(_syncUserTurnToApi(transcript));
          await _playIntroTurn3(scriptedReply, turnCase);
          return;
        }
      }

      if (_isStructuredExchange) {
        final emojiAnswer = state.emojiSpeak?.answer.trim() ?? '';
        if (!usedHint &&
            emojiAnswer.isNotEmpty &&
            state.expectsUserSpeech &&
            _isLesson) {
          reportSttWordAttempt(
            _ref.read,
            activity: 'lesson_emoji_speak',
            contentId: _lessonId,
            expected: emojiAnswer,
            heard: transcript,
            matched: matchesEmojiSpeakAnswer(transcript, emojiAnswer),
          );
        }
        final handledLocally = await _tryHandleEmojiSpeakLocally(transcript);
        if (handledLocally) return;
        await _sendLessonOrSimulationTurn(transcript);
        return;
      }

      final reply = await _chatRepo.sendUserUtterance(
        sessionId: state.sessionId!,
        transcript: transcript,
        thaiMixEnabled: _shouldRequestThaiMixCorrection(transcript),
        remainingSeconds: topicId == AppConstants.freeTalkTopicId
            ? state.remainingTime?.inSeconds
            : null,
      );

      if (topicId == AppConstants.freeTalkTopicId &&
          reply.suggestionDebug != null) {
        debugPrint(
          'FreeTalkSuggest ${reply.suggestionDebug!.displayText.replaceAll('\n', ' | ')}',
        );
      }
      _logAiDebug(reply.aiDebug);

      state = state.copyWith(
        currentTurn: reply,
        conversationHistory: _historyAppending([
          ChatTurn(speaker: ChatSpeaker.user, textEn: transcript),
          reply,
        ]),
        clearSelectedHint: true,
        clearError: true,
        clearHints: true,
      );

      _speakAiTurn(reply);
    } catch (e) {
      _clearAiSpeakLatencyTracking();
      if (e is SttException) {
        state = state.copyWith(
          characterState: ChatCharacterState.idle,
          micNotice: e.message,
        );
        return;
      }
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error: _formatError(e),
      );
    }
  }

  /// Set while a Tap Mode answer is in flight (sent as `inputMode: tap`).
  bool _tapAnswerInFlight = false;

  /// Tap Mode ("ไม่สะดวกพูด"): send the sentence built from word chips as
  /// this lesson turn's answer. The API grades it exactly (no AI "close").
  Future<void> submitTappedAnswer(String text) async {
    final answer = text.trim();
    if (answer.isEmpty ||
        state.sessionId == null ||
        !_isLesson ||
        !state.expectsUserSpeech ||
        state.isEndingSession) {
      return;
    }
    if (state.characterState == ChatCharacterState.thinking ||
        state.characterState == ChatCharacterState.preparingMic ||
        state.characterState == ChatCharacterState.listening) {
      return;
    }
    await _playbackService.stop();
    state = state.copyWith(
      characterState: ChatCharacterState.thinking,
      lastTranscript: answer,
      clearError: true,
    );
    _startTurnThinkingTimeout();
    _tapAnswerInFlight = true;
    try {
      await _sendLessonOrSimulationTurn(answer);
    } finally {
      _tapAnswerInFlight = false;
    }
  }

  Future<void> _sendLessonOrSimulationTurn(String transcript) async {
    try {
      final prevCheckpoints = state.checkpointStates;
      final prevProgressTurn = state.progressTurn;
      final scenarioGoalBeforeAttempt =
          _isScenario ? _nextIncompleteScenarioGoalId() : null;
      final response = await _chatRepo.sendSimulationTurn(
        sessionId: state.sessionId!,
        userSpeechText: transcript,
        currentTurn: state.simulationCurrentTurn,
        thaiMixEnabled: false,
        generateAudio: _playbackTtsMode == TtsMode.server,
        inputMode: _tapAnswerInFlight ? 'tap' : null,
      );
      _cancelTurnThinkingTimeout();

      // Speak vs Tap analytics: real lesson answers only (not continue /
      // skip / Emoji Speak card completion).
      if (_isLesson &&
          response.assessmentTier != null &&
          transcript != _tapToContinueText &&
          transcript != _lessonSkipText &&
          transcript != _emojiSpeakCompleteText) {
        _lessonAssessmentTiers.add(response.assessmentTier!);
        reportAnswerMode(
          _ref.read,
          kind: AnswerKind.lesson,
          tapped: _tapAnswerInFlight,
          correct: response.assessmentTier != 'incorrect',
          contentId: _lessonId,
        );
      }

      if (_isScenario &&
          transcript != _tapToContinueText &&
          transcript != _emojiSpeakCompleteText) {
        final scenarioId = state.scenarioConfig?.id;
        if (scenarioId != null) {
          _scenarioAttempts += 1;
          unawaited(
            _analytics.log(
              AnalyticsEvents.scenarioAttempt,
              {
                AnalyticsParams.scenarioId: scenarioId,
                if (scenarioGoalBeforeAttempt != null)
                  AnalyticsParams.goalId: scenarioGoalBeforeAttempt,
                if (response.assessmentTier != null)
                  AnalyticsParams.assessmentTier: response.assessmentTier!,
              },
            ),
          );
        }
      }

      // Lessons + interactive scenarios (Final Interview + Level Test):
      // chime on correct/close, warning haptic on incorrect.
      final playsAnswerFeedback = _isLesson || _isScenario;
      if (playsAnswerFeedback &&
          _shouldPlayLessonCorrectSfx(
            response: response,
            transcript: transcript,
            prevProgressTurn: prevProgressTurn,
          )) {
        unawaited(_playbackService.playSuccessSfx());
      } else if (playsAnswerFeedback &&
          transcript != _tapToContinueText &&
          transcript != _lessonSkipText &&
          transcript != _emojiSpeakCompleteText &&
          (_scenarioId != OnboardingV2Routes.placementScenarioId ||
              response.assessmentTier == 'incorrect' ||
              response.placementDebug?['score'] == 0)) {
        _playbackService.playWrongWarningHapticCue();
      }

      final incomingSet = response.emojiSpeakSet;
      final acceptNewSet = incomingSet != null &&
          incomingSet.isNotEmpty &&
          !state.emojiSpeakSetConsumed &&
          !state.emojiSpeakLocalActive;

      final aiTurn = response.toChatTurn();

      final leavingIntro =
          state.roleplayIntro != null && response.roleplayIntro == null;
      final nextRoleplayNpc = _resolveRoleplayNpc(
        response: response,
        leavingIntro: leavingIntro,
      );
      final clearRoleplayNpc = response.isTaskComplete ||
          (response.roleplayNpc == null &&
              response.roleplayIntro == null &&
              !leavingIntro &&
              !_looksLikeActiveRoleplayStaffLine(response.aiResponse));
      final resolvedNpc = clearRoleplayNpc ? null : nextRoleplayNpc;
      final wasInRoleplay = state.roleplayNpc != null;
      final nowInRoleplay = resolvedNpc != null;
      final enteringRoleplay = !wasInRoleplay && nowInRoleplay;
      final roleplayExtra = wasInRoleplay && nowInRoleplay
          ? state.roleplayProgressExtraTurns + 1
          : state.roleplayProgressExtraTurns;

      // Don't keep Mini Challenge / prior lines under Hello / bridge listen beats.
      final isTapAdvance = transcript == _tapToContinueText ||
          transcript == _lessonSkipText ||
          transcript == _emojiSpeakCompleteText;
      final clearStaleTranscript = response.roleplayIntro != null ||
          leavingIntro ||
          isTapAdvance ||
          (enteringRoleplay && !response.expectsUserSpeech);

      state = state.copyWith(
        currentTurn: aiTurn,
        conversationHistory: _historyAppending([
          ChatTurn(speaker: ChatSpeaker.user, textEn: transcript),
          aiTurn,
        ]),
        simulationCurrentTurn: response.currentTurn,
        progressTurn: response.progressTurn ?? state.progressTurn,
        progressMax: response.progressMax ?? state.progressMax,
        progressScores: response.progressScores ?? state.progressScores,
        placementResult: response.placementResult ?? state.placementResult,
        placementDebug: response.placementDebug ?? state.placementDebug,
        checkpointStates: response.updatedCheckpoints,
        turnVisual: response.visual,
        clearTurnVisual: response.visual == null,
        expectsUserSpeech: response.expectsUserSpeech,
        expectedSpeech: response.expectedSpeech,
        clearExpectedSpeech: response.expectedSpeech == null,
        lessonAnswerRevealed: false,
        canSkipTurn: response.canSkip,
        emojiSpeak: acceptNewSet ? null : response.emojiSpeak,
        clearEmojiSpeak: acceptNewSet || response.emojiSpeak == null,
        emojiSpeakRevealed: false,
        emojiSpeakFailCount: 0,
        emojiSpeakNeedsRetry: false,
        emojiSpeakSet: acceptNewSet ? incomingSet : null,
        clearEmojiSpeakSet: !acceptNewSet,
        emojiSpeakSetIndex: 0,
        emojiSpeakLocalActive: false,
        pendingEmojiSpeakSetStart: acceptNewSet && !response.expectsUserSpeech,
        emojiChoice: response.emojiChoice,
        clearEmojiChoice: response.emojiChoice == null,
        guidedSpeaking: response.guidedSpeaking,
        clearGuidedSpeaking: response.guidedSpeaking == null,
        roleplayIntro: response.roleplayIntro,
        clearRoleplayIntro: response.roleplayIntro == null,
        roleplayNpc: resolvedNpc,
        clearRoleplayNpc: clearRoleplayNpc,
        roleplayProgressExtraTurns: roleplayExtra,
        clearSelectedEmojiChoice: true,
        clearLastTranscript: clearStaleTranscript,
        grammarTip: response.feedbackHints.grammarTip,
        clearSelectedHint: true,
        clearError: true,
        clearHints: true,
      );

      if (_isSimulation) {
        _speakingMetrics.finalizeLastTurn(
          mispronouncedWords: response.feedbackHints.mispronouncedWords,
        );
      }

      if (_isLesson) {
        _logLessonTutorTurn(response);
      }
      if (_isScenario) {
        _logScenarioGoalCompletions(
            prevCheckpoints, response.updatedCheckpoints);
      }
      _logAiDebug(response.aiDebug);

      if (_scenarioId == OnboardingV2Routes.placementScenarioId) {
        _ref.read(onboardingV2Provider.notifier).mergePlacementTurnDebug(
              progressScores: response.progressScores,
              lastRow: response.placementDebug,
              payload: response.placementResult,
            );
        if (response.isTaskComplete) {
          final payload = response.placementResult ??
              _ref.read(onboardingV2Provider).placementPayload;
          final label = '${payload?['publicResult'] ?? ''}'.trim().isNotEmpty
              ? '${payload?['publicResult']}'
              : (response.placementResultLabel ??
                  (payload?['resultLabel'] as String?) ??
                  'ยังประเมินไม่ได้');
          _ref.read(onboardingV2Provider.notifier).setPlacementResult(
                label,
                payload: payload,
              );
        }
      }

      if (response.isTaskComplete) {
        _simulationTaskComplete = true;
        _closingPlaybackStarted = false;
        state = state.copyWith(isClosingTurn: true);
        _scheduleSimulationCompleteFallback();
        _speakSimulationTurn(response, onComplete: _completeSimulationSession);
      } else {
        _speakSimulationTurn(response);
      }
    } catch (e) {
      _cancelTurnThinkingTimeout();
      if (_isSimulation && _looksLikeSimulationAlreadyComplete(e)) {
        _simulationTaskComplete = true;
        state = state.copyWith(
          isClosingTurn: true,
          characterState: ChatCharacterState.idle,
          clearError: true,
        );
        _completeSimulationSession();
        return;
      }
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error: _formatError(e),
      );
    }
  }

  bool _looksLikeSimulationAlreadyComplete(Object e) {
    if (e is ApiException) {
      final msg = e.message.toLowerCase();
      return e.statusCode == 409 && msg.contains('session already complete');
    }
    if (e is DioException) {
      final nested = e.error;
      if (nested is ApiException) {
        return _looksLikeSimulationAlreadyComplete(nested);
      }
      final data = e.response?.data;
      if (e.response?.statusCode == 409) {
        if (data is Map) {
          final detail =
              (data['detail'] ?? data['message'])?.toString().toLowerCase() ??
                  '';
          if (detail.contains('session already complete')) return true;
        }
      }
    }
    return false;
  }

  void _startTurnThinkingTimeout() {
    _cancelTurnThinkingTimeout();
    _turnThinkingTimeoutTimer = Timer(_turnThinkingTimeout, () {
      if (_disposed) return;
      if (state.characterState != ChatCharacterState.thinking) return;
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error:
            'ครูพี่บีตอบช้าเกินไป ลองกดไมค์พูดอีกครั้งนะ หรือกดจบการสนทนาแล้วเริ่มใหม่',
      );
    });
  }

  void _cancelTurnThinkingTimeout() {
    _turnThinkingTimeoutTimer?.cancel();
    _turnThinkingTimeoutTimer = null;
  }

  /// Skip the closing line and go straight to the lesson summary.
  Future<void> endLessonNow() async {
    if (!state.isClosingTurn || state.simulationSessionComplete) return;

    await _playbackService.stop();
    _completeSimulationSession();
  }

  /// Advance a listen-only tutor turn without opening the mic.
  Future<void> continueWithoutSpeaking() async {
    if (state.sessionId == null || state.expectsUserSpeech) return;
    if (!_isStructuredExchange) return;
    if (state.isEndingSession ||
        _simulationTaskComplete ||
        state.simulationSessionComplete ||
        state.characterState == ChatCharacterState.thinking) {
      return;
    }

    // Intro delivered emojiSpeakSet — start local puzzles instead of another API call.
    if (_isLesson &&
        !state.emojiSpeakSetConsumed &&
        state.emojiSpeakSet != null &&
        state.emojiSpeakSet!.isNotEmpty &&
        !state.emojiSpeakLocalActive) {
      await _playbackService.stop();
      _startLocalEmojiSpeakSet();
      return;
    }

    await _playbackService.stop();
    _startChatBgmIfNeeded();
    state = state.copyWith(
      characterState: ChatCharacterState.thinking,
      clearError: true,
    );
    _startTurnThinkingTimeout();

    try {
      await _sendLessonOrSimulationTurn(_tapToContinueText);
    } catch (e) {
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error: _formatError(e),
      );
    }
  }

  /// Skip a repeat-after-me turn (server sets `canSkip`); not a spoken attempt.
  Future<void> skipRepeatTurn() async {
    if (state.sessionId == null ||
        !state.canSkipTurn ||
        !state.expectsUserSpeech ||
        (!_isLesson && !_isPlacement)) {
      return;
    }
    if (state.isEndingSession ||
        state.characterState == ChatCharacterState.thinking ||
        state.characterState == ChatCharacterState.preparingMic ||
        state.characterState == ChatCharacterState.listening) {
      return;
    }

    await _playbackService.stop();
    state = state.copyWith(
      characterState: ChatCharacterState.thinking,
      canSkipTurn: false,
      clearError: true,
    );
    _startTurnThinkingTimeout();

    try {
      await _sendLessonOrSimulationTurn(_lessonSkipText);
    } catch (e) {
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        canSkipTurn: true,
        error: _formatError(e),
      );
    }
  }

  void _startLocalEmojiSpeakSet() {
    final set = state.emojiSpeakSet;
    if (set == null || set.isEmpty) return;
    if (state.emojiSpeakSetConsumed || state.emojiSpeakLocalActive) return;
    final first = set.first;
    state = state.copyWith(
      emojiSpeakLocalActive: true,
      emojiSpeakSetConsumed: true,
      pendingEmojiSpeakSetStart: false,
      emojiSpeakSetIndex: 0,
      emojiSpeak: first,
      expectedSpeech: first.answer,
      expectsUserSpeech: true,
      lessonAnswerRevealed: false,
      emojiSpeakRevealed: false,
      emojiSpeakFailCount: 0,
      emojiSpeakNeedsRetry: false,
      characterState: ChatCharacterState.idle,
      clearLastTranscript: true,
      clearError: true,
    );
  }

  Future<void> _advanceLocalEmojiSpeakAfterSuccess() async {
    final set = state.emojiSpeakSet;
    if (set == null || set.isEmpty || !state.emojiSpeakLocalActive) {
      await _sendLessonOrSimulationTurn(_tapToContinueText);
      return;
    }

    final nextIndex = state.emojiSpeakSetIndex + 1;
    if (nextIndex < set.length) {
      final next = set[nextIndex];
      state = state.copyWith(
        emojiSpeakSetIndex: nextIndex,
        emojiSpeak: next,
        expectedSpeech: next.answer,
        expectsUserSpeech: true,
        lessonAnswerRevealed: false,
        emojiSpeakRevealed: false,
        emojiSpeakFailCount: 0,
        emojiSpeakNeedsRetry: false,
        characterState: ChatCharacterState.idle,
        clearLastTranscript: true,
      );
      _clearAiSpeakLatencyTracking();
      return;
    }

    // Finished all puzzles — signal Pattern Challenge (not plain Continue).
    // Replace the stale Intro bubble so the UI does not flash "ทายคำศัพท์" again.
    state = state.copyWith(
      emojiSpeakLocalActive: false,
      clearEmojiSpeak: true,
      clearEmojiSpeakSet: true,
      lessonAnswerRevealed: false,
      emojiSpeakRevealed: false,
      emojiSpeakFailCount: 0,
      emojiSpeakNeedsRetry: false,
      expectsUserSpeech: true,
      clearExpectedSpeech: true,
      characterState: ChatCharacterState.thinking,
      clearLastTranscript: true,
      currentTurn: const ChatTurn(
        speaker: ChatSpeaker.ai,
        textEn: 'Nice! Next up — short sentences.',
        textTh: 'เยี่ยมครับ! ต่อไปฝึกประโยคสั้นๆ กันต่อเลย...',
      ),
    );
    try {
      await _sendLessonOrSimulationTurn(_emojiSpeakCompleteText);
    } catch (e) {
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error: _formatError(e),
      );
    }
  }

  /// Local Emoji Speak gate: stay on the same word when wrong; only advance
  /// on a clear match or after max misses (auto-reveal).
  /// Returns true when the turn was handled without calling the lesson API.
  Future<bool> _tryHandleEmojiSpeakLocally(String transcript) async {
    final prompt = state.emojiSpeak;
    if (prompt == null || !state.expectsUserSpeech || !_isLesson) {
      return false;
    }

    final answer = prompt.answer.trim();
    if (answer.isEmpty) return false;

    if (matchesEmojiSpeakAnswer(transcript, answer)) {
      state = state.copyWith(
        lastTranscript: transcript,
        // Local batch: record here. API path records inside _sendLessonOrSimulationTurn.
        conversationHistory: state.emojiSpeakLocalActive
            ? _historyAppending([
                ChatTurn(speaker: ChatSpeaker.user, textEn: transcript),
              ])
            : state.conversationHistory,
        emojiSpeakNeedsRetry: false,
        characterState: ChatCharacterState.idle,
      );
      unawaited(_playbackService.playSuccessSfx());
      if (state.emojiSpeakLocalActive) {
        await _advanceLocalEmojiSpeakAfterSuccess();
      } else {
        state = state.copyWith(characterState: ChatCharacterState.thinking);
        await _sendLessonOrSimulationTurn(answer);
      }
      return true;
    }

    final nextFails = state.emojiSpeakFailCount + 1;
    if (nextFails >= _emojiSpeakMaxFails) {
      // Same as ขอเฉลย after two misses — reveal and advance.
      _playbackService.playWrongWarningHapticCue();
      state = state.copyWith(
        emojiSpeakFailCount: nextFails,
        emojiSpeakRevealed: true,
        lessonAnswerRevealed: true,
        emojiSpeakNeedsRetry: false,
        lastTranscript: transcript,
      );
      await _playbackService.stop();
      _playbackService.playTurn(
        textEn: answer,
        textTh: '',
        ttsModeOverride: _sessionTtsOverride,
        onPhaseChanged: _onPlaybackPhaseChanged,
        onTtsError: _onTtsError,
        onComplete: () {
          unawaited(_advanceAfterEmojiReveal(answer));
        },
      );
      return true;
    }

    _playbackService.playWrongWarningHapticCue();
    state = state.copyWith(
      emojiSpeakFailCount: nextFails,
      emojiSpeakNeedsRetry: true,
      lastTranscript: transcript,
      characterState: ChatCharacterState.idle,
      clearError: true,
    );
    return true;
  }

  /// Highlight an emojiChoice or multi guidedSpeaking option for STT bias
  /// (does not submit speech).
  void selectEmojiChoice(int index) {
    if (!state.expectsUserSpeech) return;
    if (state.characterState == ChatCharacterState.listening ||
        state.characterState == ChatCharacterState.preparingMic ||
        state.characterState == ChatCharacterState.thinking) {
      return;
    }

    final guided = state.guidedSpeaking;
    if (guided != null && guided.hasMultipleOptions) {
      if (index < 0 || index >= guided.options.length) return;
      state = state.copyWith(selectedEmojiChoiceIndex: index);
      return;
    }

    final choice = state.emojiChoice;
    if (choice == null) return;
    if (index < 0 || index >= choice.options.length) return;
    state = state.copyWith(selectedEmojiChoiceIndex: index);
  }

  /// Reveal the Emoji Speak answer (ขอเฉลย), TTS it, then advance as if spoken.
  Future<void> revealEmojiSpeakAnswer() async {
    final prompt = state.emojiSpeak;
    if (prompt == null || !state.expectsUserSpeech) return;
    if (state.sessionId == null || !_isLesson) return;
    if (state.emojiSpeakRevealed) return;
    if (state.isEndingSession ||
        _simulationTaskComplete ||
        state.simulationSessionComplete ||
        state.characterState == ChatCharacterState.thinking ||
        state.characterState == ChatCharacterState.listening ||
        state.characterState == ChatCharacterState.preparingMic) {
      return;
    }

    final answer = prompt.answer.trim();
    if (answer.isEmpty) return;

    await _playbackService.stop();
    state = state.copyWith(
      emojiSpeakRevealed: true,
      lessonAnswerRevealed: true,
      lastTranscript: answer,
      clearError: true,
    );

    _playbackService.playTurn(
      textEn: answer,
      textTh: '',
      ttsModeOverride: _sessionTtsOverride,
      onPhaseChanged: _onPlaybackPhaseChanged,
      onTtsError: _onTtsError,
      onComplete: () {
        unawaited(_advanceAfterEmojiReveal(answer));
      },
    );
  }

  Future<void> _advanceAfterEmojiReveal(String answer) async {
    if (state.sessionId == null) return;
    if (_simulationTaskComplete || state.simulationSessionComplete) return;

    if (state.emojiSpeakLocalActive) {
      await _advanceLocalEmojiSpeakAfterSuccess();
      return;
    }

    state = state.copyWith(characterState: ChatCharacterState.thinking);
    try {
      await _sendLessonOrSimulationTurn(answer);
    } catch (e) {
      state = state.copyWith(
        characterState: ChatCharacterState.idle,
        error: _formatError(e),
      );
    }
  }

  /// Show the target English immediately so the learner can say it.
  Future<void> revealLessonAnswer() async {
    if (state.emojiSpeak != null && state.expectsUserSpeech) {
      await revealEmojiSpeakAnswer();
      return;
    }
    if (!state.expectsUserSpeech || !_isLesson) return;
    if (state.lessonAnswerRevealed) return;
    if (state.isEndingSession ||
        _simulationTaskComplete ||
        state.simulationSessionComplete ||
        state.characterState == ChatCharacterState.thinking ||
        state.characterState == ChatCharacterState.listening ||
        state.characterState == ChatCharacterState.preparingMic) {
      return;
    }

    final answer = state.revealableLessonAnswer?.trim();
    if (answer == null || answer.isEmpty) return;

    await _playbackService.stop();
    state = state.copyWith(
      lessonAnswerRevealed: true,
      selectedEmojiChoiceIndex:
          _optionIndexMatchingAnswer(answer) ?? state.selectedEmojiChoiceIndex,
      clearError: true,
    );

    _playbackService.playTurn(
      textEn: answer,
      textTh: '',
      ttsModeOverride: _sessionTtsOverride,
      onPhaseChanged: _onPlaybackPhaseChanged,
      onTtsError: _onTtsError,
      onComplete: () {
        if (!state.lessonAnswerRevealed || !state.expectsUserSpeech) return;
        if (state.isEndingSession || state.simulationSessionComplete) return;
        state = state.copyWith(characterState: ChatCharacterState.idle);
      },
    );
  }

  int? _optionIndexMatchingAnswer(String answer) {
    final needle = answer.trim().toLowerCase();
    if (needle.isEmpty) return null;

    final guided = state.guidedSpeaking;
    if (guided != null && guided.hasMultipleOptions) {
      for (var i = 0; i < guided.options.length; i++) {
        if (guided.options[i].speak.trim().toLowerCase() == needle) return i;
      }
    }

    final choice = state.emojiChoice;
    if (choice != null) {
      for (var i = 0; i < choice.options.length; i++) {
        if (choice.options[i].speak.trim().toLowerCase() == needle) return i;
      }
    }
    return null;
  }

  String _formatError(Object e) => formatChatRoomError(
        e,
        showDebug: _ref.read(chatDebugLogsProvider),
      );

  void toggleTranslation() {
    // Thai teaching mode: textEn is usually already Thai — keep subtitle locked,
    // except Watch & Listen scenes / English AI Conversation (English bubble + Thai sub).
    if (_isLesson && !_isEnglishTeaching && !_allowsThaiSubtitleOverride) {
      return;
    }

    final enabled = !state.showTranslation;
    state = state.copyWith(showTranslation: enabled);
    // Free Talk / Final Interview keep subtitles session-local — don't overwrite global prefs.
    if (topicId != AppConstants.freeTalkTopicId && !_isScenario) {
      _ref
          .read(sharedPreferencesProvider)
          .setBool(AppConstants.subtitleEnabledKey, enabled);
    }
    unawaited(
      _analytics.log(
        AnalyticsEvents.subtitleToggled,
        {AnalyticsParams.enabled: enabled},
      ),
    );
  }

  bool get _allowsThaiSubtitleOverride {
    final turn = state.currentTurn;
    if (turn == null) return false;
    if (turn.scene?.lines.isNotEmpty == true) return true;
    return englishPrimaryWithThaiSub(turn);
  }

  void toggleThaiMix() {
    state = state.copyWith(thaiMixEnabled: !state.thaiMixEnabled);
  }

  Future<HintsLoadResult> loadHints() async {
    if (_isSimulation) {
      final sim = state.simulationConfig;
      final authored = sim == null
          ? const <HintOption>[]
          : conversationExpectedHints(sim, state.checkpointStates);
      if (authored.isNotEmpty) {
        state = state.copyWith(hints: authored, clearError: true);
        return HintsLoadResult(hints: authored);
      }
    }

    final sessionId = await _waitForSessionId();
    if (sessionId == null) {
      return const HintsLoadResult(
        hints: [],
        error: 'กำลังเตรียมห้องสนทนา ลองอีกครั้งในอีกสักครู่นะ',
      );
    }

    try {
      final hints = await _chatRepo.getHints(sessionId: sessionId);
      final resolved = hints.isNotEmpty ? hints : _fallbackHints;
      if (_isScenario && hints.isNotEmpty) {
        final scenarioId = state.scenarioConfig?.id;
        if (scenarioId != null) {
          _scenarioHintsUsed += 1;
          final goalId = _nextIncompleteScenarioGoalId();
          unawaited(
            _analytics.log(
              AnalyticsEvents.scenarioHintUsed,
              {
                AnalyticsParams.scenarioId: scenarioId,
                if (goalId != null) AnalyticsParams.goalId: goalId,
                AnalyticsParams.hintLevel: _scenarioHintsUsed,
              },
            ),
          );
        }
      }
      state = state.copyWith(hints: resolved, clearError: true);
      return HintsLoadResult(hints: resolved);
    } catch (e) {
      debugPrint('loadHints failed: $e');
      state = state.copyWith(hints: _fallbackHints, clearError: true);
      return HintsLoadResult(
        hints: _fallbackHints,
        error: _formatError(e),
      );
    }
  }

  /// Authored cue for the next open mission goal, shown above the mic.
  String? get nextGoalCueTh {
    final sim = state.simulationConfig;
    if (!_isSimulation || sim == null || sim.goalHints.isEmpty) return null;
    if (!state.expectsUserSpeech || state.simulationSessionComplete)
      return null;
    for (var i = 0; i < sim.successCriteria.length; i++) {
      if (state.checkpointStates[sim.successCriteria[i]] == true) continue;
      if (i >= sim.goalHints.length) return null;
      return sim.goalHints[i]?.cueTh;
    }
    return null;
  }

  Future<String?> _waitForSessionId() async {
    if (state.sessionId != null) return state.sessionId;

    for (var attempt = 0; attempt < 12; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (state.sessionId != null) return state.sessionId;
    }
    return null;
  }

  void selectHint(HintOption hint) {
    state = state.copyWith(selectedHint: hint);
  }

  /// Lesson ended via "I already know this" → count it as finished.
  bool _markCompleteOnEnd = false;

  void requestEndSession({bool markComplete = false}) {
    if (state.isEndingSession || state.sessionId == null) return;
    if (markComplete && _isLesson) _markCompleteOnEnd = true;
    _chatBgmAllowed = false;
    unawaited(_ref.read(freeTalkBgmServiceProvider).stop());

    if (_isFreeTalk) {
      unawaited(completeSessionForReport());
      return;
    }

    // Intro / timed legacy chats: expire and let [ChatRoomScreen] listener navigate.
    final expireViaListener = !_isStructuredExchange;
    if (expireViaListener) {
      _sessionTimer?.cancel();
      unawaited(_playbackService.stop());
      state = state.copyWith(
        isEndingSession: true,
        remainingTime: Duration.zero,
      );
      return;
    }

    state = state.copyWith(isEndingSession: true);
    unawaited(endSession());
  }

  /// Free Talk: stop audio, end the API session once, then signal report navigation.
  Future<void> completeSessionForReport() async {
    if (_completingSession ||
        state.reportNavigationSessionId != null ||
        state.sessionId == null) {
      return;
    }
    _completingSession = true;
    _sessionTimer?.cancel();
    state = state.copyWith(isEndingSession: true);
    await _playbackService.stop();

    final sessionId = state.sessionId!;
    await endSession();

    if (_disposed) return;
    _completingSession = false;
    state = state.copyWith(
      isEndingSession: false,
      reportNavigationSessionId: sessionId,
    );
  }

  void clearReportNavigation() {
    state = state.copyWith(clearReportNavigation: true);
  }

  Future<EndSessionResult> endSession() async {
    _sessionTimer?.cancel();
    await _playbackService.stop(resetCloudTtsFallback: true);
    _logConversationFinished();

    final sessionId = state.sessionId;
    EndSessionResult? result;
    if (sessionId != null) {
      try {
        result = await _sessionRepo
            .endSession(
              sessionId,
              speakingMetrics: _collectsSpeakingMetrics
                  ? _speakingMetrics.toPayload()
                  : null,
              markComplete: _markCompleteOnEnd,
            )
            .timeout(const Duration(seconds: 15));
      } catch (_) {
        // Non-blocking — report screen can retry via GET fallback.
      }
    }

    if (_isStructuredExchange) {
      state = state.copyWith(
        simulationSessionComplete: true,
        isEndingSession: false,
      );
    } else {
      state = state.copyWith(
        remainingTime: Duration.zero,
        isEndingSession: false,
      );
    }
    return result ?? const EndSessionResult();
  }

  /// Ends the level test where it is. The level the API could tell from the
  /// answers so far, or null.
  Future<Map<String, dynamic>?> finishPlacementEarly() async {
    final sessionId = state.sessionId;
    if (sessionId == null || !_isPlacement) return null;
    state = state.copyWith(isEndingSession: true);
    await _playbackService.stop(resetCloudTtsFallback: true);
    try {
      final result = await _sessionRepo
          .endSession(sessionId, finishEarly: true)
          .timeout(const Duration(seconds: 15));
      return result.placementResult;
    } catch (_) {
      return null;
    }
  }

  void setFetchingReport(bool value) {
    state = state.copyWith(isFetchingReport: value);
  }

  Future<void> abandonSession() async {
    _chatBgmAllowed = false;
    _startedLaunchKey = null;
    _completingSession = false;
    _sessionTimer?.cancel();
    _introCompleteTimer?.cancel();
    _cancelSimulationCompleteFallback();
    // Stop classroom BGM before cutting TTS — playback onComplete can otherwise
    // call [_startChatBgmIfNeeded] and restart music after Leave.
    await _ref.read(freeTalkBgmServiceProvider).stop();
    await _playbackService.stop(resetCloudTtsFallback: true);
    if (!mounted) return;
    state = const ChatRoomState(isLoading: false);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void clearTtsDebugMessage() {
    state = state.copyWith(clearTtsDebugMessage: true);
  }

  RoleplayNpcPrompt? _resolveRoleplayNpc({
    required TurnExchangeResponse response,
    required bool leavingIntro,
  }) {
    if (response.isTaskComplete) return null;

    RoleplayNpcPrompt ensureObjective(RoleplayNpcPrompt npc) {
      final objective = npc.objective?.trim();
      if (objective != null && objective.isNotEmpty) return npc;
      final existing = state.roleplayNpc?.objective?.trim();
      if (existing != null && existing.isNotEmpty) {
        return RoleplayNpcPrompt(
          emoji: npc.emoji,
          name: npc.name,
          objective: existing,
        );
      }
      final lessonId = _lessonId;
      final fallback = switch (lessonId) {
        'ee_around_town_convenience' => 'Ask for directions to a place.',
        'ee_around_town_shopping' =>
          "Say what you're looking for and the size.",
        'ee_around_town_restaurant' => 'Order food and a drink.',
        'ee_around_town_coffee' => 'Order a coffee — type and hot or iced.',
        'ee_around_town_airport' => 'Check in and show your passport.',
        'ee_around_town_pharmacy' => "Say what's wrong and ask for help.",
        _ => null,
      };
      if (fallback == null) return npc;
      return RoleplayNpcPrompt(
        emoji: npc.emoji,
        name: npc.name,
        objective: fallback,
      );
    }

    if (response.roleplayNpc != null) {
      return ensureObjective(response.roleplayNpc!);
    }
    final intro = response.roleplayIntro;
    if (intro != null) {
      final name = intro.npcName?.trim();
      return ensureObjective(
        RoleplayNpcPrompt(
          emoji: intro.npcEmoji,
          name: (name != null && name.isNotEmpty) ? name : intro.npcLabel,
        ),
      );
    }
    if (leavingIntro) {
      final lessonId = _lessonId;
      final fallbackNpc = switch (lessonId) {
        'ee_around_town_shopping' => const RoleplayNpcPrompt(
            emoji: '👩',
            name: 'Shop Assistant',
            objective: "Say what you're looking for and the size.",
          ),
        'ee_around_town_restaurant' => const RoleplayNpcPrompt(
            emoji: '👩‍🍳',
            name: 'Server',
            objective: 'Order food and a drink.',
          ),
        'ee_around_town_coffee' => const RoleplayNpcPrompt(
            emoji: '🧔',
            name: 'Barista',
            objective: 'Order a coffee — type and hot or iced.',
          ),
        'ee_around_town_airport' => const RoleplayNpcPrompt(
            emoji: '👩‍💼',
            name: 'Check-in Agent',
            objective: 'Check in and show your passport.',
          ),
        'ee_around_town_pharmacy' => const RoleplayNpcPrompt(
            emoji: '👨‍⚕️',
            name: 'Pharmacist',
            objective: "Say what's wrong and ask for help.",
          ),
        _ => const RoleplayNpcPrompt(
            emoji: '👨',
            name: 'Local Guide',
            objective: 'Ask for directions to a place.',
          ),
      };
      return ensureObjective(state.roleplayNpc ?? fallbackNpc);
    }
    final existing = state.roleplayNpc;
    if (existing != null &&
        _looksLikeActiveRoleplayStaffLine(response.aiResponse)) {
      return ensureObjective(existing);
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionTimer?.cancel();
    _cancelIntroTurn1Timeout();
    _cancelIntroTurn2Timeout();
    _introCompleteTimer?.cancel();
    _cancelSimulationCompleteFallback();
    _cancelTurnThinkingTimeout();
    _teardownTeacherLipSync();
    _playbackService.stop();
    super.dispose();
  }
}

/// English bubble + Thai `textTh` (AI Conversation / Around Town roleplay) —
/// unlocks Thai Subtitle in Thai teaching mode.
bool englishPrimaryWithThaiSub(ChatTurn? turn) {
  if (turn == null) return false;
  if (turn.scene?.lines.isNotEmpty == true) return false;
  final th = turn.textTh?.trim() ?? '';
  if (th.isEmpty) return false;
  final text = turn.textEn;
  // Known staff roleplay lines — unlock CC even if the model briefly mashed Thai praise.
  if (_containsAroundTownStaffLine(text)) return true;
  final thaiCount = RegExp(r'[\u0E00-\u0E7F]').allMatches(text).length;
  final latinCount = RegExp(r'[A-Za-z]').allMatches(text).length;
  return latinCount >= 3 && latinCount > thaiCount * 2;
}

bool _containsAroundTownStaffLine(String text) {
  final lower = text.toLowerCase();
  const phrases = [
    'can i help you?',
    'what size?',
    "it's twenty dollars.",
    'are you ready to order?',
    'anything to drink?',
    'i recommend the chicken.',
    'what can i get for you?',
    'what type of coffee?',
    'hot or iced?',
    'sure!',
    'hello!',
    'yes?',
    'go straight and turn left.',
    "you're welcome!",
  ];
  return phrases.any(lower.contains);
}

/// Staff lines that mean "still in roleplay" — persist NPC heroes card if the
/// API omits roleplayNpc once. Excludes post-roleplay closes like shopping
/// "It's twenty dollars." (Teacher Pattern / Celebrate should clear chrome).
bool _looksLikeActiveRoleplayStaffLine(String? textEn) {
  final raw = textEn?.trim() ?? '';
  if (raw.isEmpty) return false;
  final key = raw
      .toLowerCase()
      .replaceAll(RegExp(r'[.!?]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  const active = {
    'can i help you',
    'what size',
    'are you ready to order',
    'anything to drink',
    'what can i get for you',
    'what type of coffee',
    'hot or iced',
    'sure',
    'hello',
    'yes',
    "you're welcome",
    'youre welcome',
    'have a nice day',
    'have a good day',
    'go straight and turn left',
  };
  if (active.contains(key)) return true;
  // Explore City directions mid-roleplay.
  if (key.startsWith('sure') && key.contains('go straight')) return true;
  if (key.contains('go straight') || key.contains('turn left')) return true;
  return false;
}

final mouthSyncControllerProvider = ChangeNotifierProvider.autoDispose
    .family<MouthSyncController, String>((ref, topicId) {
  final controller = MouthSyncController();
  ref.onDispose(controller.dispose);
  return controller;
});

final chatRoomProvider = StateNotifierProvider.autoDispose
    .family<ChatRoomNotifier, ChatRoomState, String>((ref, topicId) {
  return ChatRoomNotifier(ref, topicId);
});

/// Shared API / network error text for chat and mission entry flows.
String formatChatRoomError(Object e, {required bool showDebug}) {
  if (e is TimeoutException) {
    return showDebug
        ? 'TimeoutException: $e'
        : 'ครูพี่บีตอบช้าเกินไป ลองกดไมค์พูดอีกครั้งนะ';
  }
  if (e is ApiException) {
    if (e.message.contains('PLACEMENT_MONTHLY_LIMIT')) {
      return 'เดือนนี้วัดระดับแล้ว ลองใหม่เดือนหน้านะ';
    }
    final locked = _lockedContentUserMessage(e.message);
    if (locked != null) return locked;
    if (showDebug && e.debugDetail != null) {
      debugPrint('Chat API error: ${e.displayMessage}');
      return e.displayMessage;
    }
    return e.message;
  }
  if (e is SttException) {
    return showDebug ? '$e' : e.message;
  }
  if (e is DioException) {
    final nested = e.error;
    if (nested is ApiException) {
      final locked = _lockedContentUserMessage(nested.message);
      if (locked != null) return locked;
      if (showDebug && nested.debugDetail != null) {
        debugPrint('Chat API error: ${nested.displayMessage}');
        return nested.displayMessage;
      }
      return nested.message;
    }
    final msg = e.message;
    if (showDebug) return msg ?? e.toString();
    if (msg != null && msg.isNotEmpty) return msg;
  }
  return e.toString();
}

/// Adventure / lesson progression lock — not a Pro paywall.
String? _lockedContentUserMessage(String message) {
  final lower = message.toLowerCase();
  if (lower.contains('series locked') || lower.contains('lesson locked')) {
    return 'บทนี้ยังไม่ปลดล็อก — เล่นบทก่อนหน้าให้จบก่อนนะ';
  }
  return null;
}
