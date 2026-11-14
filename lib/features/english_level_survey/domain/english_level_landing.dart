import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/router/app_router.dart';
import '../../chat_room/domain/intro_script.dart';
import '../../chat_room/providers/chat_room_provider.dart';
import '../../learn/domain/selected_learn_course_tab.dart';

/// Default display name when skipping intro chat (no name collected yet).
const kSkippedIntroDisplayName = 'Rookie';

/// Home route after onboarding, based on self-reported English level.
String postOnboardingHomeRoute(SharedPreferences prefs) {
  final raw = prefs.getString(AppConstants.postOnboardingHomeRouteKey);
  if (raw == '/missions') return '/missions';
  return '/train';
}

/// Intermediate and above skip the intro chat onboard session.
bool shouldSkipIntroChat(String level) {
  return level == 'intermediate' || level == 'advanced';
}

/// Maps survey level → Learn course tab + post-onboarding home.
///
/// All levels land on Foundation (`basics`) + `/train` so every user
/// starts from the same place regardless of self-reported level.
Future<void> applySelfReportedEnglishLevelLanding(
  WidgetRef ref,
  String level,
) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final tabs = ref.read(selectedLearnCourseTabProvider.notifier);

  await tabs.select('basics');
  await prefs.setString(AppConstants.postOnboardingHomeRouteKey, '/train');
}

/// Beginner / elementary: mic gate → intro chat.
Future<void> goToIntroChatOnboarding(
  BuildContext context,
  WidgetRef ref,
) async {
  ref.read(pendingIntroReportProvider.notifier).state = null;
  ref.invalidate(chatRoomProvider(IntroScript.topicId));
  final restartToken = DateTime.now().millisecondsSinceEpoch;
  final chatRoute = '/chat/intro?t=$restartToken';

  final recorder = ref.read(audioRecordingServiceProvider);
  final hasMic = await recorder.hasPermission();
  if (!context.mounted) return;

  if (hasMic) {
    // Do not warmUp the mic here — it races intro Turn 1 audio (AVAudioSession
    // on iOS / audio focus on Android) and Teacher B stays silent. Warm up
    // after the opening line finishes playing instead.
    context.go(chatRoute);
  } else {
    context.go(
      '/mic-permission?next=${Uri.encodeComponent(chatRoute)}',
    );
  }
}

/// Intermediate+: mark onboarding done without intro chat, then continue funnel.
Future<void> completeOnboardingSkippingIntroChat(
  WidgetRef ref,
) async {
  final prefs = ref.read(sharedPreferencesProvider);
  await markOnboardingCompleted(prefs);

  final existing = prefs.getString(AppConstants.userDisplayNameKey)?.trim();
  final displayName = (existing == null || existing.isEmpty)
      ? kSkippedIntroDisplayName
      : existing;
  if (existing == null || existing.isEmpty) {
    await saveUserDisplayName(prefs, displayName);
  }
  scheduleNameClip(ref, displayName);

  try {
    await ref.read(userRepositoryProvider).completeOnboarding(
          displayName: displayName,
        );
  } catch (e, st) {
    debugPrint('Skip-intro completeOnboarding failed: $e\n$st');
  }

  ref.read(pendingIntroReportProvider.notifier).state = null;
  ref.invalidate(userProfileProvider);
  ref.invalidate(homeProfileProvider);
  ref.invalidate(streakProvider);
}
