import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/core/services/app_version.dart';
import 'package:banana_english/core/services/force_update_remote_config.dart';

void main() {
  group('compareAppVersions', () {
    test('orders patch / minor / major correctly', () {
      expect(compareAppVersions('1.0.20', '1.1.0'), lessThan(0));
      expect(compareAppVersions('1.1.0', '1.0.20'), greaterThan(0));
      expect(compareAppVersions('1.1.0', '1.1.0'), 0);
      expect(compareAppVersions('2.0.0', '1.9.9'), greaterThan(0));
    });

    test('ignores build metadata', () {
      expect(compareAppVersions('1.0.20+20', '1.1.0'), lessThan(0));
      expect(compareAppVersions('1.1.0-beta', '1.1.0'), 0);
    });
  });

  group('ForceUpdateRemoteConfig.parseStatus', () {
    test('requires update when below minVersion', () {
      final status = ForceUpdateRemoteConfig.parseStatus(
        configJson: '{"minVersion":"1.1.0"}',
        currentVersion: '1.0.20',
      );
      expect(status.required, isTrue);
      expect(status.minVersion, '1.1.0');
      expect(status.currentVersion, '1.0.20');
      expect(status.title, isNotEmpty);
    });

    test('inactive when current meets minVersion', () {
      final status = ForceUpdateRemoteConfig.parseStatus(
        configJson: '{"minVersion":"1.1.0"}',
        currentVersion: '1.1.0',
      );
      expect(status.required, isFalse);
    });

    test('inactive when minVersion empty or missing', () {
      expect(
        ForceUpdateRemoteConfig.parseStatus(
          configJson: '{"minVersion":""}',
          currentVersion: '1.0.0',
        ).required,
        isFalse,
      );
      expect(
        ForceUpdateRemoteConfig.parseStatus(
          configJson: '{}',
          currentVersion: '1.0.0',
        ).required,
        isFalse,
      );
    });

    test('fail-open on invalid JSON', () {
      final status = ForceUpdateRemoteConfig.parseStatus(
        configJson: 'not-json',
        currentVersion: '1.0.0',
      );
      expect(status.required, isFalse);
    });

    test('reads optional copy and store urls', () {
      final status = ForceUpdateRemoteConfig.parseStatus(
        configJson: '{"minVersion":"9.0.0","title":"Update","message":"Please",'
            '"androidStoreUrl":"https://example.com/a",'
            '"iosStoreUrl":"https://example.com/i"}',
        currentVersion: '1.0.0',
      );
      expect(status.required, isTrue);
      expect(status.title, 'Update');
      expect(status.message, 'Please');
      expect(status.androidStoreUrl, 'https://example.com/a');
      expect(status.iosStoreUrl, 'https://example.com/i');
    });
  });
}
