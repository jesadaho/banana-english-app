import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../config/api_config.dart';

/// Google sample rewarded units. Safe for debug and profile builds.
const _testAndroidRewarded = 'ca-app-pub-3940256099942544/5224354917';
const _testIosRewarded = 'ca-app-pub-3940256099942544/1712485313';

/// Release IDs are filled from the AdMob console. Empty means this build
/// must not request a real ad.
const releaseAndroidAppId = 'ca-app-pub-5328867690267756~8224675497';
const releaseIosAppId = 'ca-app-pub-5328867690267756~1225665642';
const releaseAndroidRewarded = 'ca-app-pub-5328867690267756/8296314331';
const releaseIosRewarded = 'ca-app-pub-5328867690267756/1960162811';

bool get admobSupported =>
    !kIsWeb && (Platform.isAndroid || Platform.isIOS);

/// Debug, profile, and any build pointed at staging use Google's test unit.
/// A release build on production uses the real AdMob unit.
bool useGoogleTestRewardedAds({
  required bool releaseMode,
  required String apiBaseUrl,
}) {
  if (!releaseMode) return true;
  return apiBaseUrl.toLowerCase().contains('staging');
}

String? rewardedAdUnitId() {
  if (!admobSupported) return null;
  if (useGoogleTestRewardedAds(
    releaseMode: kReleaseMode,
    apiBaseUrl: ApiConfig.baseUrl,
  )) {
    return Platform.isIOS ? _testIosRewarded : _testAndroidRewarded;
  }
  final id = Platform.isIOS ? releaseIosRewarded : releaseAndroidRewarded;
  return id.isEmpty ? null : id;
}