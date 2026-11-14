import 'package:flutter/foundation.dart';

abstract final class RevenueCatConfig {
  /// RevenueCat Test Store key — used when dart-define is omitted.
  /// Override for production:
  /// `--dart-define=REVENUECAT_IOS_KEY=appl_xxx --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx`
  static const _testStoreKey = 'test_TWuUohTwJKLrbkaZPBBXeJVnrgx';

  static const iosKey = String.fromEnvironment(
    'REVENUECAT_IOS_KEY',
    defaultValue: _testStoreKey,
  );
  static const androidKey = String.fromEnvironment(
    'REVENUECAT_ANDROID_KEY',
    defaultValue: _testStoreKey,
  );

  static bool get isConfigured {
    if (kIsWeb) return false;
    final key = platformApiKey;
    if (key == null || key.isEmpty) return false;
    // RevenueCat kills a release APK that still has the Test Store key.
    if (key.startsWith('test_') && !kDebugMode) return false;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => iosKey.isNotEmpty,
      TargetPlatform.android => androidKey.isNotEmpty,
      _ => false,
    };
  }

  static String? get platformApiKey {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => iosKey,
      TargetPlatform.android => androidKey,
      _ => null,
    };
  }
}
