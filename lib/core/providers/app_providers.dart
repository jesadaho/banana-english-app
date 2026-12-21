import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/cache/session_opening_cache.dart';
import '../../data/mock/mock_repositories.dart';
import '../../data/repositories/api_config_repository.dart';
import '../../data/repositories/api_repositories.dart';
import '../../data/repositories/api_user_repository.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/repositories.dart';
import '../../features/learn/data/foundation_path_providers.dart';
import '../../features/learn/domain/foundation_path.dart'
    show resetLastCompletedLearnPathNode;
import '../../features/learn/domain/free_talk_options.dart';
import '../../features/learn/domain/lesson_teaching_language.dart';
import '../../features/chat_room/domain/lesson_talking_teacher.dart';
import '../../features/home/domain/series_display.dart';
import '../analytics/analytics_events.dart';
import '../analytics/screen_tracker.dart';
import '../analytics/analytics_service.dart';
import '../analytics/lesson_session_tracker.dart';
import '../analytics/mission_session_tracker.dart';
import '../services/anonymous_user_service.dart';
import '../services/app_icon_switcher.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../config/api_config.dart';
import '../config/runtime_keys.dart';
import '../config/content_locale.dart';
import '../constants/app_constants.dart';
import '../network/dio_client.dart';
import '../router/app_router.dart';
import '../services/audio_playback_service.dart';
import '../services/free_talk_bgm_service.dart';
import '../services/audio_recording_service.dart';
import '../services/cloud_tts_grpc_service.dart';
import '../services/cloud_tts_service.dart';
import '../services/device_tts_voice.dart';
import '../services/gemini_tts_service.dart';
import '../services/named_sentence_speech.dart';
import '../services/tts_style_prompt.dart';
import '../services/force_update_remote_config.dart';
import '../services/feature_flags_remote_config.dart';
import '../services/maintenance_remote_config.dart';
import '../services/groq_stt_service.dart';
import '../services/intro_turn1_audio_cache.dart';
import '../services/intro_turn2_audio_cache.dart';
import '../services/intro_turn3_audio_cache.dart';
import '../services/openai_tts_service.dart';
import '../services/purchase_service.dart';
import '../services/tts_service.dart';
import '../../features/settings/domain/default_avatars.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in main()');
});

/// App version from the platform build (Android versionName/versionCode,
/// iOS CFBundleShortVersionString/CFBundleVersion — sourced from pubspec).
final packageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return PackageInfo.fromPlatform();
});

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return NoOpAnalyticsService();
});

final missionSessionTrackerProvider = Provider<MissionSessionTracker>((ref) {
  return MissionSessionTracker();
});

final lessonSessionTrackerProvider = Provider<LessonSessionTracker>((ref) {
  return LessonSessionTracker();
});

/// Options chosen on Free Talk cover; consumed when the chat session starts.
final pendingFreeTalkOptionsProvider =
    StateProvider<FreeTalkLaunchOptions?>((ref) => null);

FreeTalkLanguageLevel _readFreeTalkLanguageLevel(SharedPreferences prefs) {
  return freeTalkLanguageLevelFromStorage(
    prefs.getString(AppConstants.freeTalkLanguageLevelKey),
  );
}

FreeTalkDuration _readFreeTalkDuration(SharedPreferences prefs) {
  return freeTalkDurationFromStorage(
    prefs.getString(AppConstants.freeTalkDurationKey),
  );
}

final freeTalkLanguageLevelProvider =
    StateNotifierProvider<FreeTalkLanguageLevelNotifier, FreeTalkLanguageLevel>(
        (ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return FreeTalkLanguageLevelNotifier(
    prefs,
    _readFreeTalkLanguageLevel(prefs),
  );
});

class FreeTalkLanguageLevelNotifier
    extends StateNotifier<FreeTalkLanguageLevel> {
  FreeTalkLanguageLevelNotifier(this._prefs, FreeTalkLanguageLevel initial)
      : super(initial);

  final SharedPreferences _prefs;

  Future<void> setLevel(FreeTalkLanguageLevel level) async {
    // Update memory first so UI never snaps back if disk write is slow.
    state = level;
    final ok = await _prefs.setString(
      AppConstants.freeTalkLanguageLevelKey,
      level.storageValue,
    );
    if (!ok && kDebugMode) {
      debugPrint(
        'Failed to persist ${AppConstants.freeTalkLanguageLevelKey}=$level',
      );
    }
  }
}

final freeTalkDurationProvider =
    StateNotifierProvider<FreeTalkDurationNotifier, FreeTalkDuration>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return FreeTalkDurationNotifier(prefs, _readFreeTalkDuration(prefs));
});

class FreeTalkDurationNotifier extends StateNotifier<FreeTalkDuration> {
  FreeTalkDurationNotifier(this._prefs, FreeTalkDuration initial)
      : super(initial);

  final SharedPreferences _prefs;

  Future<void> setDuration(FreeTalkDuration duration) async {
    state = duration;
    final ok = await _prefs.setString(
      AppConstants.freeTalkDurationKey,
      duration.storageValue,
    );
    if (!ok && kDebugMode) {
      debugPrint(
        'Failed to persist ${AppConstants.freeTalkDurationKey}=$duration',
      );
    }
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final router = createAppRouter(prefs);
  ref.onDispose(
    attachScreenTracking(router, ref.read(analyticsServiceProvider)),
  );
  return router;
});

final useMockProvider = Provider<bool>((ref) => ApiConfig.useMock);

TtsMode _readTtsMode(SharedPreferences prefs, RuntimeKeys keys) {
  final stored = prefs.getString(AppConstants.ttsModeKey);
  if (stored == TtsMode.client.name) return TtsMode.client;
  if (stored == TtsMode.server.name) return TtsMode.server;
  if (stored == TtsMode.cloud.name) return TtsMode.cloud;
  if (stored == TtsMode.cloudGrpc.name) return TtsMode.cloudGrpc;
  if (stored == TtsMode.waveNet.name) return TtsMode.waveNet;
  if (stored == TtsMode.deviceAuto.name) return TtsMode.deviceAuto;
  if (stored == TtsMode.device.name) return TtsMode.device;
  if (keys.defaultTtsMode == 'client') return TtsMode.client;
  if (keys.defaultTtsMode == 'server') return TtsMode.server;
  if (keys.defaultTtsMode == 'cloud') return TtsMode.cloud;
  if (keys.defaultTtsMode == 'cloudGrpc') return TtsMode.cloudGrpc;
  if (keys.defaultTtsMode == 'deviceAuto') return TtsMode.deviceAuto;
  return TtsMode.cloudGrpc;
}

final ttsModeProvider = StateNotifierProvider<TtsModeNotifier, TtsMode>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final keys = ref.watch(runtimeKeysProvider);
  return TtsModeNotifier(prefs, _readTtsMode(prefs, keys));
});

class TtsModeNotifier extends StateNotifier<TtsMode> {
  TtsModeNotifier(this._prefs, TtsMode initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setMode(TtsMode mode) async {
    await _prefs.setString(AppConstants.ttsModeKey, mode.name);
    state = mode;
  }
}

ApiEnvironment _readApiEnvironment(SharedPreferences prefs) {
  final stored = ApiEnvironment.tryParse(
    prefs.getString(AppConstants.apiEnvironmentKey),
  );
  return stored ?? ApiEnvironment.fromUrl(ApiConfig.compileTimeBaseUrl);
}

/// Debug: which Railway / local API Dio talks to.
final apiEnvironmentProvider =
    StateNotifierProvider<ApiEnvironmentNotifier, ApiEnvironment>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ApiEnvironmentNotifier(prefs, _readApiEnvironment(prefs));
});

class ApiEnvironmentNotifier extends StateNotifier<ApiEnvironment> {
  ApiEnvironmentNotifier(this._prefs, ApiEnvironment initial) : super(initial) {
    ApiConfig.bindRuntimeBaseUrl(initial.url);
  }

  final SharedPreferences _prefs;

  Future<void> setEnvironment(ApiEnvironment environment) async {
    await _prefs.setString(AppConstants.apiEnvironmentKey, environment.name);
    ApiConfig.bindRuntimeBaseUrl(environment.url);
    state = environment;
  }
}

bool _readChatDebugLogs(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.chatDebugLogsKey) ?? false;
}

final chatDebugLogsProvider =
    StateNotifierProvider<ChatDebugLogsNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ChatDebugLogsNotifier(prefs, _readChatDebugLogs(prefs));
});

class ChatDebugLogsNotifier extends StateNotifier<bool> {
  ChatDebugLogsNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.chatDebugLogsKey, enabled);
    if (!enabled) {
      await _prefs.setBool(AppConstants.lipSyncSpeakingLoopDebugKey, false);
    }
    state = enabled;
  }
}

bool _readLipSyncSpeakingLoopDebug(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.lipSyncSpeakingLoopDebugKey) ??
      AppConstants.lipSyncSpeakingLoopDebugDefault;
}

final lipSyncSpeakingLoopDebugProvider =
    StateNotifierProvider<LipSyncSpeakingLoopDebugNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LipSyncSpeakingLoopDebugNotifier(
    prefs,
    _readLipSyncSpeakingLoopDebug(prefs),
  );
});

class LipSyncSpeakingLoopDebugNotifier extends StateNotifier<bool> {
  LipSyncSpeakingLoopDebugNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.lipSyncSpeakingLoopDebugKey, enabled);
    state = enabled;
  }
}

bool _readDebugUnlockAllLessons(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.debugUnlockAllLessonsKey) ?? false;
}

/// Debug: bypass Learn chapter / lesson progress gates (Basics, Everyday, Pron).
final debugUnlockAllLessonsProvider =
    StateNotifierProvider<DebugUnlockAllLessonsNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return DebugUnlockAllLessonsNotifier(
    prefs,
    _readDebugUnlockAllLessons(prefs),
  );
});

class DebugUnlockAllLessonsNotifier extends StateNotifier<bool> {
  DebugUnlockAllLessonsNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.debugUnlockAllLessonsKey, enabled);
    state = enabled;
  }
}

bool _readDebugForceGcpStt(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.debugForceGcpSttKey) ?? false;
}

final debugForceGcpSttProvider =
    StateNotifierProvider<DebugForceGcpSttNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return DebugForceGcpSttNotifier(prefs, _readDebugForceGcpStt(prefs));
});

class DebugForceGcpSttNotifier extends StateNotifier<bool> {
  DebugForceGcpSttNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.debugForceGcpSttKey, enabled);
    state = enabled;
  }
}

bool _readDebugFoundationPathMap(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.debugFoundationPathMapKey) ??
      AppConstants.debugFoundationPathMapDefault;
}

/// Learn Basics zigzag node-path map. Default on; Debug switch can restore accordion.
final debugFoundationPathMapProvider =
    StateNotifierProvider<DebugFoundationPathMapNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return DebugFoundationPathMapNotifier(
    prefs,
    _readDebugFoundationPathMap(prefs),
  );
});

class DebugFoundationPathMapNotifier extends StateNotifier<bool> {
  DebugFoundationPathMapNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.debugFoundationPathMapKey, enabled);
    state = enabled;
  }
}

bool _readTeacherHybridSpeech(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.teacherHybridSpeechKey) ?? false;
}

final teacherHybridSpeechProvider =
    StateNotifierProvider<TeacherHybridSpeechNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return TeacherHybridSpeechNotifier(prefs, _readTeacherHybridSpeech(prefs));
});

class TeacherHybridSpeechNotifier extends StateNotifier<bool> {
  TeacherHybridSpeechNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.teacherHybridSpeechKey, enabled);
    state = enabled;
  }
}

ContentLocale _readOrSeedContentLocale(SharedPreferences prefs) {
  final stored = prefs.getString(AppConstants.contentLocaleKey);
  if (stored != null && stored.isNotEmpty) {
    return ContentLocaleStorage.fromStorage(stored);
  }

  final seeded = ContentLocaleResolver.fromDevice();
  unawaited(prefs.setString(AppConstants.contentLocaleKey, seeded.storageKey));
  return seeded;
}

final contentLocaleProvider =
    StateNotifierProvider<ContentLocaleNotifier, ContentLocale>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ContentLocaleNotifier(ref, prefs, _readOrSeedContentLocale(prefs));
});

class ContentLocaleNotifier extends StateNotifier<ContentLocale> {
  ContentLocaleNotifier(this._ref, this._prefs, ContentLocale initial)
      : super(initial);

  final Ref _ref;
  final SharedPreferences _prefs;

  Future<void> setLocale(ContentLocale locale) async {
    await _prefs.setString(AppConstants.contentLocaleKey, locale.storageKey);
    state = locale;
    try {
      await _ref.read(userRepositoryProvider).syncProfile(
            contentLocale: locale.storageKey,
          );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('Failed to sync contentLocale: $e\n$st');
      }
    }
  }
}

LessonTeachingLanguage _readLessonTeachingLanguage(SharedPreferences prefs) {
  return lessonTeachingLanguageFromStorage(
    prefs.getString(AppConstants.lessonTeachingLanguageKey),
  );
}

final lessonTeachingLanguageProvider = StateNotifierProvider<
    LessonTeachingLanguageNotifier, LessonTeachingLanguage>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LessonTeachingLanguageNotifier(
    ref,
    prefs,
    _readLessonTeachingLanguage(prefs),
  );
});

/// English-mode lesson tutor (T. John / T. Minnie). Seeded from survey gender.
LessonTalkingTeacher _readOrSeedEnglishTalkingTeacher(
  SharedPreferences prefs,
) {
  final stored = LessonTalkingTeacher.fromStorage(
    prefs.getString(AppConstants.englishTalkingTeacherKey),
  );
  if (stored == LessonTalkingTeacher.john ||
      stored == LessonTalkingTeacher.minnie) {
    return stored!;
  }
  final seeded = LessonTalkingTeacher.englishNativeFromGender(
    prefs.getString(AppConstants.surveyGenderKey),
  );
  // Fire-and-forget persist so the choice stays stable.
  unawaited(prefs.setString(
    AppConstants.englishTalkingTeacherKey,
    seeded.storageValue,
  ));
  return seeded;
}

final englishTalkingTeacherProvider =
    StateNotifierProvider<EnglishTalkingTeacherNotifier, LessonTalkingTeacher>(
        (ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return EnglishTalkingTeacherNotifier(
    prefs,
    _readOrSeedEnglishTalkingTeacher(prefs),
  );
});

class EnglishTalkingTeacherNotifier
    extends StateNotifier<LessonTalkingTeacher> {
  EnglishTalkingTeacherNotifier(this._prefs, LessonTalkingTeacher initial)
      : super(initial);

  final SharedPreferences _prefs;

  Future<void> setTeacher(LessonTalkingTeacher teacher) async {
    if (!teacher.isEnglishNative) return;
    state = teacher;
    await _prefs.setString(
      AppConstants.englishTalkingTeacherKey,
      teacher.storageValue,
    );
  }
}

class LessonTeachingLanguageNotifier
    extends StateNotifier<LessonTeachingLanguage> {
  LessonTeachingLanguageNotifier(
    this._ref,
    this._prefs,
    LessonTeachingLanguage initial,
  ) : super(initial);

  final Ref _ref;
  final SharedPreferences _prefs;

  Future<void> setLanguage(LessonTeachingLanguage language) async {
    state = language;
    final ok = await _prefs.setString(
      AppConstants.lessonTeachingLanguageKey,
      language.storageValue,
    );
    if (!ok && kDebugMode) {
      debugPrint(
        'Failed to persist ${AppConstants.lessonTeachingLanguageKey}=$language',
      );
    }
    try {
      await _ref.read(userRepositoryProvider).syncProfile(
            lessonTeachingLanguage: language.apiValue,
          );
      _ref.invalidate(userProfileProvider);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('Failed to sync lessonTeachingLanguage: $e\n$st');
      }
    }
  }

  /// Seed from server profile without re-uploading (used at bootstrap).
  Future<void> seedFromProfile(String? apiValue) async {
    final language = lessonTeachingLanguageFromStorage(apiValue);
    if (language == state) return;
    state = language;
    await _prefs.setString(
      AppConstants.lessonTeachingLanguageKey,
      language.storageValue,
    );
  }
}

enum VoiceSpeed { slow, normal, quick, fast }

extension VoiceSpeedRate on VoiceSpeed {
  /// flutter_tts rate. Android multiplies this by 2; iOS treats 0.5 as 1x.
  /// Fast is 1.5x normal speech (Android 1.5, iOS 0.75).
  double get deviceSpeechRate => switch (this) {
        VoiceSpeed.slow => 0.35,
        VoiceSpeed.normal => 0.45,
        VoiceSpeed.quick => 0.6,
        VoiceSpeed.fast => 0.75,
      };

  /// audioplayers rate for banked teacher clips. 1.0 is the recorded speed.
  double get playbackRate => switch (this) {
        VoiceSpeed.slow => 0.8,
        VoiceSpeed.normal => 1.0,
        VoiceSpeed.quick => 1.25,
        VoiceSpeed.fast => 1.5,
      };

  /// Header chip text in lessons.
  String get chipLabel => switch (this) {
        VoiceSpeed.slow => '0.8x',
        VoiceSpeed.normal => '1x',
        VoiceSpeed.quick => '1.25x',
        VoiceSpeed.fast => '1.5x',
      };

  /// Lesson chip only speeds up: 1x → 1.25x → 1.5x → 1x. Slow (set in
  /// Settings) goes back to 1x.
  VoiceSpeed get nextLessonChipSpeed => switch (this) {
        VoiceSpeed.normal => VoiceSpeed.quick,
        VoiceSpeed.quick => VoiceSpeed.fast,
        VoiceSpeed.fast => VoiceSpeed.normal,
        VoiceSpeed.slow => VoiceSpeed.normal,
      };
}

VoiceSpeed _readVoiceSpeed(SharedPreferences prefs) {
  final stored = prefs.getString(AppConstants.voiceSpeedKey);
  return switch (stored) {
    'slow' => VoiceSpeed.slow,
    'quick' => VoiceSpeed.quick,
    'fast' => VoiceSpeed.fast,
    _ => VoiceSpeed.normal,
  };
}

final voiceSpeedProvider =
    StateNotifierProvider<VoiceSpeedNotifier, VoiceSpeed>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return VoiceSpeedNotifier(prefs, _readVoiceSpeed(prefs));
});

/// How many lesson rooms are open. Speed applies only while this is above 0.
/// A counter avoids a leaving lesson clearing the speed of the next lesson.
final lessonSpeechScopeProvider = StateProvider<int>((ref) => 0);

/// Games, missions, and settings previews stay at normal speed.
VoiceSpeed speechSpeedForPlayback({
  required bool lessonActive,
  required VoiceSpeed selected,
}) =>
    lessonActive ? selected : VoiceSpeed.normal;

class VoiceSpeedNotifier extends StateNotifier<VoiceSpeed> {
  VoiceSpeedNotifier(this._prefs, VoiceSpeed initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setSpeed(VoiceSpeed speed) async {
    await _prefs.setString(AppConstants.voiceSpeedKey, speed.name);
    state = speed;
  }
}

DeviceTtsVoicePreferences _readDeviceTtsVoices(SharedPreferences prefs) {
  return DeviceTtsVoicePreferences(
    english: DeviceTtsVoice.fromStorageId(
      prefs.getString(AppConstants.deviceTtsVoiceEnKey),
    ),
    thai: DeviceTtsVoice.fromStorageId(
      prefs.getString(AppConstants.deviceTtsVoiceThKey),
    ),
  );
}

final deviceTtsVoiceProvider =
    StateNotifierProvider<DeviceTtsVoiceNotifier, DeviceTtsVoicePreferences>(
        (ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return DeviceTtsVoiceNotifier(
    ref,
    prefs,
    _readDeviceTtsVoices(prefs),
  );
});

class DeviceTtsVoiceNotifier extends StateNotifier<DeviceTtsVoicePreferences> {
  DeviceTtsVoiceNotifier(
    this._ref,
    this._prefs,
    DeviceTtsVoicePreferences initial,
  ) : super(initial);

  final Ref _ref;
  final SharedPreferences _prefs;

  void _syncTts() {
    _ref.read(ttsServiceProvider).setPreferredVoices(state);
  }

  Future<void> setEnglish(DeviceTtsVoice? voice) async {
    if (voice == null) {
      await _prefs.remove(AppConstants.deviceTtsVoiceEnKey);
    } else {
      await _prefs.setString(
        AppConstants.deviceTtsVoiceEnKey,
        voice.storageId,
      );
    }
    state = DeviceTtsVoicePreferences(english: voice, thai: state.thai);
    _syncTts();
  }

  Future<void> setThai(DeviceTtsVoice? voice) async {
    if (voice == null) {
      await _prefs.remove(AppConstants.deviceTtsVoiceThKey);
    } else {
      await _prefs.setString(
        AppConstants.deviceTtsVoiceThKey,
        voice.storageId,
      );
    }
    state = DeviceTtsVoicePreferences(english: state.english, thai: voice);
    _syncTts();
  }
}

final settingsDebugUnlockedProvider =
    StateNotifierProvider<SettingsDebugUnlockedNotifier, bool>((ref) {
  // Drop any legacy disk flag so a previous unlock does not survive relaunch.
  final prefs = ref.watch(sharedPreferencesProvider);
  unawaited(prefs.remove(AppConstants.settingsDebugUnlockedKey));
  return SettingsDebugUnlockedNotifier(initial: kDebugMode);
});

/// In-memory only — double-tap version unlock resets when the app process dies.
class SettingsDebugUnlockedNotifier extends StateNotifier<bool> {
  SettingsDebugUnlockedNotifier({required bool initial}) : super(initial);

  Future<void> setUnlocked(bool unlocked) async {
    if (kDebugMode) {
      state = true;
      return;
    }
    state = unlocked;
  }

  Future<void> toggle() => setUnlocked(!state);
}

bool settingsDebugVisible(bool unlocked) => kDebugMode || unlocked;

bool _readThaiSubtitle(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.subtitleEnabledKey) ?? true;
}

final thaiSubtitleProvider =
    StateNotifierProvider<ThaiSubtitleNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThaiSubtitleNotifier(prefs, _readThaiSubtitle(prefs));
});

class ThaiSubtitleNotifier extends StateNotifier<bool> {
  ThaiSubtitleNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.subtitleEnabledKey, enabled);
    state = enabled;
  }
}

bool _readLessonBgmEnabled(SharedPreferences prefs) {
  return prefs.getBool(AppConstants.lessonBgmEnabledKey) ?? true;
}

final lessonBgmEnabledProvider =
    StateNotifierProvider<LessonBgmEnabledNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LessonBgmEnabledNotifier(prefs, _readLessonBgmEnabled(prefs));
});

class LessonBgmEnabledNotifier extends StateNotifier<bool> {
  LessonBgmEnabledNotifier(this._prefs, bool initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.lessonBgmEnabledKey, enabled);
    state = enabled;
  }
}

String _readAvatarId(SharedPreferences prefs) {
  final stored = prefs.getString(AppConstants.userAvatarIdKey);
  if (stored == null || stored.isEmpty) return DefaultAvatars.defaultId;
  return DefaultAvatars.byId(stored).id;
}

final avatarIdProvider = StateNotifierProvider<AvatarIdNotifier, String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AvatarIdNotifier(prefs, _readAvatarId(prefs));
});

class AvatarIdNotifier extends StateNotifier<String> {
  AvatarIdNotifier(this._prefs, String initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setAvatarId(String avatarId) async {
    // UI first (picker ring updates on the same frame), then persist.
    state = avatarId;
    await _prefs.setString(AppConstants.userAvatarIdKey, avatarId);
  }
}

Set<String> _readUnlockedAvatarIds(SharedPreferences prefs) {
  final unlocked = <String>{...DefaultAvatars.freeIds};
  final stored = prefs.getStringList(AppConstants.unlockedAvatarIdsKey);
  if (stored != null) unlocked.addAll(stored);
  return unlocked;
}

final runtimeKeysProvider = StateProvider<RuntimeKeys>(
  (ref) => RuntimeKeys.empty,
);

class AuthSessionIdNotifier extends StateNotifier<String?> {
  AuthSessionIdNotifier(this._prefs, String? initial) : super(initial);

  final SharedPreferences _prefs;

  Future<void> setId(String? id) async {
    final trimmed = id?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await _prefs.remove(AppConstants.authSessionIdKey);
      state = null;
      return;
    }
    if (trimmed == state) return;
    await _prefs.setString(AppConstants.authSessionIdKey, trimmed);
    state = trimmed;
  }
}

final authSessionIdProvider =
    StateNotifierProvider<AuthSessionIdNotifier, String?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AuthSessionIdNotifier(
    prefs,
    prefs.getString(AppConstants.authSessionIdKey),
  );
});

var _authSessionKickInFlight = false;

Future<void> kickAuthSessionIfReplaced({
  required T Function<T>(ProviderListenable<T> provider) read,
  required void Function(ProviderOrFamily provider) invalidate,
}) async {
  if (_authSessionKickInFlight) return;
  _authSessionKickInFlight = true;
  try {
    // Become a new guest first so in-flight 401s stop looping on the old id.
    try {
      await read(anonymousUserIdProvider.notifier).rotate();
    } catch (_) {}
    try {
      await read(authSessionIdProvider.notifier).setId(null);
    } catch (_) {}
    try {
      await read(authServiceProvider).signOut();
    } catch (_) {}
    final prefs = read(sharedPreferencesProvider);
    await prefs.remove(AppConstants.userDisplayNameKey);
    await prefs.remove(AppConstants.userAvatarIdKey);
    resetLastCompletedLearnPathNode();
    await prefs.remove(AppConstants.bananaBalanceKey);
    await prefs.remove(AppConstants.freeBananaBalanceKey);
    await prefs.remove(AppConstants.xpBalanceKey);
    await prefs.remove(AppConstants.bananaSeedBalanceKey);
    if (!read(useMockProvider)) {
      try {
        await read(purchaseServiceProvider).syncAppUserId(null);
      } catch (_) {}
    }
    // Path JSON is cached per day, not per account: drop it on kick.
    try {
      await read(learnPathRepositoryProvider).clearCache();
      await read(adventureA2RepositoryProvider).clearCache();
    } catch (_) {}
    invalidate(userProfileProvider);
    invalidate(userAuthStatusProvider);
    invalidate(homeProfileProvider);
    invalidate(foundationV2PathProvider);
    invalidate(adventureA2PathProvider);
    invalidate(streakProvider);
    invalidate(lessonProgressProvider);
  } finally {
    _authSessionKickInFlight = false;
  }
}

class AnonymousUserIdNotifier extends StateNotifier<String> {
  AnonymousUserIdNotifier(this._service, String initialId) : super(initialId);

  final AnonymousUserService _service;

  Future<void> setId(String id) async {
    final trimmed = id.trim();
    if (trimmed.isEmpty || trimmed == state) return;
    await _service.setId(trimmed);
    state = trimmed;
  }

  Future<String> rotate() async {
    final next = await _service.rotateId();
    state = next;
    return next;
  }
}

/// Bootstrapped from SharedPreferences; call [AnonymousUserIdNotifier.setId]
/// after multi-device link-auth to adopt another profile.
final anonymousUserIdProvider =
    StateNotifierProvider<AnonymousUserIdNotifier, String>((ref) {
  final service = ref.watch(anonymousUserServiceProvider);
  return AnonymousUserIdNotifier(service, service.ensureId());
});

final anonymousUserServiceProvider = Provider<AnonymousUserService>((ref) {
  return AnonymousUserService(ref.watch(sharedPreferencesProvider));
});

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final dioProvider = Provider<Dio>((ref) {
  final chatDebug = ref.watch(chatDebugLogsProvider);
  final auth = ref.watch(authServiceProvider);
  // Watch so Dio rebuilds; bind happens in notifier → ApiConfig.baseUrl.
  ref.watch(apiEnvironmentProvider);
  // Watch identity so dependents refresh; header is resolved per request.
  ref.watch(anonymousUserIdProvider);
  ref.watch(authSessionIdProvider);
  return createDioClient(
    baseUrl: ApiConfig.baseUrl,
    resolveAnonymousUserId: () => ref.read(anonymousUserIdProvider),
    resolveAuthSessionId: () => ref.read(authSessionIdProvider),
    onAuthSessionReplaced: () {
      unawaited(
        kickAuthSessionIfReplaced(
          read: ref.read,
          invalidate: ref.invalidate,
        ),
      );
    },
    analytics: ref.watch(analyticsServiceProvider),
    chatDebug: chatDebug,
    idTokenProvider: () => auth.getIdToken(),
  );
});

final userAuthStatusProvider = FutureProvider<UserAuthStatus>((ref) async {
  return ref.watch(userRepositoryProvider).getAuthStatus();
});

final apiConfigRepositoryProvider = Provider<ApiConfigRepository>((ref) {
  return ApiConfigRepository(ref.watch(dioProvider));
});

final sessionOpeningCacheProvider =
    Provider<SessionOpeningCache>((ref) => SessionOpeningCache());

final topicRepositoryProvider = Provider<TopicRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockTopicRepository();
  return ApiTopicRepository(ref.watch(dioProvider));
});

final simulationRepositoryProvider = Provider<SimulationRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockSimulationRepository();
  return ApiSimulationRepository(ref.watch(dioProvider));
});

final seriesRepositoryProvider = Provider<SeriesRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockSeriesRepository();
  return ApiSeriesRepository(ref.watch(dioProvider));
});

final lessonRepositoryProvider = Provider<LessonRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockLessonRepository();
  return ApiLessonRepository(ref.watch(dioProvider));
});

final achievementRepositoryProvider = Provider<AchievementRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockAchievementRepository();
  return ApiAchievementRepository(ref.watch(dioProvider));
});

final miniGameRepositoryProvider = Provider<MiniGameRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockMiniGameRepository();
  return ApiMiniGameRepository(ref.watch(dioProvider));
});

final dailySpeakRepositoryProvider = Provider<DailySpeakRepository>((ref) {
  if (ref.watch(useMockProvider)) {
    return MockDailySpeakRepository(ref.watch(sharedPreferencesProvider));
  }
  return ApiDailySpeakRepository(ref.watch(dioProvider));
});

final achievementsProvider = FutureProvider<AchievementsSummary>((ref) async {
  final repo = ref.watch(achievementRepositoryProvider);
  return hideRetiredAchievements(await repo.getAchievements());
});

/// Achievement categories hidden in the app for now. Explorer badges count
/// old Conversation scenario categories we may not keep.
const hiddenAchievementCategories = {AchievementCategory.explorer};

AchievementsSummary hideRetiredAchievements(AchievementsSummary s) {
  bool keep(Achievement a) => !hiddenAchievementCategories.contains(a.category);
  final hidden = s.items.where((a) => !keep(a)).toList();
  if (hidden.isEmpty) return s;
  final hiddenClaimable =
      hidden.where((a) => a.isUnlocked && !a.isClaimed).length;
  return AchievementsSummary(
    unlockedCount: s.unlockedCount - hidden.where((a) => a.isUnlocked).length,
    totalCount: s.totalCount - hidden.length,
    claimableCount: (s.claimableCount - hiddenClaimable).clamp(0, 1 << 30),
    items: s.items.where(keep).toList(),
    newlyUnlocked: s.newlyUnlocked.where(keep).toList(),
  );
}

final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockStatsRepository();
  return ApiStatsRepository(ref.watch(dioProvider));
});

final learningStatsProvider = FutureProvider<LearningStats>((ref) async {
  final repo = ref.watch(statsRepositoryProvider);
  return repo.getLearningStats();
});

final outfitRepositoryProvider = Provider<OutfitRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockOutfitRepository();
  return ApiOutfitRepository(ref.watch(dioProvider));
});

final outfitsProvider = FutureProvider<OutfitCollection>((ref) async {
  final repo = ref.watch(outfitRepositoryProvider);
  return repo.getOutfits();
});

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockSessionRepository();
  return ApiSessionRepository(
    ref.watch(dioProvider),
    ref.watch(sessionOpeningCacheProvider),
  );
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockChatRepository();
  return ApiChatRepository(
    ref.watch(dioProvider),
    ref.watch(sessionOpeningCacheProvider),
  );
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockReportRepository();
  return ApiReportRepository(ref.watch(dioProvider));
});

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockActivityRepository();
  return ApiActivityRepository(ref.watch(dioProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockNotificationRepository();
  return ApiNotificationRepository(ref.watch(dioProvider));
});

final notificationsProvider = FutureProvider<NotificationListPage>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.getNotifications(limit: 50);
});

final unreadNotificationCountProvider = FutureProvider<int>((ref) async {
  final page = await ref.watch(notificationsProvider.future);
  return page.unreadCount;
});

final recentActivityProvider = FutureProvider<List<ActivityItem>>((ref) async {
  final repo = ref.watch(activityRepositoryProvider);
  // Fetch a wider window then sort — API may return legacy rows (null
  // completedAt) first, which would hide newer sessions if limit is 1.
  final page = await repo.getActivity(limit: 20);
  final sorted = [...page.items]
    ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  return sorted.take(1).toList();
});

final activityListProvider =
    FutureProvider.family<ActivityListPage, ({String? date, int limit})>(
        (ref, args) async {
  final repo = ref.watch(activityRepositoryProvider);
  final page = await repo.getActivity(limit: args.limit, date: args.date);
  final items = [...page.items]
    ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  return ActivityListPage(items: items, nextCursor: page.nextCursor);
});

final activityDaysProvider =
    FutureProvider.family<List<String>, ({int year, int month})>(
        (ref, args) async {
  final repo = ref.watch(activityRepositoryProvider);
  return repo.getActivityDays(year: args.year, month: args.month);
});

final latestActivityBySimulationProvider =
    FutureProvider.family<ActivityItem?, String>((ref, simulationId) async {
  final repo = ref.watch(activityRepositoryProvider);
  final page = await repo.getActivity(limit: 1, simulationId: simulationId);
  return page.items.isEmpty ? null : page.items.first;
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  if (ref.watch(useMockProvider)) {
    return MockUserRepository(ref.watch(sharedPreferencesProvider));
  }
  return ApiUserRepository(ref.watch(dioProvider));
});

final purchaseServiceProvider = Provider<PurchaseService>(
  (ref) => PurchaseService(),
);

final purchaseRepositoryProvider = Provider<PurchaseRepository>((ref) {
  if (ref.watch(useMockProvider)) return MockPurchaseRepository();
  return ApiPurchaseRepository(ref.watch(dioProvider));
});

Future<void> syncPurchaseIdentity(WidgetRef ref) async {
  if (ref.read(useMockProvider)) return;
  await ref.read(purchaseServiceProvider).syncAppUserId(
        purchaseAppUserId(
          firebaseUid: ref.read(authServiceProvider).currentUser?.uid,
          anonymousId: ref.read(anonymousUserIdProvider),
        ),
      );
}

/// Must match the API's `revenueCatAppUserId`: guests without Firebase buy
/// under `guest_<anonymousId>` so IAP never requires sign-in.
String purchaseAppUserId({String? firebaseUid, required String anonymousId}) {
  final uid = firebaseUid?.trim();
  if (uid != null && uid.isNotEmpty) return uid;
  return 'guest_$anonymousId';
}

/// When link-auth returns another profile (multi-device), adopt its anonymousId.
Future<bool> adoptProfileIdentity(WidgetRef ref, UserProfile profile) async {
  final serverId = profile.anonymousId?.trim();
  if (serverId == null || serverId.isEmpty) return false;
  final localId = ref.read(anonymousUserIdProvider);
  if (serverId == localId) return false;
  await ref.read(anonymousUserIdProvider.notifier).setId(serverId);
  return true;
}

/// Google/Apple sign-in, then attach the Firebase user to this app account.
///
/// Guests always link into the current anonymous Firebase session so a **new**
/// email keeps this device's progress / Pro. An email that already owns another
/// Banana profile is handled separately by the API (adopt / conflict).
Future<UserProfile> completeSocialSignIn({
  required WidgetRef ref,
  required AuthProviderKind provider,
  bool link = false,
}) async {
  final auth = ref.read(authServiceProvider);
  final authStatus = ref.read(userAuthStatusProvider).valueOrNull;
  final forceLink = link || (authStatus?.isGuest ?? true);
  switch (provider) {
    case AuthProviderKind.google:
      await auth.signInWithGoogle(link: forceLink);
    case AuthProviderKind.apple:
      await auth.signInWithApple(link: forceLink);
  }
  final repo = ref.read(userRepositoryProvider);
  final profile =
      forceLink ? await repo.linkProvider() : await repo.linkAuth();
  // Store the new session before adopting the other profile's anonymousId:
  // any request sent with the adopted id but no session gets
  // AUTH_SESSION_REPLACED, and that kick turns the learner back into a guest
  // (seen after reinstall + sign-in).
  await ref.read(authSessionIdProvider.notifier).setId(profile.authSessionId);
  final switched = await adoptProfileIdentity(ref, profile);
  await hydrateLocalProfileFromServer(
    ref.read(sharedPreferencesProvider),
    profile,
  );
  if (switched) {
    // Guest path JSON is cached for the day; drop it so the signed-in
    // account's progress is fetched instead of the empty guest path.
    await clearLearnPathCaches(ref);
    ref.invalidate(userProfileProvider);
    ref.invalidate(userAuthStatusProvider);
    ref.invalidate(homeProfileProvider);
    ref.invalidate(streakProvider);
    ref.invalidate(lessonProgressProvider);
  }
  ref.invalidate(userAuthStatusProvider);
  ref.invalidate(userProfileProvider);
  await ref.read(userAuthStatusProvider.future);
  await syncPurchaseIdentity(ref);
  return profile;
}

Future<void> _syncPurchaseIdentityRef(Ref ref) async {
  if (ref.read(useMockProvider)) return;
  await ref.read(purchaseServiceProvider).syncAppUserId(
        purchaseAppUserId(
          firebaseUid: ref.read(authServiceProvider).currentUser?.uid,
          anonymousId: ref.read(anonymousUserIdProvider),
        ),
      );
}

final pendingDailyMissionProvider = StateProvider<bool>((ref) => false);

final userProfileProvider = FutureProvider<UserProfile>((ref) async {
  final profile = await ref.watch(userRepositoryProvider).syncProfile();
  final prefs = ref.read(sharedPreferencesProvider);
  unawaited(syncLocalDailySpeakCount(prefs, profile.dailySpeakCount));
  await hydrateLocalProfileFromServer(prefs, profile);
  final session = profile.authSessionId?.trim();
  if (session != null && session.isNotEmpty) {
    await ref.read(authSessionIdProvider.notifier).setId(session);
  }
  unawaited(syncAnalyticsIdentity(ref.read(analyticsServiceProvider), profile));
  // Keep the home-screen icon in sync with the gem-shop selection.
  unawaited(AppIconSwitcher.applySku(profile.activeAppIconId));
  return profile;
});

/// Joins Firebase Analytics with the DB (anonymousId) and tags the segments
/// used for drop-off analysis.
Future<void> syncAnalyticsIdentity(
  AnalyticsService analytics,
  UserProfile profile,
) async {
  try {
    final id = profile.anonymousId?.trim();
    if (id != null && id.isNotEmpty) await analytics.setUserId(id);
    await analytics.setUserProperty(
      AnalyticsUserProperties.placementBand,
      profile.placementPublicResult ?? 'none',
    );
    await analytics.setUserProperty(
      AnalyticsUserProperties.accountType,
      profile.isGuest ? 'guest' : 'signed_in',
    );
    await analytics.setUserProperty(
      AnalyticsUserProperties.plan,
      profile.subscription.tier.name,
    );
  } catch (_) {}
}

/// Lifetime Daily Speak completions (server profile, prefs fallback).
final dailySpeakCountProvider = Provider<int>((ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  if (profile != null) return profile.dailySpeakCount;
  return localDailySpeakCount(ref.watch(sharedPreferencesProvider));
});

/// Unlocked avatar ids — free characters always included.
final unlockedAvatarIdsProvider = Provider<Set<String>>((ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  if (profile != null) {
    return {...DefaultAvatars.freeIds, ...profile.unlockedAvatarIds};
  }
  final prefs = ref.watch(sharedPreferencesProvider);
  return _readUnlockedAvatarIds(prefs);
});

final streakProvider = FutureProvider<int>((ref) async {
  final profile = await ref.watch(userProfileProvider.future);
  return profile.streakDays;
});

final homeProfileProvider = Provider<HomeProfile>((ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  if (profile != null) {
    return HomeProfile(
      userName: profile.displayName,
      bananaBalance: profile.bananaBalance,
      bananaSeedBalance: profile.bananaSeedBalance,
      xpBalance: profile.xpBalance,
      dailyUsedToday: profile.dailyUsedToday,
    );
  }

  final prefs = ref.watch(sharedPreferencesProvider);
  final todayKey = _todayKey();
  final dailyMissionUsedDate =
      prefs.getString(AppConstants.dailyMissionUsedDateKey);

  return HomeProfile(
    userName: prefs.getString(AppConstants.userDisplayNameKey) ?? 'เพื่อน',
    bananaBalance: prefs.getInt(AppConstants.bananaBalanceKey) ??
        AppConstants.defaultBananaBalance,
    bananaSeedBalance: prefs.getInt(AppConstants.bananaSeedBalanceKey) ?? 0,
    xpBalance: prefs.getInt(AppConstants.xpBalanceKey) ??
        AppConstants.defaultXpBalance,
    dailyUsedToday: dailyMissionUsedDate == todayKey,
  );
});

Future<void> refreshUserProfile(WidgetRef ref) async {
  ref.invalidate(userProfileProvider);
  ref.invalidate(streakProvider);
  ref.invalidate(seriesProvider);
  ref.invalidate(lessonProgressProvider);
}

String _todayKey() {
  final today = DateTime.now();
  return '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
}

class HomeProfile {
  const HomeProfile({
    required this.userName,
    required this.bananaBalance,
    required this.bananaSeedBalance,
    required this.xpBalance,
    required this.dailyUsedToday,
  });

  final String userName;
  final int bananaBalance;
  final int bananaSeedBalance;
  final int xpBalance;
  final bool dailyUsedToday;
}

Future<void> saveUserDisplayName(
  SharedPreferences prefs,
  String name,
) async {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return;
  final capped = trimmed.length <= AppConstants.displayNameMaxLength
      ? trimmed
      : trimmed.substring(0, AppConstants.displayNameMaxLength);
  await prefs.setString(AppConstants.userDisplayNameKey, capped);
}

Future<void> spendBanana(SharedPreferences prefs, {int amount = 1}) async {
  final current = prefs.getInt(AppConstants.bananaBalanceKey) ??
      AppConstants.defaultBananaBalance;
  final nextTotal = current - amount < 0 ? 0 : current - amount;
  final free = UserProfile.resolveFreeBananaBalance(
    bananaBalance: current,
    freeBananaBalance: prefs.getInt(AppConstants.freeBananaBalanceKey),
  );
  final fromFree = free < amount ? free : amount;
  final nextFree = free - fromFree < 0 ? 0 : free - fromFree;
  await prefs.setInt(AppConstants.bananaBalanceKey, nextTotal);
  await prefs.setInt(AppConstants.freeBananaBalanceKey, nextFree);
}

Future<void> markDailyMissionUsed(SharedPreferences prefs) async {
  await prefs.setString(AppConstants.dailyMissionUsedDateKey, _todayKey());
}

bool isDailySpeakHiddenToday(SharedPreferences prefs) {
  final today = _todayKey();
  return prefs.getString(AppConstants.dailySpeakCompletedDateKey) == today;
}

bool isOnboardingCompletionDay(SharedPreferences prefs) {
  final today = _todayKey();
  return prefs.getString(AppConstants.onboardingCompletedDateKey) == today;
}

Future<void> markDailySpeakCompleted(SharedPreferences prefs) async {
  await prefs.setString(AppConstants.dailySpeakCompletedDateKey, _todayKey());
}

Future<void> markDailySpeakDismissed(SharedPreferences prefs) async {
  await prefs.setString(AppConstants.dailySpeakDismissedDateKey, _todayKey());
}

int localDailySpeakCount(SharedPreferences prefs) {
  return prefs.getInt(AppConstants.dailySpeakCountKey) ?? 0;
}

Future<void> syncLocalDailySpeakCount(
  SharedPreferences prefs,
  int count,
) async {
  await prefs.setInt(AppConstants.dailySpeakCountKey, count < 0 ? 0 : count);
}

Future<void> clearDailySpeakLocalState(SharedPreferences prefs) async {
  await prefs.remove(AppConstants.dailySpeakCompletedDateKey);
  await prefs.remove(AppConstants.dailySpeakDismissedDateKey);
  // Keep [dailySpeakCountKey] — server is source of truth; profile sync refreshes it.
}

/// Bumps when Daily Speak banner visibility prefs change.
final dailySpeakBannerTickProvider = StateProvider<int>((ref) => 0);

final dailySpeakBannerVisibleProvider = Provider<bool>((ref) {
  ref.watch(dailySpeakBannerTickProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return !isDailySpeakHiddenToday(prefs) && !isOnboardingCompletionDay(prefs);
});

Future<void> earnBanana(SharedPreferences prefs, {int amount = 1}) async {
  final current = prefs.getInt(AppConstants.bananaBalanceKey) ??
      AppConstants.defaultBananaBalance;
  await prefs.setInt(
    AppConstants.bananaBalanceKey,
    (current + amount).clamp(0, 999),
  );
}

Future<void> earnXp(SharedPreferences prefs, {required int amount}) async {
  if (amount <= 0) return;
  final current =
      prefs.getInt(AppConstants.xpBalanceKey) ?? AppConstants.defaultXpBalance;
  await prefs.setInt(
    AppConstants.xpBalanceKey,
    (current + amount).clamp(0, 999999),
  );
}

final journeyBadgeProvider = StateProvider<bool>((ref) => true);

/// User-picked series on Home. Hydrated from SharedPreferences on startup;
/// falls back to [SeriesDisplay.activeSeries] in the UI when null/invalid.
final homeFeaturedSeriesIdProvider =
    StateNotifierProvider<HomeFeaturedSeriesIdNotifier, String?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final stored = prefs.getString(AppConstants.homeFeaturedSeriesIdKey);
  final initial = (stored != null && stored.isNotEmpty)
      ? SeriesDisplay.resolveSeriesId(stored)
      : null;
  return HomeFeaturedSeriesIdNotifier(prefs, initial);
});

class HomeFeaturedSeriesIdNotifier extends StateNotifier<String?> {
  HomeFeaturedSeriesIdNotifier(this._prefs, String? initial) : super(initial);

  final SharedPreferences _prefs;

  /// Updates in-memory state and writes prefs in the background.
  void select(String seriesId) {
    final resolved = SeriesDisplay.resolveSeriesId(seriesId);
    state = resolved;
    // Fire-and-forget; UI does not wait on disk.
    unawaited(
      _prefs.setString(AppConstants.homeFeaturedSeriesIdKey, resolved),
    );
  }
}

final topicsProvider = FutureProvider((ref) async {
  final repo = ref.watch(topicRepositoryProvider);
  return repo.getDailyTopics();
});

final simulationsProvider = FutureProvider((ref) async {
  final repo = ref.watch(simulationRepositoryProvider);
  return repo.getSimulations();
});

final seriesProvider = FutureProvider((ref) async {
  final repo = ref.watch(seriesRepositoryProvider);
  return repo.getSeries();
});

final lessonProgressProvider = FutureProvider<LessonProgress>((ref) async {
  final repo = ref.watch(lessonRepositoryProvider);
  return repo.getProgress();
});

final lessonQuoteProvider = FutureProvider.autoDispose
    .family<LessonQuote, String>((ref, lessonId) async {
  final repo = ref.watch(lessonRepositoryProvider);
  return repo.getQuote(lessonId);
});

final lessonRecentLearnersProvider =
    FutureProvider.autoDispose.family<LessonRecentLearners, String>(
  (ref, lessonId) async {
    final repo = ref.watch(lessonRepositoryProvider);
    return repo.getRecentLearners(lessonId);
  },
);

final minigameRecentLearnersProvider =
    FutureProvider.autoDispose.family<LessonRecentLearners, String>(
  (ref, gameId) async {
    final repo = ref.watch(miniGameRepositoryProvider);
    return repo.getRecentLearners(gameId);
  },
);

final missionRecentLearnersProvider =
    FutureProvider.autoDispose.family<LessonRecentLearners, String>(
  (ref, simulationId) async {
    final repo = ref.watch(simulationRepositoryProvider);
    return repo.getRecentLearners(simulationId);
  },
);

final seriesByIdProvider =
    FutureProvider.family<Series, String>((ref, seriesId) async {
  final repo = ref.watch(seriesRepositoryProvider);
  return repo.getSeriesById(seriesId);
});

final nextMissionProvider = FutureProvider((ref) async {
  final seriesList = await ref.watch(seriesProvider.future);
  final repo = ref.watch(simulationRepositoryProvider);

  Series? activeSeries;
  for (final series in seriesList) {
    if (series.isUnlocked && !series.isCompleted) {
      activeSeries = series;
      break;
    }
  }

  final missionId = activeSeries?.currentSimulationId;
  if (missionId == null) {
    throw StateError('No current mission available');
  }

  return repo.getSimulation(missionId);
});

final simulationByIdProvider =
    FutureProvider.family<SimulationConfig, String>((ref, simulationId) async {
  final repo = ref.watch(simulationRepositoryProvider);
  return repo.getSimulation(simulationId);
});

final selectedTopicIdProvider = StateProvider<String?>((ref) => null);

final pendingIntroReportProvider = StateProvider<IntroReport?>((ref) => null);

final pendingLessonRewardsProvider =
    StateProvider<SessionRewardSummary?>((ref) => null);

final pendingLessonSessionIdProvider = StateProvider<String?>((ref) => null);

/// Badges the last lesson unlocked, shown on the v2 rewards page.
final pendingLessonBadgesProvider =
    StateProvider<List<Achievement>>((ref) => const []);

/// Where the v2 rewards page goes when the learner taps Continue.
final pendingRewardsReturnRouteProvider =
    StateProvider<String?>((ref) => null);

/// "I already know this" skips the lesson celebration and opens the result.
final pendingSkipLessonCelebrationProvider = StateProvider<bool>((ref) => false);

final pendingStreakRewardsProvider =
    StateProvider<SessionRewardSummary?>((ref) => null);

final pendingStreakReturnRouteProvider = StateProvider<String?>((ref) => null);

final ttsServiceProvider = Provider<TtsService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final service = TtsService(preferences: prefs)..bindPreferences(prefs);
  service.setPreferredVoices(_readDeviceTtsVoices(prefs));
  void applyLessonSpeechRate() {
    final speed = speechSpeedForPlayback(
      lessonActive: ref.read(lessonSpeechScopeProvider) > 0,
      selected: ref.read(voiceSpeedProvider),
    );
    unawaited(service.setSpeechRate(speed.deviceSpeechRate));
  }

  ref.listen<VoiceSpeed>(voiceSpeedProvider, (_, __) => applyLessonSpeechRate());
  ref.listen<int>(lessonSpeechScopeProvider, (_, __) => applyLessonSpeechRate());
  // Apply current speed once the service exists. Outside a lesson this is normal.
  applyLessonSpeechRate();
  ref.onDispose(service.dispose);
  return service;
});

final openAiTtsServiceProvider = Provider<OpenAiTtsService>((ref) {
  return OpenAiTtsService(ref.watch(dioProvider));
});

final geminiTtsServiceProvider = Provider<GeminiTtsService>((ref) {
  return GeminiTtsService(ref.watch(runtimeKeysProvider));
});

final cloudTtsServiceProvider = Provider<CloudTtsService>((ref) {
  return CloudTtsService(
    ref.watch(runtimeKeysProvider),
    ref.watch(dioProvider),
  );
});

/// Starts a name clip after onboarding or a rename. Does nothing on a normal
/// app launch when the file is already stored.
void scheduleNameClip(WidgetRef ref, String displayName) {
  // Name-stitch playback is untested — don't pre-synth name clips.
  return;
  // ignore: dead_code
  final english = ref.read(lessonTeachingLanguageProvider) ==
      LessonTeachingLanguage.english;
  final prompt = english
      ? ref.read(englishTalkingTeacherProvider).ttsPrompt
      : TtsStylePrompt.teacherB;
  unawaited(
    warmCachedNameClip(
      ref.read(cloudTtsServiceProvider),
      displayName,
      prompt: prompt,
    ),
  );
}

Future<void> warmCachedNameClip(
  CloudTtsService cloud,
  String displayName, {
  required String prompt,
}) async {
  final name = lessonFirstName(displayName);
  if (name.isEmpty || name == 'เพื่อน') return;
  if (!cloud.isConfigured) return;

  final cache = NameSpeechCache.instance;
  await cache.remember(name);
  final ticket = cache.ticket;
  try {
    final identity = await cloud.speechIdentity();
    if (!cache.sameTicket(ticket)) return;
    await cache.wavFor(
      text: name,
      isName: true,
      ticket: ticket,
      cacheIdentity: '$identity\n$prompt',
      synth: () => cloud.synthesizeWav(name, prompt: prompt),
    );
  } on NameSpeechSuperseded {
    return;
  } catch (e) {
    debugPrint('Name clip warmup skipped: $e');
  }
}

final cloudTtsGrpcServiceProvider = Provider<CloudTtsGrpcService>((ref) {
  final service = CloudTtsGrpcService(ref.watch(cloudTtsServiceProvider));
  ref.onDispose(service.dispose);
  return service;
});

final introTurn3AudioCacheProvider = Provider<IntroTurn3AudioCache>((ref) {
  return IntroTurn3AudioCache();
});

final introTurn2AudioCacheProvider = Provider<IntroTurn2AudioCache>((ref) {
  return IntroTurn2AudioCache();
});

final introTurn1AudioCacheProvider = Provider<IntroTurn1AudioCache>((ref) {
  return IntroTurn1AudioCache();
});

final audioPlaybackServiceProvider = Provider<AudioPlaybackService>((ref) {
  final keys = ref.watch(runtimeKeysProvider);
  final service = AudioPlaybackService(
    ref.watch(ttsServiceProvider),
    ref.watch(openAiTtsServiceProvider),
    ref.watch(geminiTtsServiceProvider),
    ref.watch(cloudTtsServiceProvider),
    ref.watch(cloudTtsGrpcServiceProvider),
    useMock: ref.watch(useMockProvider),
    ttsMode: ref.watch(ttsModeProvider),
    hybridTeacherSpeech: ref.watch(teacherHybridSpeechProvider),
    geminiConfigured: keys.isGeminiTtsConfigured,
    cloudTtsConfigured: keys.isCloudTtsConfigured,
  );
  void applyLessonPlaybackRate() {
    final speed = speechSpeedForPlayback(
      lessonActive: ref.read(lessonSpeechScopeProvider) > 0,
      selected: ref.read(voiceSpeedProvider),
    );
    service.setPlaybackRate(speed.playbackRate);
  }

  ref.listen<VoiceSpeed>(voiceSpeedProvider, (_, __) => applyLessonPlaybackRate());
  ref.listen<int>(lessonSpeechScopeProvider, (_, __) => applyLessonPlaybackRate());
  applyLessonPlaybackRate();
  ref.onDispose(service.dispose);
  return service;
});

final freeTalkBgmServiceProvider = Provider<FreeTalkBgmService>((ref) {
  final service = FreeTalkBgmService();
  ref.onDispose(service.dispose);
  return service;
});

final audioRecordingServiceProvider = Provider<AudioRecordingService>((ref) {
  final analytics = ref.read(analyticsServiceProvider);
  final service = AudioRecordingService(
    onPermissionPrompted: (granted) => unawaited(
      analytics.log(
        AnalyticsEvents.micPermissionResult,
        {AnalyticsParams.granted: granted},
      ),
    ),
  );
  ref.onDispose(service.dispose);
  return service;
});

final groqSttServiceProvider = Provider<GroqSttService>((ref) {
  final service = GroqSttService(
    ref.watch(audioRecordingServiceProvider),
    keys: () => ref.read(runtimeKeysProvider),
    bananaDio: ref.watch(dioProvider),
    analytics: ref.watch(analyticsServiceProvider),
    forceGcpStt: () => ref.read(debugForceGcpSttProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(sharedPreferencesProvider));
});

/// Fetches Groq key + syncs user profile on first app launch (API mode only).
final maintenanceRemoteConfigProvider =
    Provider<MaintenanceRemoteConfig>((ref) {
  return MaintenanceRemoteConfig();
});

final forceUpdateRemoteConfigProvider =
    Provider<ForceUpdateRemoteConfig>((ref) {
  return ForceUpdateRemoteConfig();
});

final featureFlagsRemoteConfigProvider =
    Provider<FeatureFlagsRemoteConfig>((ref) {
  return FeatureFlagsRemoteConfig();
});

/// Fail-open feature toggles (`iap_enabled`, `line_open_chat_enabled`).
/// Production Foundation catalog is selected via `foundation_path_version`.
final featureFlagsProvider = FutureProvider<FeatureFlags>((ref) async {
  return ref.watch(featureFlagsRemoteConfigProvider).fetchFlags();
});

/// Preview / force gate without Firebase (Chrome & local).
/// `flutter run -d chrome --dart-define=FORCE_MAINTENANCE=true`
const _forceMaintenance = bool.fromEnvironment(
  'FORCE_MAINTENANCE',
  defaultValue: false,
);

/// Preview force-update gate without Firebase.
/// `flutter run --dart-define=FORCE_UPDATE=true`
const _forceUpdatePreview = bool.fromEnvironment(
  'FORCE_UPDATE',
  defaultValue: false,
);

/// Fail-open Remote Config gate. Ops toggles `maintenance_enabled` in Firebase.
final maintenanceStatusProvider =
    FutureProvider<MaintenanceStatus>((ref) async {
  if (_forceMaintenance) {
    return const MaintenanceStatus(
      enabled: true,
      title: '🚧 กำลังปรับปรุงอยู่',
      message: 'ครูพี่บีกำลังอัปเดตให้ดีขึ้น 🍌\n'
          'อีกไม่นานก็กลับมาฝึกภาษาอังกฤษกันได้แล้ว',
    );
  }
  return ref.watch(maintenanceRemoteConfigProvider).fetchStatus();
});

/// Fail-open force update. Ops sets Remote Config string `force_update` to
/// JSON like `{"minVersion":"1.1.0"}`.
final forceUpdateStatusProvider =
    FutureProvider<ForceUpdateStatus>((ref) async {
  final packageInfo = await PackageInfo.fromPlatform();
  final currentVersion = packageInfo.version;

  if (_forceUpdatePreview) {
    return ForceUpdateStatus(
      required: true,
      minVersion: '99.0.0',
      currentVersion: currentVersion,
      title: 'อัปเดตแอปก่อนนะครับ',
      message: 'มีเวอร์ชันใหม่ที่ต้องอัปเดตก่อนใช้งานต่อ\n'
          'กดปุ่มด้านล่างเพื่อไปที่สโตร์ได้เลยครับ 🍌',
    );
  }

  return ref.watch(forceUpdateRemoteConfigProvider).fetchStatus(
        currentVersion: currentVersion,
      );
});

final keysBootstrapProvider = FutureProvider<void>((ref) async {
  // Mic permission is handled by the permission wall before entering chat.
  // Recorder warm-up happens after permission is granted (see MicPermissionScreen).

  if (ref.watch(useMockProvider)) {
    await _bootstrapMockSession(ref);
    unawaited(_warmPathProviders(ref));
    return;
  }

  // Re-run only when the API target changes. Watching the Dio-backed repo
  // would re-run this on every anonymousId / authSessionId change (e.g. mid
  // Google sign-in), which swaps the whole app for the loading splash and
  // disposes the screen that is still finishing the sign-in.
  ref.watch(apiEnvironmentProvider);

  try {
    final repo = ref.read(apiConfigRepositoryProvider);
    final keys = await repo.fetchKeys().timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        debugPrint('Keys fetch timed out (app continues)');
        throw TimeoutException('fetchKeys');
      },
    );
    ref.read(runtimeKeysProvider.notifier).state = keys;
  } catch (e, st) {
    debugPrint('Keys bootstrap failed (app continues): $e\n$st');
  }

  try {
    await ref.read(purchaseServiceProvider).configure();
  } catch (e, st) {
    debugPrint('Purchase configure failed (app continues): $e\n$st');
  }

  try {
    await _bootstrapUserSession(ref).timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        debugPrint('User bootstrap timed out (app continues)');
      },
    );
  } catch (e, st) {
    debugPrint('User bootstrap failed (app continues): $e\n$st');
  }

  unawaited(_startNotificationListeners(ref));
  unawaited(_warmPathProviders(ref));
});

Future<void> _bootstrapMockSession(Ref ref) async {
  final prefs = ref.read(sharedPreferencesProvider);
  var profile = await ref.read(userRepositoryProvider).syncProfile();
  if (isOnboardingCompleted(prefs) && !profile.onboardingCompleted) {
    final name = prefs.getString(AppConstants.userDisplayNameKey)?.trim();
    profile = await ref.read(userRepositoryProvider).completeOnboarding(
          displayName: name,
        );
  }
  await hydrateLocalProfileFromServer(
    prefs,
    profile,
  );
  await ref
      .read(lessonTeachingLanguageProvider.notifier)
      .seedFromProfile(profile.lessonTeachingLanguage);
}

Future<void> _bootstrapUserSession(Ref ref) async {
  final notification = ref.read(notificationServiceProvider);
  final bootstrap = await notification.initializeWithoutPermission();
  final prefs = ref.read(sharedPreferencesProvider);
  final reminderSlot = prefs.getString(AppConstants.reminderSlotKey);
  var profile = await ref.read(userRepositoryProvider).syncProfile(
        timezone: bootstrap.timezone,
        fcmToken: bootstrap.fcmToken,
        platform: defaultTargetPlatform.name,
        reminderSlot: reminderSlot == 'morning' ||
                reminderSlot == 'noon' ||
                reminderSlot == 'evening'
            ? reminderSlot
            : null,
      );

  if (isOnboardingCompleted(prefs) && !profile.onboardingCompleted) {
    try {
      final name = prefs.getString(AppConstants.userDisplayNameKey)?.trim();
      profile = await ref.read(userRepositoryProvider).completeOnboarding(
            displayName: name,
          );
    } catch (e, st) {
      debugPrint('Onboarding bonus backfill failed: $e\n$st');
    }
  }

  await hydrateLocalProfileFromServer(
    prefs,
    profile,
  );
  await ref
      .read(lessonTeachingLanguageProvider.notifier)
      .seedFromProfile(profile.lessonTeachingLanguage);
  await _reconcileAvatar(ref, profile);
  await _syncPurchaseIdentityRef(ref);
}

/// Recent-learner rows show other users' server avatarId, so keep it in step
/// with the avatar this device shows.
Future<void> _reconcileAvatar(Ref ref, UserProfile profile) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final storedLocal = prefs.getString(AppConstants.userAvatarIdKey);
  final local = ref.read(avatarIdProvider);
  final server = profile.avatarId;
  try {
    if (server == null) {
      await ref.read(userRepositoryProvider).selectAvatar(local);
    } else if ((storedLocal == null || storedLocal.isEmpty) &&
        DefaultAvatars.byId(server).id == server) {
      await ref.read(avatarIdProvider.notifier).setAvatarId(server);
    }
  } catch (e) {
    debugPrint('Avatar reconcile failed: $e');
  }
}

Future<void> _startNotificationListeners(Ref ref) async {
  if (ref.read(useMockProvider)) return;

  final notification = ref.read(notificationServiceProvider);
  await notification.startMessageListeners(
    onForegroundMessage: () {
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationCountProvider);
    },
    onNavigate: (route) {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        context.go(route);
      }
    },
    onTokenRefresh: (token) async {
      try {
        await ref.read(userRepositoryProvider).syncProfile(
              fcmToken: token,
              platform: defaultTargetPlatform.name,
            );
      } catch (e, st) {
        debugPrint('FCM token refresh sync failed: $e\n$st');
      }
    },
  );
}

/// Prefetch Path/Learn header providers during splash.
/// Fail-open: sync errors must not block entering the app (prefs fallback).
Future<void> _warmPathProviders(Ref ref) async {
  const warmTimeout = Duration(seconds: 10);
  try {
    ref.invalidate(userProfileProvider);
    await ref.read(userProfileProvider.future).timeout(
      warmTimeout,
      onTimeout: () {
        debugPrint('Path profile warm timed out (prefs fallback)');
        throw TimeoutException('userProfileProvider');
      },
    );
  } catch (e, st) {
    debugPrint('Path profile warm failed (prefs fallback): $e\n$st');
  }
  try {
    await ref.read(streakProvider.future).timeout(
      warmTimeout,
      onTimeout: () {
        debugPrint('Path streak warm timed out (prefs fallback)');
        throw TimeoutException('streakProvider');
      },
    );
  } catch (e, st) {
    debugPrint('Path streak warm failed (prefs fallback): $e\n$st');
  }
  try {
    await ref.read(lessonProgressProvider.future).timeout(
      warmTimeout,
      onTimeout: () {
        debugPrint('Path progress warm timed out (app continues)');
        throw TimeoutException('lessonProgressProvider');
      },
    );
  } catch (e, st) {
    debugPrint('Path progress warm failed (app continues): $e\n$st');
  }
}
