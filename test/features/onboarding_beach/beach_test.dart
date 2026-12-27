import 'dart:io';
import 'dart:ui' as ui;

import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/data/mock/mock_repositories.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/chat_room/domain/chat_character_state.dart';
import 'package:banana_english/features/chat_room/domain/intro_script.dart';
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
      'ting', 'whoosh', 'win', 'throw', 'crack',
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

  test('draws the greeting and every mood of the chat', () {
    final stage = BeachStage.instance..greetScene();
    void run(double seconds) {
      for (var t = 0.0; t < seconds; t += .1) {
        stage.step(.1);
        final recorder = ui.PictureRecorder();
        stage.paint(Canvas(recorder));
        recorder.endRecording().dispose();
      }
    }

    stage
      ..iris(0)
      ..gullOff()
      ..comeCloser();
    run(2);
    stage.chatScene();
    for (final pose in ['talk', 'listen', 'think', 'kind', 'wait']) {
      stage.pose(pose);
      run(.6);
    }
    stage.combo(3);
    run(2.6);
    // Beside a picture he stands smaller, on the left, and comes back.
    stage.aside(true);
    for (final pose in ['think', 'talk']) {
      stage.pose(pose);
      run(1);
    }
    final aside = stage.hand;
    stage.combo(4);
    run(2.6);
    stage.aside(false);
    stage.pose('talk');
    run(1.2);
    expect(stage.hand.dx - aside.dx, greaterThan(150));
    expect(stage.broken, isFalse);
  });

  testWidgets('he thinks, then meets the answer the way the lessons do',
      (tester) async {
    final stage = BeachStage.instance;
    var scores = List<int?>.filled(6, null);
    Future<void> show(ChatCharacterState state, {bool opening = false}) =>
        tester.pumpWidget(MaterialApp(
          home: BeachTeacher(
            screen: const Size(390, 844),
            characterState: state,
            scores: scores,
            opening: opening,
          ),
        ));

    await show(ChatCharacterState.preparingSpeech, opening: true);
    expect(stage.currentPose, 'wait');
    final met = <String>[];
    for (final (i, score) in [2, 2, 2, 1, 0, -1].indexed) {
      await show(ChatCharacterState.listening);
      expect(stage.currentPose, 'listen');
      await show(ChatCharacterState.thinking);
      expect(stage.currentPose, 'think');
      scores = [...scores]..[i] = score;
      await show(ChatCharacterState.preparingSpeech);
      met.add(stage.currentPose);
      await tester.pump(const Duration(seconds: 3));
      await show(ChatCharacterState.speaking);
      expect(stage.currentPose, 'talk');
    }
    // A skipped question is neither right nor wrong: he goes on thinking.
    expect(met, ['yay', 'thumb', 'combo', 'thumb', 'kind', 'think']);
    await tester.pumpWidget(const SizedBox());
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

  for (final entry in _sizes.entries) {
    testWidgets('catches the coconut into the test on a ${entry.key}',
        (tester) async {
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
              pageBuilder: (_, state) =>
                  beachPage(state, const BeachScreen(start: BeachStart.five))),
          GoRoute(
              path: BeachScreen.room, builder: (_, __) => const Text('test')),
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
      Future<void> until(String text) async {
        for (var i = 0; i < 200 && find.text(text).evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        }
        expect(find.text(text), findsOneWidget);
      }

      await until('แตะรับเลย!');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(
          tester.getCenter(find.text('แตะรับเลย!')) - const Offset(0, 60));
      await until('test');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 25));
    });
  }

  testWidgets('without the test the coconut leads to the first words',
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
                beachPage(state, const BeachScreen(start: BeachStart.hello))),
        GoRoute(
            path: OnboardingV2Routes.hello,
            builder: (_, __) => const Text('hello')),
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
    Future<void> until(String text) async {
      for (var i = 0; i < 200 && find.text(text).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
      expect(find.text(text), findsOneWidget);
    }

    await until('แตะรับเลย!');
    await tester.pump(const Duration(milliseconds: 500));
    await tester
        .tapAt(tester.getCenter(find.text('แตะรับเลย!')) - const Offset(0, 60));
    await until('hello');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 25));
  });

  testWidgets('the hello talk is told phrase by phrase, and ends with a way on',
      (tester) async {
    const opening = ChatRoomState(
      isLoading: false,
      characterState: ChatCharacterState.speaking,
      currentTurn: IntroScript.turn1Opening,
      conversationHistory: [IntroScript.turn1Opening],
    );
    late ChatRoomState shown;
    Future<void> show(ChatRoomState chat) => tester.pumpWidget(BeachHelloWords(
          chat: chat,
          builder: (_, chat) {
            shown = chat;
            return const SizedBox();
          },
        ));
    await show(opening);
    // The voice stumbles as it starts: the words do not run ahead.
    await show(opening.copyWith(characterState: ChatCharacterState.idle));
    await show(opening);
    expect(shown.conversationHistory.single.textEn,
        'ยินดีต้อนรับสู่ Banana English ครับ');
    await tester.pump(const Duration(seconds: 9));
    expect(shown.conversationHistory.single.textEn, contains('ไม่ต้องกลัว'));
    expect(shown.conversationHistory.single.textEn, isNot(contains('Hello!')));
    // Cut short: all of it can be read.
    await show(opening.copyWith(characterState: ChatCharacterState.listening));
    expect(shown.conversationHistory.single.textEn, endsWith('Hello!'));
    expect(shown.isClosingTurn, isFalse);
    // Nobody answered: the next lines still show.
    final last = IntroScript.getTurn3ScriptForCase(IntroTurn3Case.silent);
    await show(opening.copyWith(
        characterState: ChatCharacterState.speaking,
        currentTurn: last,
        introUserTurnCount: 2));
    expect(shown.conversationHistory.last.textEn, last.textEn);
    expect(shown.isClosingTurn, isTrue);
  });

  testWidgets('the result is told on the beach, then the reminder',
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
        GoRoute(
            path: OnboardingV2Routes.notify,
            builder: (_, __) => const Text('reminder')),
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
    expect(BeachStage.instance.onDeck, isFalse);
    await tester.tap(find.text('ไปต่อ'));
    await until('reminder');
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
