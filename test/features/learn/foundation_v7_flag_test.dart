import 'package:banana_english/core/config/api_config.dart';
import 'package:banana_english/core/services/feature_flags_remote_config.dart';
import 'package:banana_english/features/learn/data/foundation_path_providers.dart';
import 'package:banana_english/features/learn/domain/foundation_path_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FeatureFlags flags(String version) => FeatureFlags(
        iapEnabled: true,
        lineOpenChatEnabled: true,
        foundationPathVersion: version,
      );

  test('defaults to v7 and only rolls back when v2 is explicit', () {
    expect(FoundationPathVersion.parse('v7'), FoundationPathVersion.v7);
    expect(FoundationPathVersion.parse(''), FoundationPathVersion.v7);
    expect(FoundationPathVersion.parse('v8'), FoundationPathVersion.v7);
    expect(FoundationPathVersion.parse('v2'), FoundationPathVersion.v2);
    expect(FoundationPathVersion.parse('2'), FoundationPathVersion.v2);
  });

  test('staging and local always use Foundation V7', () {
    expect(
      resolveFoundationPathVersion(
        environment: ApiEnvironment.staging,
        flags: flags('v2'),
      ),
      FoundationPathVersion.v7,
    );
    expect(
      resolveFoundationPathVersion(
        environment: ApiEnvironment.local,
        flags: flags('v2'),
      ),
      FoundationPathVersion.v7,
    );
  });

  test('production follows Remote Config foundation_path_version', () {
    expect(
      resolveFoundationPathVersion(
        environment: ApiEnvironment.production,
        flags: FeatureFlags.defaults,
      ),
      FoundationPathVersion.v7,
    );
    expect(
      resolveFoundationPathVersion(
        environment: ApiEnvironment.production,
        flags: flags('v2'),
      ),
      FoundationPathVersion.v2,
    );
  });
}
