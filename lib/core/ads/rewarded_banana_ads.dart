import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'admob_ids.dart';

/// Loads one rewarded ad. Returns true only when the learner earns the reward.
class RewardedBananaAds {
  RewardedBananaAds._();

  static Future<void>? _ready;

  static Future<void> ensureStarted() {
    if (!admobSupported) return Future.value();
    return _ready ??= MobileAds.instance.initialize().then((_) {});
  }

  static Future<bool> show() async {
    final unit = rewardedAdUnitId();
    if (unit == null) return false;
    await ensureStarted();
    final done = Completer<bool>();
    await RewardedAd.load(
      adUnitId: unit,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          var earned = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              if (!done.isCompleted) done.complete(earned);
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('Rewarded ad failed to show: $error');
              ad.dispose();
              if (!done.isCompleted) done.complete(false);
            },
          );
          ad.show(
            onUserEarnedReward: (_, __) {
              earned = true;
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Rewarded ad failed to load: $error');
          if (!done.isCompleted) done.complete(false);
        },
      ),
    );
    return done.future;
  }
}
