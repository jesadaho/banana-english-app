import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/analytics/meta_ads.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';
import '../../english_level_survey/domain/english_level_landing.dart';
import '../../referral/domain/referral_attribution.dart';
import '../../settings/domain/default_avatars.dart';
import '../domain/onboarding_v2_state.dart';
import '../domain/onboarding_version.dart';

/// Side effects shared by onboarding v2 screens.
///
/// Mirrors what the v1 survey screens do so profile / analytics data stays
/// identical between flows:
/// - about_you_survey_screen.dart (`_onContinue`)
/// - acquisition_source_survey_screen.dart (`_onContinue`)
/// - english_level_survey_screen.dart + english_level_landing.dart
abstract final class OnboardingV2Actions {
  static Future<void> logStep(WidgetRef ref, String step) async {
    try {
      await ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.onboardingV2StepViewed,
        {AnalyticsParams.step: step},
      );
    } catch (e) {
      debugPrint('onboarding v2 step log failed: $e');
    }
  }

  static Future<void> saveAboutYou(
    WidgetRef ref, {
    required String gender,
    required String ageRange,
  }) async {
    if (ref.read(onboardingV2Provider).preview) return;
    await ref.read(userRepositoryProvider).saveAboutYouSurvey(
          gender: gender,
          ageRange: ageRange,
        );
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.surveyGenderKey, gender);
    await prefs.setString(AppConstants.surveyAgeRangeKey, ageRange);

    // Default map character from gender (female → Nana, male → Bogy) —
    // only when the learner didn't pick one on the name screen.
    if (ref.read(onboardingV2Provider).avatarId == null) {
      final seeded = DefaultAvatars.defaultIdForSurveyGender(gender);
      await ref.read(avatarIdProvider.notifier).setAvatarId(seeded);
      try {
        await ref.read(userRepositoryProvider).selectAvatar(seeded);
      } catch (e) {
        debugPrint('Seed avatar from gender failed: $e');
      }
    }

    final analytics = ref.read(analyticsServiceProvider);
    await analytics.log(AnalyticsEvents.onboardingAboutYou, {
      AnalyticsParams.gender: gender,
      AnalyticsParams.ageRange: ageRange,
    });
    await analytics.setUserProperty(
      AnalyticsUserProperties.surveyGender,
      gender,
    );
    await analytics.setUserProperty(
      AnalyticsUserProperties.surveyAgeRange,
      ageRange,
    );
    ref.invalidate(userProfileProvider);
  }

  static Future<void> saveAcquisitionSource(
    WidgetRef ref,
    String source, {
    String? detail,
  }) async {
    if (ref.read(onboardingV2Provider).preview) return;
    await ref.read(userRepositoryProvider).saveAcquisitionSourceSurvey(
          source,
          detail: detail,
        );
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppConstants.acquisitionSourceKey, source);
    if (detail != null && detail.isNotEmpty) {
      await prefs.setString(AppConstants.acquisitionDetailKey, detail);
    } else {
      await prefs.remove(AppConstants.acquisitionDetailKey);
    }

    final analytics = ref.read(analyticsServiceProvider);
    await analytics.log(
      AnalyticsEvents.onboardingAcquisitionSource,
      {
        AnalyticsParams.source: source,
        if (detail != null) AnalyticsParams.detail: detail,
      },
    );
    await analytics.setUserProperty(
      AnalyticsUserProperties.acquisitionSource,
      source,
    );
    if (detail != null) {
      await analytics.setUserProperty(
        AnalyticsUserProperties.acquisitionDetail,
        detail,
      );
    }
    ref.invalidate(userProfileProvider);
  }

  /// Last step: save name, level, mark onboarding complete.
  /// Returns the route to open next.
  static Future<String> complete(
    WidgetRef ref, {
    required String displayName,
    required String surveyLevel,
  }) async {
    // Debug preview: no name / level / completion writes.
    if (ref.read(onboardingV2Provider).preview) return '/settings';

    final prefs = ref.read(sharedPreferencesProvider);
    final name = displayName.trim();
    if (name.isNotEmpty) {
      await saveUserDisplayName(prefs, name);
    }

    try {
      await ref.read(userRepositoryProvider).saveEnglishLevelSurvey(surveyLevel);
    } catch (e) {
      debugPrint('onboarding v2 save level failed: $e');
    }
    await applySelfReportedEnglishLevelLanding(ref, surveyLevel);

    // Same completion path v1 uses when the intro chat is skipped
    // (falls back to "Rookie" when no name was given).
    await completeOnboardingSkippingIntroChat(ref);

    try {
      await ref.read(analyticsServiceProvider).log(
        AnalyticsEvents.onboardingCompleted,
        {
          AnalyticsParams.level: surveyLevel,
          AnalyticsParams.source: OnboardingVersion.v2.key,
        },
      );
      await MetaAds.logCompleteRegistration();
    } catch (e) {
      debugPrint('onboarding v2 completed log failed: $e');
    }

    final home = postOnboardingHomeRoute(prefs);
    // Invitee arrived from a link: confirm the code before Home (v1 always
    // showed this screen; v2 only shows it when a code was found).
    if (ref.read(pendingReferralProvider) != null) {
      return '/referral-code?next=${Uri.encodeComponent(home)}';
    }
    return home;
  }
}
