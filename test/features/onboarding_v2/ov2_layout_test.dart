import 'dart:io';

import 'package:banana_english/features/settings/domain/default_avatars.dart';
import 'package:banana_english/core/widgets/catalog_avatar.dart';
import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/features/journey/presentation/widgets/placement_rank_chip.dart';
import 'package:banana_english/features/landing/presentation/widgets/ai_policy_dialog.dart';
import 'package:banana_english/features/onboarding_v2/domain/onboarding_v2_state.dart';
import 'package:banana_english/features/onboarding_v2/presentation/ov2_flow_screens.dart';
import 'package:banana_english/features/onboarding_v2/presentation/ov2_survey_screens.dart';
import 'package:banana_english/features/onboarding_v2/presentation/widgets/ov2_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _phones = {
  'small': Size(360, 640),
  'regular': Size(390, 844),
  'tablet': Size(820, 1180),
};

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  Size size, {
  String band = 'A2',
}) async {
  SharedPreferences.setMockInitialValues({AppConstants.contentLocaleKey: 'th'});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        latestPlacementBetterThanPercentProvider
            .overrideWith((ref) async => 81),
        onboardingV2Provider.overrideWith(
          (ref) => OnboardingV2Notifier()
            ..startPreview()
            ..setPlacementResult(band, payload: {'publicResult': band}),
        ),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  final screens = <String, Widget>{
    'welcome': const Ov2LandingScreen(preview: true),
    'name': const Ov2NameScreen(),
    'about': const Ov2AboutYouScreen(),
    'source': const Ov2SourceScreen(),
    'path': const Ov2PathScreen(),
    'mic': const Ov2MicScreen(next: Ov2MicNext.placement),
    'result': const Ov2PlacementResultScreen(),
    'notify': const Ov2NotifyScreen(source: 'placement'),
    'ready': const Ov2ReadyScreen(),
  };
  for (final phone in _phones.entries) {
    for (final screen in screens.entries) {
      testWidgets('${screen.key} fits on a ${phone.key} screen',
          (tester) async {
        await _pump(tester, screen.value, phone.value);
        expect(tester.takeException(), isNull);
        for (final s in tester.stateList<ScrollableState>(
          find.byType(Scrollable),
        )) {
          if (s.axisDirection != AxisDirection.down) continue;
          expect(s.position.maxScrollExtent, 0, reason: 'page scrolls');
        }
      });
    }
  }

  testWidgets('onboarding privacy dialog uses the raised primary action',
      (tester) async {
    await _pump(tester, const Ov2PathScreen(), _phones['regular']!);
    await tester.tap(find.text('วัดระดับของฉัน'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AiPolicyDialog);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.byType(Ov2PrimaryButton)),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.byIcon(Icons.close)),
    );
    await tester.pumpAndSettle();
    expect(dialog, findsNothing);
  });

  testWidgets('path and mic titles share the same vertical position',
      (tester) async {
    final size = _phones['regular']!;
    await _pump(tester, const Ov2PathScreen(), size);
    final pathTitle = tester.getTopLeft(find.byType(Ov2Title)).dy;
    final pathIcon = tester.getSize(
      find.descendant(of: find.byType(Ov2Hero), matching: find.byType(Image)),
    );
    await _pump(tester, const Ov2MicScreen(next: Ov2MicNext.placement), size);
    expect(tester.getTopLeft(find.byType(Ov2Title)).dy, closeTo(pathTitle, 1));
    final micIcon = tester.getSize(
      find.descendant(of: find.byType(Ov2Hero), matching: find.byType(Image)),
    );
    expect(pathIcon.width, closeTo(micIcon.width * .91, 1));
  });

  testWidgets('swiping or tapping picks a character and keeps the name',
      (tester) async {
    await _pump(tester, const Ov2NameScreen(), _phones['regular']!);
    await tester.enterText(find.byType(TextField), 'Nan');
    final free =
        DefaultAvatars.all.where((a) => a.isFree && !a.hidden).toList();
    String middle() => tester
        .widgetList<CatalogAvatar>(find.byType(CatalogAvatar))
        .reduce((a, b) {
          double off(CatalogAvatar w) =>
              (tester.getCenter(find.byWidget(w)).dx - 195).abs();
          return off(a) < off(b) ? a : b;
        })
        .avatarId!;
    final first = free.indexWhere((a) => a.id == middle());
    expect(first, isNot(-1));

    // One back from the first is the last: it goes round.
    await tester.drag(find.byType(PageView), const Offset(140, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(middle(), free[(first - 1) % free.length].id);

    // The one beside it can be tapped.
    await tester.tapAt(tester.getCenter(find.byType(PageView)) +
        const Offset(140, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(middle(), free[first].id);

    expect(find.text('Nan'), findsOneWidget);
    for (final a in free) {
      expect(find.text(a.nameFor(english: false)), findsNothing);
    }
  });

  for (final phone in {'small': 260.0, 'regular': 336.0}.entries) {
    testWidgets('name field stays above the keyboard on a ${phone.key} screen',
        (tester) async {
      await _pump(tester, const Ov2NameScreen(), _phones[phone.key]!);
      tester.view.viewInsets = FakeViewPadding(bottom: phone.value);
      await tester.showKeyboard(find.byType(TextField));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      final top = _phones[phone.key]!.height - phone.value;
      expect(tester.getRect(find.byType(Ov2PrimaryButton)).bottom,
          lessThanOrEqualTo(top));
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(Ov2PrimaryButton)).top),
      );
      expect(find.text('ให้เราเรียกคุณว่าอะไร?').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('a social source asks one more question before continuing',
      (tester) async {
    await _pump(tester, const Ov2SourceScreen(), _phones['small']!);
    Ov2PrimaryButton button() => tester.widget(find.byType(Ov2PrimaryButton));
    expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.shopping_bag_outlined), findsOneWidget);
    expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
    await tester.tap(find.text('TikTok'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(button().onPressed, isNull);
    // The follow-up is on screen without scrolling by hand.
    await tester.tap(find.text('ครีเอเตอร์'));
    await tester.pump();
    expect(button().onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  test('every badge, brand mark and platform icon file exists', () {
    expect(File(Ov2Assets.logo).existsSync(), isTrue);
    for (final band in const [
      'Seed',
      'Seed+',
      'Seed++',
      'A1',
      'A1+',
      'A2',
      'A2+',
      'B1',
    ]) {
      expect(File(Ov2Assets.levelBadge(band)!).existsSync(), isTrue);
    }
    for (final id in const [
      'facebook',
      'tiktok',
      'instagram',
      'threads',
      'google',
    ]) {
      expect(File(Ov2Assets.source(id)).existsSync(), isTrue);
    }
  });

  testWidgets('an unknown result still shows its text', (tester) async {
    await _pump(
      tester,
      const Ov2PlacementResultScreen(),
      _phones['regular']!,
      band: 'ยังประเมินไม่ได้',
    );
    expect(find.text('ยังประเมินไม่ได้'), findsOneWidget);
  });
}
