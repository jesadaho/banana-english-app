import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/features/journey/presentation/widgets/placement_rank_chip.dart';
import 'package:banana_english/features/onboarding_v2/domain/onboarding_v2_state.dart';
import 'package:banana_english/features/onboarding_v2/presentation/ov2_flow_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(
  WidgetTester tester,
  int? betterThan, {
  String band = 'Seed+',
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        latestPlacementBetterThanPercentProvider
            .overrideWith((ref) async => betterThan),
        onboardingV2Provider.overrideWith(
          (ref) => OnboardingV2Notifier()
            ..setPlacementResult(band, payload: {'publicResult': band}),
        ),
      ],
      child: const MaterialApp(home: Ov2PlacementResultScreen()),
    ),
  );
  await tester.pump(const Duration(seconds: 3));
}

/// The band is shown as its badge picture.
Finder _badge(String band) => find.byWidgetPredicate(
      (w) => w is Image && w.semanticLabel == band,
    );

void main() {
  testWidgets('result card shows Top X% of Banana English testers',
      (tester) async {
    await _pump(tester, 81);
    expect(_badge('Seed+'), findsOneWidget);
    expect(find.text('Top 19%'), findsOneWidget);
    expect(find.text('ของผู้เข้าสอบ Banana English'), findsOneWidget);
  });

  testWidgets('no rank line without a rank', (tester) async {
    await _pump(tester, null);
    expect(find.textContaining('Top'), findsNothing);
  });

  testWidgets('Seed result hides Top % even when a rank exists', (tester) async {
    await _pump(tester, 10, band: 'Seed');
    expect(_badge('Seed'), findsOneWidget);
    expect(find.textContaining('Top'), findsNothing);
  });
}
