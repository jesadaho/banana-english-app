import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import '../../features/membership/domain/presale_config.dart';
import '../../features/membership/domain/pro_launch_offer_config.dart';
import '../../features/membership/domain/yearly_offer_deadline.dart';
import '../../features/year_recap/year_recap_deadline.dart';
import '../constants/app_constants.dart';

/// Firebase Remote Config keys for product feature toggles.
///
/// Console → Remote Config (publish after edit):
/// - [keyIapEnabled] bool — Banana Shop / "ซื้อกาแฟเลี้ยง Dev" entry only,
///   never subscriptions (default true)
/// - [keyLineOpenChatEnabled] bool — Settings LINE Open Chat card (default true)
/// - [keyFoundationPathVersion] string — Foundation catalog (`v2` / `v7`, default `v7`)
/// - [keyAdventureCourseVersion] string — Adventure tab (`a2` / `v2_legacy`, default `a2`)
/// - [keyDailySpeakEnabled] bool — Conversation Speak Today card (default true)
/// - [keyOnboardingVersion] string — new-user onboarding flow (`v1` / `v2`, default `v2`)
/// - [keyProMaxPresale] JSON — Early Bird stages, see [PresaleConfig] (default off)
/// - [keyProLaunchOffer] JSON — Banana Pro Launch Offer UI prices, see
///   [ProLaunchOfferConfig] (default ฿299 / was ฿1,440)
/// - [keyYearlyOfferEndsAt] string — ISO-8601 instant when the yearly price
///   countdown disappears. Empty hides it. Default 1 Jan 2027 00:00 Thailand.
/// - [keyYearRecapHidesAt] string — ISO-8601 instant when Year in Review 2026
///   leaves Path and Me. Empty hides it. Default 1 Feb 2027 00:00 Thailand.
/// - [keySubscriptionSaleEnabled] bool — normal Pro / Pro Max sale (default false)
/// - [keyLiveTalkEnabled] bool — Conversation Live Talk (default false, fail-closed)
/// - [keyLiveTalkOfficialSpeakTrials] number — free speaks in someone else's
///   Official Host room. `0` turns the trial off. Default `1`.
/// - [keyClipsEnabled] bool — Clips tab (default false, fail-closed; staging always on)
/// - [keyClipsLockEnabled] bool — Clips practice lock: 3 free clips, then 🍌2 per clip (default false; the API reads the same key)
/// - [keyGamesGridColumns] number — Games tab grid: 2 or 3 columns (default 3)
/// - [keyMembershipSalesHero] string — Pro / Pro Max sales hero (`card` design
///   cards, or `idle` for the original Teacher B animation). Default `card`.
/// - [keyTapModeEnabled] bool — "ไม่สะดวกพูด" Tap Mode in lessons and Say It
///   (default true; publish false to hide it, or a % condition to compare
///   completion / retention)
/// - [keyBugReportChannel] string — Settings "แจ้งปัญหา": `line` opens the
///   support LINE room, `ticket` opens in-app tickets (default `line`)
/// - [keyBugReportLineUrl] string — LINE invite URL when channel is `line`
///   (default [AppConstants.bugReportLineUrl])
abstract final class FeatureFlagsRemoteConfigKeys {
  static const keyProMaxPresale = 'pro_max_presale';
  static const keyProLaunchOffer = 'pro_launch_offer';
  static const keyYearlyOfferEndsAt = 'yearly_offer_ends_at';
  static const keyYearRecapHidesAt = 'year_recap_hides_at';
  static const keySubscriptionSaleEnabled = 'subscription_sale_enabled';
  static const keyIapEnabled = 'iap_enabled';
  static const keyLineOpenChatEnabled = 'line_open_chat_enabled';
  static const keyFoundationPathVersion = 'foundation_path_version';
  static const keyAdventureCourseVersion = 'adventure_course_version';
  static const keyDailySpeakEnabled = 'daily_speak_enabled';
  static const keyReferralEnabled = 'referral_enabled';
  static const keyOnboardingVersion = 'onboarding_version';
  static const keyLiveTalkEnabled = 'live_talk_enabled';
  static const keyLiveTalkOfficialSpeakTrials =
      'live_talk_official_speak_trials';
  static const keyGamesGridColumns = 'games_grid_columns';
  static const keyClipsEnabled = 'clips_enabled';
  static const keyClipsLockEnabled = 'clips_lock_enabled';
  static const keyMembershipSalesHero = 'membership_sales_hero';
  static const keyTapModeEnabled = 'tap_mode_enabled';
  static const keyBugReportChannel = 'bug_report_channel';
  static const keyBugReportLineUrl = 'bug_report_line_url';
}

class FeatureFlags {
  const FeatureFlags({
    required this.iapEnabled,
    required this.lineOpenChatEnabled,
    required this.foundationPathVersion,
    this.adventureCourseVersion = 'a2',
    this.dailySpeakEnabled = true,
    this.referralEnabled = true,
    this.onboardingVersion = 'v2',
    this.presale = PresaleConfig.disabled,
    this.proLaunchOffer = ProLaunchOfferConfig.defaults,
    this.yearlyOfferEndsAt = yearlyOfferEndsAtDefaultIso,
    this.yearRecapHidesAt = yearRecapHidesAtDefaultIso,
    this.subscriptionSaleEnabled = false,
    this.liveTalkEnabled = false,
    this.officialSpeakTrials = 1,
    this.gamesGridColumns = 3,
    this.clipsEnabled = false,
    this.clipsLockEnabled = false,
    this.membershipSalesHero = membershipSalesHeroCard,
    this.tapModeEnabled = true,
    this.bugReportChannel = bugReportChannelLine,
    this.bugReportLineUrl = AppConstants.bugReportLineUrl,
  });

  /// Settings "แจ้งปัญหา": `line` or `ticket`.
  static const bugReportChannelLine = 'line';
  static const bugReportChannelTicket = 'ticket';

  /// Raw Remote Config value (`line` / `ticket`).
  final String bugReportChannel;

  /// LINE invite URL when [bugReportUsesLine] is true.
  final String bugReportLineUrl;

  static bool bugReportUsesLine(String? raw) =>
      (raw ?? '').trim().toLowerCase() != bugReportChannelTicket;

  /// "ไม่สะดวกพูด" Tap Mode (build the answer from word chips). Default on.
  final bool tapModeEnabled;

  /// Clips practice lock (Dictation · Shadowing · word meanings). Off = all free.
  final bool clipsLockEnabled;

  /// Pro / Pro Max sales hero. `card` (design cards) or `idle` (Teacher B).
  final String membershipSalesHero;

  static const membershipSalesHeroCard = 'card';
  static const membershipSalesHeroIdle = 'idle';

  /// Only an explicit `idle` restores the original Teacher B hero.
  static bool membershipSalesUsesCard(String? raw) =>
      (raw ?? '').trim().toLowerCase() != membershipSalesHeroIdle;

  /// Clips tab (YouTube clips: watch · dictation · shadowing). Fail-closed.
  final bool clipsEnabled;

  /// Games tab grid columns: 2 (big icons + difficulty label) or 3 (compact).
  final int gamesGridColumns;

  /// Anything other than 2 or 3 in Remote Config falls back to 3.
  static int parseGamesGridColumns(int raw) => raw == 2 ? 2 : 3;

  /// Pro Max Early Bird config (fail-closed).
  final PresaleConfig presale;

  /// Banana Pro Launch Offer UI prices (`priceThb` / `wasPriceThb`).
  final ProLaunchOfferConfig proLaunchOffer;

  /// ISO-8601 instant when the yearly-price countdown disappears. Empty hides it.
  final String yearlyOfferEndsAt;

  /// ISO-8601 instant when Year in Review 2026 leaves Path and Me. Empty hides it.
  final String yearRecapHidesAt;

  /// Normal Pro / Pro Max sale. Independent from [iapEnabled] (banana shop).
  final bool subscriptionSaleEnabled;

  final bool iapEnabled;
  final bool lineOpenChatEnabled;
  final bool dailySpeakEnabled;

  /// Conversation Live Talk rooms. Fail-closed: hidden unless RC is true.
  final bool liveTalkEnabled;

  /// Free Official-Host speaks for a free user. `0` means Pro only.
  final int officialSpeakTrials;

  /// Negative or huge values fall back to one trial. `0` is intentional.
  static int parseOfficialSpeakTrials(int raw) {
    if (raw < 0 || raw > 20) return 1;
    return raw;
  }

  /// Shows invite-friends entry points (cards, invite page links).
  final bool referralEnabled;

  /// Raw Remote Config value, e.g. `v2` or `v7`.
  final String foundationPathVersion;

  /// Raw Remote Config value, e.g. `v2_legacy` or `a2`.
  final String adventureCourseVersion;

  /// Raw Remote Config value: `v1` (greet Teacher B chat) or `v2`.
  final String onboardingVersion;

  /// Fail-open defaults — IAP / LINE stay on if Remote Config is unavailable.
  /// Foundation catalog defaults to V7 and Adventure defaults to A2.
  /// Publish `v2` or `v2_legacy` to roll production back.
  static const defaults = FeatureFlags(
    iapEnabled: true,
    lineOpenChatEnabled: true,
    foundationPathVersion: 'v7',
    adventureCourseVersion: 'a2',
    liveTalkEnabled: false,
    bugReportChannel: bugReportChannelLine,
    bugReportLineUrl: AppConstants.bugReportLineUrl,
  );
}

/// Reads feature flags from Firebase Remote Config.
/// Fail-open: any error / unsupported platform → [FeatureFlags.defaults].
class FeatureFlagsRemoteConfig {
  FeatureFlagsRemoteConfig({FirebaseRemoteConfig? remoteConfig})
      : _remoteConfig = remoteConfig;

  FirebaseRemoteConfig? _remoteConfig;

  static const _fetchDeadline = Duration(seconds: 12);

  Future<FeatureFlags> fetchFlags() async {
    if (!kIsWeb &&
        defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.android) {
      return FeatureFlags.defaults;
    }

    if (Firebase.apps.isEmpty) {
      debugPrint(
          'Feature flags Remote Config skipped (Firebase not initialized)');
      return FeatureFlags.defaults;
    }

    try {
      return await _fetchOnce().timeout(
        _fetchDeadline,
        onTimeout: () {
          debugPrint('Feature flags Remote Config timed out (fail-open)');
          return FeatureFlags.defaults;
        },
      );
    } catch (e, st) {
      debugPrint('Feature flags Remote Config failed (fail-open): $e\n$st');
      return FeatureFlags.defaults;
    }
  }

  Future<FeatureFlags> _fetchOnce() async {
    final remoteConfig = _remoteConfig ?? FirebaseRemoteConfig.instance;
    _remoteConfig = remoteConfig;

    await remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(minutes: 5),
      ),
    );
    await remoteConfig.setDefaults(const {
      FeatureFlagsRemoteConfigKeys.keyIapEnabled: true,
      FeatureFlagsRemoteConfigKeys.keyLineOpenChatEnabled: true,
      FeatureFlagsRemoteConfigKeys.keyFoundationPathVersion: 'v7',
      FeatureFlagsRemoteConfigKeys.keyAdventureCourseVersion: 'a2',
      FeatureFlagsRemoteConfigKeys.keyDailySpeakEnabled: true,
      FeatureFlagsRemoteConfigKeys.keyReferralEnabled: true,
      FeatureFlagsRemoteConfigKeys.keyOnboardingVersion: 'v2',
      FeatureFlagsRemoteConfigKeys.keyProMaxPresale: PresaleConfig.defaultJson,
      FeatureFlagsRemoteConfigKeys.keyProLaunchOffer:
          ProLaunchOfferConfig.defaultJson,
      FeatureFlagsRemoteConfigKeys.keyYearlyOfferEndsAt:
          yearlyOfferEndsAtDefaultIso,
      FeatureFlagsRemoteConfigKeys.keyYearRecapHidesAt:
          yearRecapHidesAtDefaultIso,
      FeatureFlagsRemoteConfigKeys.keySubscriptionSaleEnabled: false,
      FeatureFlagsRemoteConfigKeys.keyLiveTalkEnabled: false,
      FeatureFlagsRemoteConfigKeys.keyLiveTalkOfficialSpeakTrials: 1,
      FeatureFlagsRemoteConfigKeys.keyGamesGridColumns: 3,
      FeatureFlagsRemoteConfigKeys.keyClipsEnabled: false,
      FeatureFlagsRemoteConfigKeys.keyClipsLockEnabled: false,
      FeatureFlagsRemoteConfigKeys.keyMembershipSalesHero:
          FeatureFlags.membershipSalesHeroCard,
      FeatureFlagsRemoteConfigKeys.keyTapModeEnabled: true,
      FeatureFlagsRemoteConfigKeys.keyBugReportChannel:
          FeatureFlags.bugReportChannelLine,
      FeatureFlagsRemoteConfigKeys.keyBugReportLineUrl:
          AppConstants.bugReportLineUrl,
    });

    await remoteConfig.fetchAndActivate();

    final lineUrl = _remoteString(
      remoteConfig,
      FeatureFlagsRemoteConfigKeys.keyBugReportLineUrl,
    );

    return FeatureFlags(
      iapEnabled:
          remoteConfig.getBool(FeatureFlagsRemoteConfigKeys.keyIapEnabled),
      lineOpenChatEnabled: remoteConfig
          .getBool(FeatureFlagsRemoteConfigKeys.keyLineOpenChatEnabled),
      foundationPathVersion: remoteConfig
          .getString(FeatureFlagsRemoteConfigKeys.keyFoundationPathVersion),
      adventureCourseVersion: remoteConfig
          .getString(FeatureFlagsRemoteConfigKeys.keyAdventureCourseVersion),
      dailySpeakEnabled: remoteConfig
          .getBool(FeatureFlagsRemoteConfigKeys.keyDailySpeakEnabled),
      referralEnabled:
          remoteConfig.getBool(FeatureFlagsRemoteConfigKeys.keyReferralEnabled),
      onboardingVersion: remoteConfig
          .getString(FeatureFlagsRemoteConfigKeys.keyOnboardingVersion),
      presale: PresaleConfig.parse(
        _remoteString(
          remoteConfig,
          FeatureFlagsRemoteConfigKeys.keyProMaxPresale,
        ),
      ),
      proLaunchOffer: ProLaunchOfferConfig.parse(
        _remoteString(
          remoteConfig,
          FeatureFlagsRemoteConfigKeys.keyProLaunchOffer,
        ),
      ),
      yearlyOfferEndsAt: remoteConfig
          .getString(FeatureFlagsRemoteConfigKeys.keyYearlyOfferEndsAt),
      yearRecapHidesAt: remoteConfig
          .getString(FeatureFlagsRemoteConfigKeys.keyYearRecapHidesAt),
      subscriptionSaleEnabled: remoteConfig
          .getBool(FeatureFlagsRemoteConfigKeys.keySubscriptionSaleEnabled),
      liveTalkEnabled:
          remoteConfig.getBool(FeatureFlagsRemoteConfigKeys.keyLiveTalkEnabled),
      officialSpeakTrials: FeatureFlags.parseOfficialSpeakTrials(
        remoteConfig.getInt(
          FeatureFlagsRemoteConfigKeys.keyLiveTalkOfficialSpeakTrials,
        ),
      ),
      gamesGridColumns: FeatureFlags.parseGamesGridColumns(
        remoteConfig.getInt(FeatureFlagsRemoteConfigKeys.keyGamesGridColumns),
      ),
      clipsEnabled:
          remoteConfig.getBool(FeatureFlagsRemoteConfigKeys.keyClipsEnabled),
      clipsLockEnabled: remoteConfig
          .getBool(FeatureFlagsRemoteConfigKeys.keyClipsLockEnabled),
      membershipSalesHero: remoteConfig
          .getString(FeatureFlagsRemoteConfigKeys.keyMembershipSalesHero),
      tapModeEnabled:
          remoteConfig.getBool(FeatureFlagsRemoteConfigKeys.keyTapModeEnabled),
      bugReportChannel: remoteConfig
          .getString(FeatureFlagsRemoteConfigKeys.keyBugReportChannel),
      bugReportLineUrl:
          lineUrl.isEmpty ? AppConstants.bugReportLineUrl : lineUrl,
    );
  }

  /// JSON-typed RC params still come through as a string payload.
  static String _remoteString(FirebaseRemoteConfig remoteConfig, String key) {
    final asString = remoteConfig.getString(key).trim();
    if (asString.isNotEmpty) return asString;
    return remoteConfig.getValue(key).asString().trim();
  }
}
