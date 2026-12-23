import 'dart:async';

import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/core/services/audio_playback_service.dart';
import 'package:banana_english/core/services/audio_recording_service.dart';
import 'package:banana_english/core/services/tts_service.dart';
import 'package:banana_english/data/mock/mock_repositories.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/chat_room/presentation/mic_permission_screen.dart';
import 'package:banana_english/features/conversation_films/conversation_film.dart';
import 'package:banana_english/features/conversation_opening/conversation_opening.dart';
import 'package:banana_english/features/conversation_opening/conversation_play_screen.dart';
import 'package:banana_english/features/conversation_opening/conversation_start_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

SimulationConfig _config(String id, {bool drill = false}) => SimulationConfig(
      simulationId: id,
      title: 'Order a drink',
      missionNumber: 1,
      missionTitleTh: 'สั่งเครื่องดื่ม',
      scenarioTh: 'อยู่ที่ร้านกาแฟ',
      goalsTh: const ['สั่งเครื่องดื่มกับพนักงาน', 'ขอบคุณพนักงาน'],
      introGoalsTh: const ['สั่งเครื่องดื่ม', 'ขอบคุณ'],
      introGoalIndexes: const [0, 1],
      difficulty: 'easy',
      estimatedMinutes: 3,
      bananaCost: 3,
      systemInstruction: '',
      successCriteria: const ['a', 'b'],
      maxTurns: 4,
      vocabDrill: drill
          ? const [
              VocabDrillWord(word: 'tea', pronunciation: 'ที', meaningTh: 'ชา'),
            ]
          : const [],
    );

class _Mic extends Fake implements AudioRecordingService {
  bool granted = false;

  @override
  Future<bool> hasPermission({bool request = false}) async => granted;

  @override
  Future<bool> requestPermission() async => granted = true;

  @override
  Future<void> warmUp() async {}
}

class _Tts extends Fake implements TtsService {
  @override
  Future<void> stop() async {}
}

class _Playback extends Fake implements AudioPlaybackService {
  @override
  Future<void> stop({bool resetCloudTtsFallback = false}) async {}
}

class _Sessions extends MockSessionRepository {
  int started = 0;
  Duration wait = Duration.zero;

  @override
  Future<StartSimulationResult> startSimulation(String id,
      {bool isDailyMission = false}) async {
    started++;
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    return super.startSimulation('coffee_order_easy');
  }
}

void main() {
  testWidgets('allowing the microphone comes back to the scene',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {AppConstants.contentLocaleKey: 'th'});
    final prefs = await SharedPreferences.getInstance();
    bool? ready;
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () async =>
                ready = await ensureMicBeforeOpening(context, ref),
            child: const Text('go'),
          ),
        ),
      ),
      GoRoute(
        path: '/mic-permission',
        builder: (_, state) => MicPermissionScreen(
            nextRoute: state.uri.queryParameters['next'] ?? '/'),
      ),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioRecordingServiceProvider.overrideWithValue(_Mic()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    // Leaving without it stays at the card.
    await tester.tap(find.text('ย้อนกลับ'));
    await tester.pumpAndSettle();
    expect(ready, isFalse);

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ไปต่อเลย'));
    await tester.pumpAndSettle();
    expect(ready, isTrue);
    expect(find.text('go'), findsOneWidget);
  });

  const id = 'foundation_first_conversation';

  /// The path, with the popup's and the play page's real routes above it.
  Future<(GoRouter, _Sessions)> pump(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    bool seen = false,
    int bananas = 20,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      AppConstants.contentLocaleKey: 'th',
      AppConstants.bananaBalanceKey: bananas,
      if (seen) 'conversation_opening_seen_$id': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final sessions = _Sessions();
    final router = GoRouter(initialLocation: '/train', routes: [
      GoRoute(path: '/train', builder: (_, __) => const Text('path')),
      GoRoute(
        path: '/mission/:id',
        pageBuilder: (_, state) => conversationStartPopupPage(
          pageKey: state.pageKey,
          child: const ConversationStartPopup.simulation(
              id: id, film: ConversationFilm.max),
        ),
      ),
      GoRoute(
        path: '/mission/:id/play',
        builder: (_, state) => ConversationPlayScreen(
          id: id,
          film: ConversationFilm.max,
          watch: state.uri.queryParameters['watch'] == '1',
        ),
      ),
      GoRoute(
          path: '/chat/simulation/:id', builder: (_, __) => const Text('chat')),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        useMockProvider.overrideWithValue(true),
        userProfileProvider.overrideWith((ref) => throw StateError('none')),
        audioRecordingServiceProvider.overrideWithValue(_Mic()..granted = true),
        ttsServiceProvider.overrideWithValue(_Tts()),
        audioPlaybackServiceProvider.overrideWithValue(_Playback()),
        sessionRepositoryProvider.overrideWithValue(sessions),
        simulationByIdProvider
            .overrideWith((ref, id) async => _config(id, drill: true)),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    return (router, sessions);
  }

  Future<void> start(WidgetTester tester) async {
    await tester.tap(find.text('เริ่มคุย'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(ConversationLoadingPage).evaluate().isNotEmpty) return;
    }
  }

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('the popup opens over the path at $size', (tester) async {
      final (router, _) = await pump(tester, size: size);
      unawaited(router.push('/mission/$id'));
      await tester.pumpAndSettle();
      expect(find.text('path'), findsOneWidget);
      expect(find.text('สั่งเครื่องดื่ม · ขอบคุณ'), findsOneWidget);
      expect(find.text('เริ่มคุย'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('ซ้อมออกเสียงก่อน'), findsOneWidget);
      expect(find.text('ดูฉากเปิดอีกครั้ง'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('ปิด'));
      await tester.pumpAndSettle();
      expect(find.text('เริ่มคุย'), findsNothing);
      expect(find.text('path'), findsOneWidget);
    });
  }

  testWidgets('a tap beside the popup closes it', (tester) async {
    final (router, _) = await pump(tester);
    unawaited(router.push('/mission/$id'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(195, 200));
    await tester.pumpAndSettle();
    expect(find.text('เริ่มคุย'), findsNothing);
  });

  testWidgets('opened from a result page, it gets the path below it',
      (tester) async {
    final (router, _) = await pump(tester);
    router.go('/mission/$id');
    await tester.pumpAndSettle();
    expect(find.text('path'), findsOneWidget);
    expect(find.text('เริ่มคุย'), findsOneWidget);
    expect(router.canPop(), isTrue);
  });

  testWidgets('without enough bananas nothing starts', (tester) async {
    final (router, sessions) = await pump(tester, bananas: 1);
    unawaited(router.push('/mission/$id'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('เริ่มคุย'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ConversationLoadingPage), findsNothing);
    expect(find.text('กล้วยหมดแล้ว'), findsOneWidget);
    expect(sessions.started, 0);
  });

  testWidgets('a scene seen before: loading page, then the chat',
      (tester) async {
    final (router, sessions) = await pump(tester, seen: true);
    unawaited(router.push('/mission/$id'));
    await tester.pumpAndSettle();
    expect(find.text('ดูฉากเปิดอีกครั้ง'), findsOneWidget);
    await start(tester);
    expect(find.text('กำลังเตรียมห้องสนทนา...'), findsOneWidget);
    expect(find.text('chat'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('chat'), findsOneWidget);
    expect(sessions.started, 1);
  });

  testWidgets('the first time the scene plays after the loading page',
      (tester) async {
    final (router, sessions) = await pump(tester);
    unawaited(router.push('/mission/$id'));
    await tester.pumpAndSettle();
    await start(tester);
    expect(find.byType(ConversationLoadingPage), findsOneWidget);
    expect(find.text('ข้าม'), findsNothing);
    // Without a sound player the scene gives up on its sound after a while.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ConversationLoadingPage), findsNothing);
    expect(sessions.started, 1);
    await tester.tap(find.text('ข้าม'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('chat'), findsOneWidget);
    expect(sessions.started, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 13));
  });

  testWidgets(
      'a slow session keeps the scene waiting, not the learner after it',
      (tester) async {
    final (router, sessions) = await pump(tester);
    sessions.wait = const Duration(seconds: 12);
    unawaited(router.push('/mission/$id'));
    await tester.pumpAndSettle();
    await start(tester);
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ConversationLoadingPage), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ConversationLoadingPage), findsNothing);
    expect(find.text('ข้าม'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 13));
  });

  test('a session started early is used once, and not started twice', () async {
    final prefetch = ConversationPrefetch();
    var started = 0;
    Future<Object> session() async => 'session ${++started}';
    unawaited(prefetch.start('x', session));
    unawaited(prefetch.start('x', session));
    expect(started, 1);
    expect(prefetch.take<String>('y'), isNull);
    await pumpEventQueue();
    expect(prefetch.isReady('x'), isTrue);
    expect(await prefetch.take<String>('x'), 'session 1');
    expect(prefetch.isReady('x'), isFalse);
    expect(prefetch.take<String>('x'), isNull);
  });

  test('a session that failed is asked for again', () async {
    final prefetch = ConversationPrefetch();
    await expectLater(
        prefetch.start('x', () async => throw StateError('offline')),
        throwsStateError);
    expect(prefetch.take<String>('x'), isNull);
  });
}
