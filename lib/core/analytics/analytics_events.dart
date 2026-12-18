abstract final class AnalyticsEvents {
  // User Lifecycle
  static const appOpen = 'app_open';
  static const firstOpen = 'first_open';
  static const sessionStart = 'session_start';
  static const sessionEnd = 'session_end';

  // Onboarding
  static const onboardingStarted = 'onboarding_started';
  static const onboardingStartClicked = 'onboarding_start_clicked';
  static const onboardingSignInClicked = 'onboarding_sign_in_clicked';
  static const onboardingCompleted = 'onboarding_completed';
  static const onboardingAcquisitionSource = 'onboarding_acquisition_source';
  static const onboardingAboutYou = 'onboarding_about_you';
  static const onboardingV2StepViewed = 'onboarding_v2_step_viewed';
  static const placementTestStarted = 'placement_test_started';
  static const placementTestCompleted = 'placement_test_completed';
  static const userTurn1Completed = 'user_turn_1_completed';
  static const userTurn2Completed = 'user_turn_2_completed';

  // Home
  static const homeViewed = 'home_viewed';
  static const missionCardClicked = 'mission_card_clicked';
  static const categoryOpened = 'category_opened';
  static const categorySelected = 'category_selected';

  // Mission
  static const missionStarted = 'mission_started';
  static const missionCompleted = 'mission_completed';
  static const missionAbandoned = 'mission_abandoned';

  // Interactive scenario (Foundation Path Finale)
  static const scenarioStarted = 'scenario_started';
  static const scenarioGoalCompleted = 'scenario_goal_completed';
  static const scenarioHintUsed = 'scenario_hint_used';
  static const scenarioAttempt = 'scenario_attempt';
  static const scenarioCompleted = 'scenario_completed';
  static const scenarioAbandoned = 'scenario_abandoned';

  // Lesson
  static const lessonCardClicked = 'lesson_card_clicked';
  static const lessonStarted = 'lesson_started';
  static const lessonStepCompleted = 'lesson_step_completed';
  static const lessonRetry = 'lesson_retry';
  static const lessonCompleted = 'lesson_completed';
  static const continueLearningClicked = 'continue_learning_clicked';
  static const lessonNextStarted = 'lesson_next_started';

  // Free Talk
  static const freeTalkCardClicked = 'free_talk_card_clicked';
  static const freeTalkStarted = 'free_talk_started';
  static const freeTalkCompleted = 'free_talk_completed';
  static const freeTalkAbandoned = 'free_talk_abandoned';

  // Conversation
  static const conversationStarted = 'conversation_started';
  static const conversationFinished = 'conversation_finished';

  // Voice
  static const micPressed = 'mic_pressed';
  static const userSpoke = 'user_spoke';
  static const teacherSpoke = 'teacher_spoke';

  /// User released mic → first AI TTS audio (perceived response time).
  static const aiSpeakLatency = 'ai_speak_latency';

  // Feature Usage
  static const hintClicked = 'hint_clicked';
  static const subtitleToggled = 'subtitle_toggled';
  static const pronunciationReplay = 'pronunciation_replay';

  // Result
  static const resultViewed = 'result_viewed';

  // Streak
  static const streakIncreased = 'streak_increased';

  // Errors
  static const apiError = 'api_error';
  static const appError = 'app_error';
  static const sttError = 'stt_error';
  /// Transcribed OK (denominator for the STT error rate).
  static const sttOk = 'stt_ok';
  /// Not sent to STT: the take was too short or silent on the device.
  static const sttSkipped = 'stt_skipped';
  static const sttFallbackUsed = 'stt_fallback_used';

  /// User actually saw an error (snackbar, dialog, retry screen).
  static const errorShown = 'error_shown';

  // Referral
  static const referralAttributionFound = 'referral_attribution_found';
  static const referralCodeViewed = 'referral_code_viewed';
  static const referralClaimed = 'referral_claimed';
  static const referralClaimFailed = 'referral_claim_failed';
  static const referralSkipped = 'referral_skipped';
  static const referralInviteViewed = 'referral_invite_viewed';
  static const referralShare = 'referral_share';
  static const referralRewardViewed = 'referral_reward_viewed';

  // Path tutorial (first Path visit after onboarding)
  static const pathTutorialStepViewed = 'path_tutorial_step_viewed';
  static const pathTutorialSkipped = 'path_tutorial_skipped';
  static const pathTutorialCompleted = 'path_tutorial_completed';

  /// Left a lesson before it finished (last tutor step + turns so far).
  static const lessonAbandoned = 'lesson_abandoned';

  /// First answer to the OS microphone prompt (granted 1 / 0).
  static const micPermissionResult = 'mic_permission_result';

  /// The "not enough bananas" sheet was shown.
  static const outOfBananasViewed = 'out_of_bananas_viewed';

  static const weeklyReportOpened = 'weekly_report_opened';
  static const weeklyReportCtaClicked = 'weekly_report_cta_clicked';
  static const weeklyReportShared = 'weekly_report_shared';
}

abstract final class AnalyticsParams {
  static const appVersion = 'app_version';
  static const platform = 'platform';
  static const language = 'language';
  static const level = 'level';
  static const durationSec = 'duration_sec';
  static const latencyMs = 'latency_ms';
  static const latencySec = 'latency_sec';
  static const sttMs = 'stt_ms';
  /// Length of the recorded take (ms) on STT events.
  static const audioMs = 'audio_ms';
  /// Loudest level of the take (dBFS, rounded) on STT events.
  static const peakDb = 'peak_db';
  static const sttSec = 'stt_sec';
  static const responseMs = 'response_ms';
  static const responseSec = 'response_sec';
  static const sessionType = 'session_type';
  static const topicId = 'topic_id';
  static const missionId = 'mission_id';
  static const scenarioId = 'scenario_id';
  static const scenarioMode = 'mode';
  static const goalId = 'goal_id';
  static const hintLevel = 'hint_level';
  static const assessmentTier = 'assessment_tier';
  static const goalsDone = 'goals_done';
  static const hintsUsed = 'hints_used';
  static const attempts = 'attempts';
  static const lessonId = 'lesson_id';
  static const chapterId = 'chapter_id';
  static const step = 'step';
  static const index = 'index';
  static const total = 'total';
  static const plan = 'plan';
  static const retryCount = 'retry_count';
  static const from = 'from';
  static const to = 'to';
  static const category = 'category';
  static const difficulty = 'difficulty';
  static const bananaCost = 'banana_cost';
  static const conversationSec = 'conversation_sec';
  static const completion = 'completion';
  static const turnCount = 'turn_count';
  static const granted = 'granted';
  static const languageLevel = 'language_level';
  static const durationMinutes = 'duration_minutes';
  static const enabled = 'enabled';
  static const score = 'score';
  static const xp = 'xp';
  static const seed = 'seed';
  static const streakDays = 'streak_days';
  static const statusCode = 'status_code';
  static const path = 'path';
  static const method = 'method';
  static const errorType = 'error_type';
  static const message = 'message';
  static const source = 'source';
  static const detail = 'detail';
  static const fatal = 'fatal';
  static const errorWhere = 'error_where';
  static const gender = 'gender';
  static const ageRange = 'age_range';
  static const channel = 'channel';
  static const reason = 'reason';
  static const provider = 'provider';
  static const keyId = 'key_id';
  static const didFallback = 'did_fallback';
  static const forcedDebug = 'forced_debug';
  static const segment = 'segment';
  static const templateId = 'template_id';
}

abstract final class AnalyticsUserProperties {
  /// Level Test band (Seed … B1) or `none`.
  static const placementBand = 'placement_band';

  /// `guest` or `signed_in`.
  static const accountType = 'account_type';

  /// Subscription tier name (free / pro / pro_max).
  static const plan = 'plan';
  static const acquisitionSource = 'acquisition_source';
  static const acquisitionDetail = 'acquisition_detail';
  static const surveyGender = 'survey_gender';
  static const surveyAgeRange = 'survey_age_range';
}
