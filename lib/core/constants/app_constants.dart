abstract final class AppConstants {
  static const sessionDurationMinutes = 5;
  static const mockAiThinkingDelayMs = 1500;
  static const mockSpeakingDurationMs = 2500;
  static const streakPrefsKey = 'daily_streak_days';
  static const lastSessionDateKey = 'last_session_date';
  static const onboardingCompletedKey = 'onboarding_completed';
  static const onboardingCompletedDateKey = 'onboarding_completed_date';

  /// Local-only: Path tutorial overlay has been skipped or finished.
  static const pathTutorialDoneKey = 'path_tutorial_done';

  /// Debug: play the Path tutorial once even if already done.
  static const pathTutorialDebugReplayKey = 'path_tutorial_debug_replay';

  /// Local-only: set when onboarding's Level Test sends an A2 / B1 learner to
  /// Games; cleared when they dismiss the "above our course" card. Retests
  /// from Growth never set it.
  static const gamesAboveCourseIntroPendingKey =
      'games_above_course_intro_pending';
  static const selfReportedEnglishLevelKey = 'self_reported_english_level';
  static const acquisitionSourceKey = 'acquisition_source';
  static const acquisitionDetailKey = 'acquisition_detail';
  static const surveyGenderKey = 'survey_gender';
  static const surveyAgeRangeKey = 'survey_age_range';
  static const englishTalkingTeacherKey = 'english_talking_teacher';
  static const postOnboardingHomeRouteKey = 'post_onboarding_home_route';
  static const userDisplayNameKey = 'user_display_name';

  /// Nickname / display name cap (onboarding + edit profile + API).
  static const displayNameMaxLength = 16;
  static const bananaBalanceKey = 'banana_balance';
  static const freeBananaBalanceKey = 'free_banana_balance';
  static const xpBalanceKey = 'xp_balance';
  static const dailyMissionUsedDateKey = 'daily_mission_used_date';
  static const dailySpeakCompletedDateKey = 'daily_speak_completed_date';
  static const dailySpeakDismissedDateKey = 'daily_speak_dismissed_date';
  static const dailySpeakCountKey = 'daily_speak_count';
  static const nextMissionQueueIndexKey = 'next_mission_queue_index';
  static const anonymousUserIdKey = 'anonymous_user_id';
  static const authSessionIdKey = 'auth_session_id';
  static const defaultBananaBalance = 0;
  static const defaultXpBalance = 0;
  static const debugBananaRefillAmount = 2;
  static const ttsModeKey = 'tts_mode';
  static const apiEnvironmentKey = 'api_environment';
  static const teacherHybridSpeechKey = 'teacher_hybrid_speech';
  static const chatDebugLogsKey = 'chat_debug_logs';
  static const lipSyncSpeakingLoopDebugKey = 'lip_sync_speaking_loop_debug';
  static const lipSyncSpeakingLoopDebugDefault = false;
  static const debugUnlockAllLessonsKey = 'debug_unlock_all_lessons';
  static const debugForceGcpSttKey = 'debug_force_gcp_stt';
  static const debugFoundationPathMapKey = 'debug_foundation_path_map';
  static const debugFoundationPathMapDefault = true;
  static const homeFeaturedSeriesIdKey = 'homeFeaturedSeriesId';
  static const contentLocaleKey = 'content_locale';

  /// Lesson UI: `v1` or `v2` (chapters 1–2). Unset defaults to v2 on staging.
  static const uiVersionKey = 'ui_version';
  static const lessonTeachingLanguageKey = 'lesson_teaching_language';
  static const subtitleEnabledKey = 'subtitle_enabled';
  static const voiceSpeedKey = 'voice_speed';
  static const lessonBgmEnabledKey = 'lesson_bgm_enabled';
  static const deviceTtsVoiceEnKey = 'device_tts_voice_en';
  static const deviceTtsVoiceThKey = 'device_tts_voice_th';
  static const settingsDebugUnlockedKey = 'settings_debug_unlocked';
  static const userAvatarIdKey = 'user_avatar_id';
  static const unlockedAvatarIdsKey = 'unlocked_avatar_ids';
  static const bananaSeedBalanceKey = 'banana_seed_balance';
  static const skipWarmupIntroKey = 'skip_warmup_intro';
  static const analyticsFirstOpenLoggedKey = 'analytics_first_open_logged';
  static const rateAppPromptedKey = 'rate_app_prompted';

  /// Permanently hide the pre-result feedback prompt (Skip does not set this).
  static const feedbackPromptDisabledKey = 'feedback_prompt_disabled';

  /// Lesson star-rating screen has been shown once (any lesson).
  static const lessonRatingShownKey = 'lesson_rating_shown';
  static const rateAppMinStreakDays = 3;

  /// Foundation lesson 1 — always show the feedback prompt if not disabled.
  static const foundationFirstLessonId = 'greetings';
  static const notificationPermissionPromptedKey =
      'notification_permission_prompted';
  static const reminderSlotKey = 'onboarding_v2_reminder_slot';
  static const aiPolicyAcceptedKey = 'ai_policy_accepted';
  static const defaultSimulationId = 'coffee_order_easy';
  static const simulationTopicPrefix = 'simulation:';
  static const lessonTopicPrefix = 'lesson:';
  static const scenarioTopicPrefix = 'scenario:';
  static const freeTalkLanguageLevelKey = 'free_talk_language_level';
  static const freeTalkDurationKey = 'free_talk_duration';
  static const learnCardExpansionKey = 'learn_card_expansion_v1';
  static const selectedLearnCourseTabKey = 'selected_learn_course_tab_v1';
  static const freeTalkTopicId = 'free_talk';

  /// Design: 1 banana per 5 minutes of Free Talk.
  static const freeTalkMinutesPerBanana = 5;
  static const freeTalkBananaPerBlock = 1;
  static const freeTalkTeacherAsset =
      'assets/images/learn/free_talk_teacher_v5.png';
  static const freeTalkCoverAsset = 'assets/images/learn/free_talk_cover.webp';
  static const freeTalkHeroBgAsset =
      'assets/images/learn/free_talk_hero_bg.webp';
  static const lessonClassroomBgAsset =
      'assets/images/learn/lesson_classroom_bg.webp';
  static const scenarioRooftopBgAsset =
      'assets/images/learn/scenario/final_interview_rooftop_bg.jpg';
  static const scenarioNinaBgAsset =
      'assets/images/learn/scenario/a2_c08n10_nina_chat_bg.jpg';
  static const scenarioMinnieBgAsset =
      'assets/images/learn/scenario/final_interview_minnie_chat_bg.jpg';
  static const freeTalkBgmAsset = 'audio/free_talk_bgm.mp3';

  /// Free Talk chat scene: cream/gray gradient until hero art is ready.
  /// Set to `true` after replacing [freeTalkHeroBgAsset].
  static const freeTalkUseHeroBgImage = true;

  /// Free Talk allowed durations (minutes).
  static const freeTalkDurations = [5, 10, 15, 20];

  /// Free Talk banana cost from duration (5→1, 10→2, 15→3, 20→4).
  static int freeTalkBananaCost(int durationMinutes) {
    final minutes = freeTalkDurations.contains(durationMinutes)
        ? durationMinutes
        : 5;
    final blocks = (minutes / freeTalkMinutesPerBanana).ceil();
    return blocks < 1 ? 1 : blocks * freeTalkBananaPerBlock;
  }

  static const onboardingBannerAsset = 'assets/images/onboarding_banner.webp';
  static const developerMessengerUrl = 'https://m.me/757728252';
  static const developerFacebookFallbackUrl =
      'https://www.facebook.com/profile.php?id=757728252';
  static const communityLineUrl =
      'https://line.me/ti/g2/P4GSTeR9iTyWjkQch6q6eoVwoChXfrURbciB0Q?utm_source=invitation&utm_medium=link_copy&utm_campaign=default';

  /// Bug-report LINE room (Remote Config `bug_report_channel` = `line`).
  static const bugReportLineUrl =
      'https://line.me/ti/g2/Of6BL-tNpe8YGFHoD49IUqs0IR5VNdSqHicCRw?utm_source=invitation&utm_medium=link_copy&utm_campaign=default';

  static const privacyPolicyUrl = 'https://bananaenglish.app/privacy/';

  /// Apple's standard EULA (Guideline 3.1.2: subscriptions need a Terms link).
  static const termsOfUseUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

  /// Android package id — Play Store listing (web + market deep link).
  static const androidApplicationId = 'com.bananaenglish.app';
  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=$androidApplicationId';
  static const playStoreMarketUrl = 'market://details?id=$androidApplicationId';

  /// App Store listing (Thailand storefront).
  static const iosAppStoreId = '6801801477';
  static const appStoreUrl =
      'https://apps.apple.com/th/app/banana-english/id$iosAppStoreId';
}
