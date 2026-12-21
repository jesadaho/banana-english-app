import 'package:banana_english/core/ads/admob_ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('staging release builds still request the Google test ad', () {
    expect(
      useGoogleTestRewardedAds(
        releaseMode: true,
        apiBaseUrl: 'https://banana-english-api-staging.up.railway.app',
      ),
      isTrue,
    );
  });

  test('production release builds request the real ad unit', () {
    expect(
      useGoogleTestRewardedAds(
        releaseMode: true,
        apiBaseUrl: 'https://banana-english-api-production.up.railway.app',
      ),
      isFalse,
    );
  });

  test('debug builds request the Google test ad', () {
    expect(
      useGoogleTestRewardedAds(
        releaseMode: false,
        apiBaseUrl: 'https://banana-english-api-production.up.railway.app',
      ),
      isTrue,
    );
  });
}
