import 'package:banana_english/core/config/api_config.dart';
import 'package:banana_english/core/services/feature_flags_remote_config.dart';
import 'package:banana_english/features/live_talk/live_talk_access.dart';
import 'package:banana_english/features/live_talk/presentation/live_talk_section.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults hide Live Talk', () {
    expect(FeatureFlags.defaults.liveTalkEnabled, isFalse);
    expect(liveTalkVisible(FeatureFlags.defaults), isFalse);
    expect(liveTalkVisible(null), isFalse);
  });

  test('flag on shows Live Talk', () {
    const flags = FeatureFlags(
      iapEnabled: true,
      lineOpenChatEnabled: true,
      foundationPathVersion: 'v7',
      liveTalkEnabled: true,
    );
    expect(liveTalkVisible(flags), isTrue);
  });

  test('staging shows create without community admin', () {
    expect(
      liveTalkCanCreate(null, environment: ApiEnvironment.staging),
      isTrue,
    );
    expect(
      liveTalkCanCreate(null, environment: ApiEnvironment.production),
      isFalse,
    );
  });

  test('Seed cannot speak in A1 rooms', () {
    expect(liveTalkCanSpeak('Seed', 'a1'), isFalse);
    expect(liveTalkCanSpeak('A1', 'a1'), isTrue);
    expect(liveTalkCanSpeak('Seed', 'listen_all'), isTrue);
  });

  testWidgets('section is gone when the flag is off', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featureFlagsProvider.overrideWith(
            (ref) async => FeatureFlags.defaults,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: LiveTalkSection())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Live Talk'), findsNothing);
  });
}
