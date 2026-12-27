import 'dart:io';
import 'dart:ui' as ui;

import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/data/mock/mock_repositories.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/chat_room/domain/chat_character_state.dart';
import 'package:banana_english/features/chat_room/providers/chat_room_provider.dart';
import 'package:banana_english/features/conversation_films/film_chat_room.dart';
import 'package:banana_english/features/onboarding_beach/beach_lines.g.dart';
import 'package:banana_english/features/onboarding_beach/beach_screen.dart';
import 'package:banana_english/features/onboarding_beach/beach_stage.dart';
import 'package:banana_english/features/onboarding_beach/beach_test_room.dart';
import 'package:banana_english/features/onboarding_beach/hello_check.dart';
import 'package:banana_english/features/onboarding_v2/domain/onboarding_v2_state.dart';
import 'package:banana_english/features/onboarding_v2/domain/onboarding_version.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = {
  'small phone': Size(360, 640),
  'phone': Size(390, 844),
  'iPad': Size(820, 1180),
  'iPad sideways': Size(1180, 820),
};

/// The buttons in the order they come, on the way without a test.
const _words = ['ไปด้วยกัน!', 'เริ่มจากพื้นฐานเลย'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global'
    ]) {
      messenger.setMockMethodCallHandler(
          MethodChannel(name), (_) async => null);
    }
  });

  test('Remote Config picks the version', () {
    expect(OnboardingVersion.parse('v1'), OnboardingVersion.v1);
    expect(OnboardingVersion.parse(' V3 '), OnboardingVersion.v3);
    expect(OnboardingVersion.parse('v2'), OnboardingVersion.v2);
    expect(OnboardingVersion.parse(null), OnboardingVersion.v2);
    expect(OnboardingVersion.parse('later'), OnboardingVersion.v2);
    expect(OnboardingVersion.v3.forReader(english: true), OnboardingVersion.v2);
    expect(
        OnboardingVersion.v3.forReader(english: false), OnboardingVersion.v3);
    expect(OnboardingVersion.v1.forReader(english: true), OnboardingVersion.v1);
  });

  test('Hello, however it was written down', () {
    for (final said in [
      'Hello!',
      'hello hello',
      'Halo.',
      'Hallo',
      'Helo',
      'ฮัลโหล',
      'เฮลโล'
    ]) {
      expect(saidHello(said), isTrue, reason: said);
    }
    for (final said in ['', 'Thank you.', 'the hill', 'ครับ']) {
      expect(saidHello(said), isFalse, reason: said);
    }
  });

  test('every line and sound is there', () {
    for (final name in [
      for (final line in beachLines.keys) 'say_$line',
      'music', 'sea', 'horn', 'gull', 'hop', 'land', 'pop', 'slap', 'ok', //
      'ting', 'whoosh', 'win',
    ]) {
      expect(
          File('assets/audio/onboarding_beach/$name.mp3').existsSync(), isTrue,
          reason: name);
    }
  });

  test('draws the beach, the deck and the sea', () {
    final stage = BeachStage.instance..start();
    void run(double seconds) {
      for (var t = 0.0; t < seconds; t += .1) {
        stage.step(.1);
        final recorder = ui.PictureRecorder();
        stage.paint(Canvas(recorder));
        recorder.endRecording().dispose();
      }
    }

    run(2);
    stage
      ..gullOff()
      ..stepUp()
      ..toot();
    for (final pose in [
      'shock',
      'yay',
      'both',
      'wave',
      'look',
      'boat',
      'ask'
    ]) {
      stage.pose(pose);
      run(.5);
    }
    stage
      ..lookCool()
      ..pose('cool');
    run(2);
    stage.lookCoolEnd();
    run(5);
    stage
      ..iris(1)
      ..deck();
    run(1);
    stage
      ..iris(0)
      ..pose('five')
      ..offerFive(true);
    run(1);
    stage
      ..offerFive(false)
      ..slap()
      ..setChat(true)
      ..pose('listen');
    run(1.5);
    expect(stage.chatLook, greaterThan(.95));
    stage
      ..setChat(false)
      ..dropHat();
    run(1.3);
    stage
      ..catchHat()
      ..pose('sail')
      ..sail();
    run(5);
    stage.atSea();
    run(3);
  });

  test('the picture covers every screen it fills', () {
    for (final size in _sizes.values) {
      for (final look in [0.0, 1.0]) {
        final fit = BeachFit(size, look);
        final all = fit.toScreen(const Rect.fromLTWH(0, 0, 1080, 1920));
        expect(all.left, lessThanOrEqualTo(.01));
        expect(all.top, lessThanOrEqualTo(.01));
        expect(all.right, greaterThanOrEqualTo(size.width - .01));
        expect(all.bottom, greaterThanOrEqualTo(size.height - .01));
      }
    }
  });

  for (final entry in _sizes.entries) {
    testWidgets('walks to the first word on a ${entry.key}', (tester) async {
      SharedPreferences.setMockInitialValues(
          {AppConstants.contentLocaleKey: 'th'});
      final prefs = await SharedPreferences.getInstance();
      tester.view
        ..physicalSize = entry.value
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        initialLocation: OnboardingV2Routes.beach,
        routes: [
          GoRoute(
              path: OnboardingV2Routes.beach,
              pageBuilder: (_, state) => beachPage(state, const BeachScreen())),
          GoRoute(
              path: '/settings', builder: (_, __) => const Text('settings')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          sessionRepositoryProvider.overrideWithValue(MockSessionRepository()),
          onboardingV2Provider.overrideWith((ref) => OnboardingV2Notifier()
            ..startPreview(beach: true)
            ..setName('เมย์')),
        ],
        child: MaterialApp.router(routerConfig: router),
      ));

      Future<void> until(Finder finder) async {
        for (var i = 0; i < 400 && finder.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        }
        expect(finder, findsOneWidget);
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      }

      for (final word in _words) {
        await until(find.text(word));
        await tester.tap(find.text(word));
      }
      await until(find.text('แตะไฮไฟฟ์!'));
      await tester.tapAt(
          tester.getCenter(find.text('แตะไฮไฟฟ์!')) - const Offset(0, 60));
      await until(find.text('กดค้างไว้ แล้วพูด Hello!'));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('from the result the boat sails all the way home',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {AppConstants.contentLocaleKey: 'th'});
    final prefs = await SharedPreferences.getInstance();
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: OnboardingV2Routes.beach,
      routes: [
        GoRoute(
            path: OnboardingV2Routes.beach,
            pageBuilder: (_, state) =>
                beachPage(state, const BeachScreen(start: BeachStart.result))),
        GoRoute(path: '/settings', builder: (_, __) => const Text('home')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        onboardingV2Provider.overrideWith((ref) => OnboardingV2Notifier()
          ..startPreview(beach: true)
          ..setPlacementResult('Seed+',
              payload: {'publicResult': 'Seed+', 'answeredEarly': 3})),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    Future<void> until(String text) async {
      for (var i = 0; i < 400 && find.text(text).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(text), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    }

    await until('ระดับเบื้องต้น');
    for (final word in ['ไปต่อ', 'ไว้ทีหลัง', 'ฉันพร้อมแล้ว →']) {
      await until(word);
      await tester.tap(find.text(word));
    }
    await until('home');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the test room has a way out and a skip, and no help',
      (tester) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var skipped = 0;
    const chat = ChatRoomState(
      isLoading: false,
      characterState: ChatCharacterState.idle,
      conversationHistory: [
        ChatTurn(speaker: ChatSpeaker.ai, textEn: "What's your name?"),
        ChatTurn(speaker: ChatSpeaker.user, textEn: 'I am May.'),
        ChatTurn(speaker: ChatSpeaker.ai, textEn: 'How are you?'),
        ChatTurn(speaker: ChatSpeaker.user, textEn: '[skip]'),
        ChatTurn(
            speaker: ChatSpeaker.ai,
            textEn: 'Secret words',
            hideNpcTranscript: true),
      ],
    );
    expect(beachAnswers(chat), 1);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FilmChatRoom(
          chat: chat,
          goals: const [],
          cueTh: null,
          test: FilmChatTest(progress: .3, onSkip: () => skipped++),
          closingLabel: 'ดูผลเลย',
          onLeave: () {},
          onReplay: () {},
          onHints: () {},
          onSubtitles: () {},
          onMicStart: () {},
          onMicEnd: () {},
          onContinue: () {},
          onClose: () {},
          onSelectChoice: (_) {},
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byTooltip('ออกจากการวัดระดับ'), findsOneWidget);
    expect(find.text('คำใบ้'), findsNothing);
    expect(find.text('Secret words'), findsNothing);
    expect(find.text('[skip]'), findsNothing);
    await tester.tap(find.byIcon(Icons.skip_next_rounded));
    expect(skipped, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
