import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/api_config.dart';

/// Which onboarding flow new users see.
///
/// Source of truth: Remote Config `onboarding_version` (`v1` | `v2` | `v3`,
/// default `v2`). The last fetched value is cached in prefs so a cold start can pick
/// the flow without waiting for the network. QA can force a flow on a device
/// with the debug override (debug builds and staging only).
enum OnboardingVersion {
  v1,
  v2,

  /// v2's pages, then Teacher Bee on the beach (features/onboarding_beach).
  /// Apps from before it read `v3` as v2.
  v3;

  /// The beach speaks Thai only; everyone else keeps v2.
  OnboardingVersion forReader({required bool english}) =>
      english && this == v3 ? v2 : this;

  static OnboardingVersion parse(String? raw) =>
      switch (raw?.trim().toLowerCase()) {
        'v1' => OnboardingVersion.v1,
        'v3' => OnboardingVersion.v3,
        _ => OnboardingVersion.v2,
      };

  String get key => name;
}

abstract final class OnboardingVersionPrefs {
  /// Last value read from Remote Config.
  static const cachedKey = 'onboarding_version_cached';

  /// QA override (debug / staging). Wins over Remote Config.
  static const debugOverrideKey = 'onboarding_version_debug_override';
}

/// Debug builds and staging builds can show the version switch.
bool get canOverrideOnboardingVersion =>
    kDebugMode || ApiConfig.environmentLabel == 'stg';

OnboardingVersion? readOnboardingVersionOverride(SharedPreferences prefs) {
  if (!canOverrideOnboardingVersion) return null;
  final raw = prefs.getString(OnboardingVersionPrefs.debugOverrideKey);
  if (raw == null || raw.isEmpty) return null;
  return OnboardingVersion.parse(raw);
}

Future<void> setOnboardingVersionOverride(
  SharedPreferences prefs,
  OnboardingVersion? version,
) async {
  if (version == null) {
    await prefs.remove(OnboardingVersionPrefs.debugOverrideKey);
  } else {
    await prefs.setString(OnboardingVersionPrefs.debugOverrideKey, version.key);
  }
}

OnboardingVersion? readCachedOnboardingVersion(SharedPreferences prefs) {
  final raw = prefs.getString(OnboardingVersionPrefs.cachedKey);
  if (raw == null || raw.isEmpty) return null;
  return OnboardingVersion.parse(raw);
}

Future<void> cacheOnboardingVersion(
  SharedPreferences prefs,
  OnboardingVersion version,
) =>
    prefs.setString(OnboardingVersionPrefs.cachedKey, version.key);

/// Route prefix for every onboarding v2 screen.
abstract final class OnboardingV2Routes {
  static const root = '/onboarding-v2';
  static const name = '$root/name';
  static const aboutYou = '$root/about-you';
  static const source = '$root/source';
  static const mic = '$root/mic';
  static const path = '$root/path';
  static const placement = '$root/placement';
  static const placementResult = '$root/placement-result';
  static const notify = '$root/notify';
  static const ready = '$root/ready';

  /// v3: the beach, the deck and the way out to sea.
  static const beach = '$root/beach';

  /// The first words with Teacher Bee on the beach (v3, without the test).
  static const hello = '$root/hello';

  /// A fresh talk every time.
  static String helloNow() =>
      '$hello?t=${DateTime.now().millisecondsSinceEpoch}';

  /// Interactive scenario id (API `ONBOARDING_INTERVIEW_JOHN`).
  static const placementScenarioId = 'onboarding_placement_bee';

  static bool isV2(String location) => location.startsWith(root);

  /// Value sent as `entrySource` when starting the Level Test.
  /// Growth uses `profile_settings` so current and new APIs both accept it.
  static String? placementEntrySource({
    required bool fromDebug,
    required bool fromGrowth,
    required bool fromOnboarding,
  }) {
    if (fromDebug) return 'debug';
    if (fromGrowth) return 'profile_settings';
    if (fromOnboarding) return 'onboarding';
    return null;
  }
}
