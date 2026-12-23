import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/core/services/audio_recording_service.dart';
import 'package:banana_english/core/services/groq_stt_service.dart';
import 'package:banana_english/core/widgets/hold_to_speak_mic_button.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/domain/repositories/repositories.dart';
import 'package:banana_english/features/story_talk/data/story_talk_access.dart';
import 'package:banana_english/features/story_talk/presentation/story_talk_screen.dart';
import 'package:banana_english/features/ui_v2/presentation/ui_v2_chrome.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Recorder implements AudioRecordingService {
  bool granted = true;

  @override
  Future<bool> hasPermission({bool request = true}) async => granted;
  @override
  Future<void> warmUp() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Stt implements GroqSttService {
  String next = '';

  @override
  Future<void> startListening({bool shareAudioSession = false}) async {}
  @override
  Future<String> stopAndTranscribe({
    String? prompt,
    Iterable<String> expectedWords = const [],
    String? likelyPhrase,
    String? language = 'en',
  }) async =>
      next;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Games implements MiniGameRepository {
  final calls = <(String, int?, int?)>[];

  @override
  Future<MiniGameRewardResult> complete(
    String gameId, {
    int? correctCount,
    int? totalCount,
    int? hintsUsed,
  }) async {
    calls.add((gameId, correctCount, hintsUsed));
    return const MiniGameRewardResult(
        xpEarned: 10, seedsEarned: 0, alreadyClaimed: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Access implements StoryTalkAccessRepository {
  int cost = 1;
  int? startError;
  final starts = <(String, int)>[];

  @override
  Future<int> bananaCost(String storyId) async => cost;

  @override
  Future<int> start(String storyId, {required int maxBananaCost}) async {
    starts.add((storyId, maxBananaCost));
    if (startError case final status?) {
      final request = RequestOptions(path: '/start');
      throw DioException(
        requestOptions: request,
        response: Response<void>(requestOptions: request, statusCode: status),
      );
    }
    return cost;
  }
}

void main() {
  late _Recorder recorder;
  late _Stt stt;
  late _Games games;
  late _Access access;

  Future<void> run(WidgetTester tester, double seconds) async {
    for (var t = 0.0; t < seconds; t += .1) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester,
      {int cost = 1,
      String story = 'flying_photo',
      Size size = const Size(390, 844)}) async {
    recorder = _Recorder();
    stt = _Stt();
    games = _Games();
    access = _Access()..cost = cost;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final name in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global'
    ]) {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
    SharedPreferences.setMockInitialValues(
        {AppConstants.contentLocaleKey: 'th'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        useMockProvider.overrideWithValue(true),
        audioRecordingServiceProvider.overrideWithValue(recorder),
        groqSttServiceProvider.overrideWithValue(stt),
        miniGameRepositoryProvider.overrideWithValue(games),
        storyTalkAccessProvider.overrideWithValue(access),
      ],
      child: MaterialApp(home: StoryTalkScreen(storyId: story)),
    ));
    await tester.pump();
  }

  Future<void> speak(WidgetTester tester, String words) async {
    stt.next = words;
    final press = await tester
        .startGesture(tester.getCenter(find.byType(HoldToSpeakMicButton)));
    await run(tester, .8);
    await press.up();
    await run(tester, .4);
  }

  testWidgets('film, hidden answers, three replies, then the reward',
      (tester) async {
    await open(tester);
    expect(
        tester.widget<UiV2PrimaryButton>(find.byType(UiV2PrimaryButton)).cost,
        1);
    expect(access.starts, isEmpty);
    await tester.tap(find.text('เริ่มเรื่อง'));
    await run(tester, 6.8);
    expect(access.starts, [('flying_photo', 1)]);
    expect(find.text('Oh! Who is this?'), findsOneWidget);
    // The answer stays hidden until the learner asks for it.
    expect(find.textContaining('This is my'), findsNothing);
    expect(find.text('“นี่คือแม่ของฉัน”'), findsOneWidget);
    await tester.tap(find.text('พ่อ'));
    await run(tester, .2);
    expect(find.text('“นี่คือพ่อของฉัน”'), findsOneWidget);
    await tester.tap(find.text('คำใบ้'));
    await run(tester, .2);
    expect(find.text('This is my …'), findsOneWidget);

    await speak(tester, 'This is my father.');
    expect(find.text('✓ This is my father.'), findsOneWidget);
    await run(tester, 4);
    expect(find.text('Your father! Is he a teacher?'), findsOneWidget);
    expect(find.textContaining('ของฉัน'), findsNothing);

    await speak(tester, 'She is a teacher');
    expect(find.text('พ่อต้องใช้ He หรือ She นะ'), findsOneWidget);
    await speak(tester, 'Yes, he is a teacher.');
    await run(tester, 4);
    expect(find.text('A teacher! Are they happy?'), findsOneWidget);

    await speak(tester, 'They are happy');
    await run(tester, 5);
    expect(find.text('คุยกับ Max สำเร็จ!'), findsOneWidget);
    expect(find.text('+10 XP'), findsOneWidget);
    expect(games.calls, [('story_bites:flying_photo', 3, 1)]);
    await tester.tap(find.text('เล่นอีกครั้ง'));
    await run(tester, .8);
    expect(find.text('ข้าม'), findsOneWidget);
    // Playing again costs a banana like the first time.
    expect(access.starts, [('flying_photo', 1), ('flying_photo', 1)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a microphone the learner can still move on',
      (tester) async {
    await open(tester, cost: 0);
    expect(
        tester.widget<UiV2PrimaryButton>(find.byType(UiV2PrimaryButton)).cost,
        0);
    recorder.granted = false;
    await tester.tap(find.text('เริ่มเรื่อง'));
    await run(tester, .5);
    await tester.tap(find.text('ข้าม'));
    await run(tester, .6);
    await speak(tester, '');
    expect(find.text('ไปต่อ'), findsNothing);
    await speak(tester, '');
    await tester.tap(find.text('ไปต่อ'));
    await run(tester, 4.5);
    expect(find.text('Your mother! Is she a teacher?'), findsOneWidget);
    expect(access.starts, [('flying_photo', 0)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a changed quote is shown before the learner can spend',
      (tester) async {
    await open(tester, cost: 0);
    access
      ..startError = 409
      ..cost = 1;
    await tester.tap(find.text('เริ่มเรื่อง'));
    await run(tester, .5);
    expect(access.starts, [('flying_photo', 0)]);
    expect(find.text('ข้าม'), findsNothing);
    expect(
        tester.widget<UiV2PrimaryButton>(find.byType(UiV2PrimaryButton)).cost,
        1);
  });

  // Small phone, phone and tablet: the whole story, to the moon and back.
  for (final size in const [Size(360, 640), Size(390, 844), Size(820, 1180)]) {
    testWidgets('the wake-up story plays to its end at $size', (tester) async {
      await open(tester, story: 'wake_up', size: size);
      expect(find.text('สายแล้ว!'), findsOneWidget);
      await tester.tap(find.text('เริ่มเรื่อง'));
      await run(tester, 8.2);
      expect(access.starts, [('wake_up', 1)]);
      expect(find.text('Oh no! What time is it?'), findsOneWidget);
      expect(find.textContaining('It is'), findsNothing);

      // The hint tells the time on the clock, which is different every run.
      await tester.tap(find.text('คำใบ้'));
      await run(tester, .2);
      expect(find.text('It is …'), findsOneWidget);
      await tester.tap(find.text('ดูเฉลย'));
      await run(tester, .2);
      final time = tester
          .widgetList<Text>(find.textContaining('It is seven'))
          .single
          .data!;
      await speak(tester, 'It is six.');
      expect(find.text('ลองดูเข็มสั้นอีกทีนะ'), findsOneWidget);
      await speak(tester, time);
      await run(tester, 5.5);
      expect(find.textContaining('Is this my bag?'), findsOneWidget);

      await speak(tester, 'Yes, it is.');
      expect(find.text('ลองดูป้ายชื่อบนกระเป๋าอีกทีนะ'), findsOneWidget);
      await speak(tester, 'No, this is my bag.');
      await run(tester, 4.5);
      expect(find.text('Oh, sorry! Are you ready?'), findsOneWidget);

      await speak(tester, "No, I'm not ready.");
      expect(find.text('✓ No, I am not ready.'), findsOneWidget);
      await run(tester, 1.2);
      expect(find.text("No time! Let's go!"), findsOneWidget);
      await run(tester, 5);
      expect(find.textContaining('นี่มันหนึ่งทุ่ม'), findsOneWidget);
      expect(find.byType(HoldToSpeakMicButton), findsNothing);
      await run(tester, 7);
      expect(find.text('คุยกับ Max สำเร็จ!'), findsOneWidget);
      expect(games.calls, [('story_bites:wake_up', 3, 2)]);

      await tester.tap(find.text('เล่นอีกครั้ง'));
      await run(tester, .8);
      expect(find.text('ข้าม'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (size, hobby) in const [
    (Size(360, 640), 'cooking'),
    (Size(390, 844), 'skating'),
    (Size(820, 1180), 'surfing'),
    (Size(390, 844), 'hiking'),
  ]) {
    testWidgets('the club box plays to its end at $size with $hobby',
        (tester) async {
      await open(tester, story: 'club_box', size: size);
      expect(find.text('กล่องชมรม'), findsOneWidget);
      await tester.tap(find.text('เริ่มเรื่อง'));
      await run(tester, 8.5);
      expect(find.text('Do you like baking?'), findsOneWidget);
      expect(find.textContaining('I like baking'), findsNothing);
      await speak(tester, "No, I don't like baking.");
      await run(tester, 6);
      expect(find.text('Oh no! What do you like?'), findsOneWidget);

      await speak(tester, 'I like $hobby.');
      expect(find.text('✓ I like $hobby.'), findsOneWidget);
      await run(tester, 8.5);
      expect(
          find.text(hobby == 'cooking'
              ? 'Wow! What does Capy like?'
              : '${hobby[0].toUpperCase()}${hobby.substring(1)}! What does Capy like?'),
          findsOneWidget);

      await speak(tester, 'He likes fishing.');
      await run(tester, 14);
      expect(find.text('คุยกับ Bogy สำเร็จ!'), findsOneWidget);
      expect(games.calls, [('story_bites:club_box', 3, 0)]);
      expect(tester.takeException(), isNull);
    });
  }
}
