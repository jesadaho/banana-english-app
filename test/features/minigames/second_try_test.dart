import 'dart:async';

import 'package:banana_english/core/providers/app_providers.dart';
import 'package:banana_english/core/reveal_hold.dart';
import 'package:banana_english/core/services/audio_recording_service.dart';
import 'package:banana_english/core/services/groq_stt_service.dart';
import 'package:banana_english/core/services/tts_service.dart';
import 'package:banana_english/core/widgets/hold_to_speak_mic_button.dart';
import 'package:banana_english/features/describe_it/data/describe_it_deal_prep.dart';
import 'package:banana_english/features/describe_it/domain/describe_it_item.dart';
import 'package:banana_english/features/describe_it/presentation/describe_it_screen.dart';
import 'package:banana_english/features/emoji_speak/presentation/emoji_speak_screen.dart';
import 'package:banana_english/features/in_on_at/data/in_on_at_repository.dart';
import 'package:banana_english/features/in_on_at/domain/in_on_at_item.dart';
import 'package:banana_english/features/in_on_at/presentation/in_on_at_play_screen.dart';
import 'package:banana_english/features/new_words/presentation/new_words_screen.dart';
import 'package:banana_english/features/say_it_in_english/domain/say_it_item.dart';
import 'package:banana_english/features/say_it_in_english/presentation/say_it_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hears whatever the test says next.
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
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Recorder implements AudioRecordingService {
  @override
  Future<bool> hasPermission({bool request = true}) async => true;

  @override
  Future<void> warmUp() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A voice that takes [length] to say anything.
class _Tts implements TtsService {
  Duration length = const Duration(seconds: 1);
  final said = <String>[];

  @override
  Future<void> speak(
    String text, {
    TtsCompleteCallback? onComplete,
    bool preferThaiDeviceVoice = false,
    bool switchLanguages = false,
  }) {
    said.add(text);
    return Future<void>.delayed(length);
  }

  @override
  Future<void> stop() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options, _, __) async =>
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline test',
      );

  @override
  void close({bool force = false}) {}
}

class _InOnAt implements InOnAtRepository {
  @override
  Future<List<InOnAtItem>> fetchDeal(String topicId, {int count = 7}) async => [
        for (final word in ['July', 'August'])
          InOnAtItem(
            id: word,
            topic: 'time',
            prompt: '___ $word.',
            word: word,
            answer: 'in',
            level: 1,
            trap: false,
            category: 'month',
            reasonTh: '',
            sentence: 'It is ___ $word.',
          ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final _hearts = find.byWidgetPredicate(
  (w) =>
      w is Icon &&
      (w.icon == Icons.favorite_rounded || w.icon == Icons.favorite) &&
      w.color == const Color(0xFFE53935),
);

void main() {
  late _Stt stt;
  late _Tts tts;

  setUp(() {
    stt = _Stt();
    tts = _Tts();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in [
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      messenger.setMockMethodCallHandler(
          MethodChannel(name), (_) async => null);
    }
  });

  Future<void> open(
    WidgetTester tester,
    Widget screen, {
    List<Override> overrides = const [],
  }) async {
    // The test font is wider than the app's.
    tester.view.physicalSize = const Size(440 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'content_locale': 'th'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        dioProvider.overrideWithValue(Dio()..httpClientAdapter = _Offline()),
        groqSttServiceProvider.overrideWithValue(stt),
        ttsServiceProvider.overrideWithValue(tts),
        audioRecordingServiceProvider.overrideWithValue(_Recorder()),
        ...overrides,
      ],
      child: MaterialApp(home: screen),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> say(WidgetTester tester, String text) async {
    stt.next = text;
    final mic =
        tester.widget<HoldToSpeakMicButton>(find.byType(HoldToSpeakMicButton));
    expect(mic.enabled, isTrue, reason: 'the mic is open for "$text"');
    mic.onLongPressStart();
    await tester.pump();
    await tester.pump();
    mic.onLongPressEnd();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  /// Wrong once: no answer, no heart lost. Wrong twice: the answer, one heart,
  /// and it stays until the voice is done.
  Future<void> wrongTwice(
    WidgetTester tester, {
    required String wrong,
    required Finder answer,
    required Finder nextItem,
  }) async {
    tts.length = const Duration(seconds: 5);
    tts.said.clear();
    await say(tester, wrong);
    expect(answer, findsNothing);
    expect(find.textContaining('ลองอีกทีนะ'), findsOneWidget);
    expect(find.textContaining(wrong), findsOneWidget);
    expect(_hearts, findsNWidgets(3));
    expect(tts.said, isEmpty);

    await say(tester, wrong);
    expect(answer, findsWidgets);
    expect(_hearts, findsNWidgets(2));
    expect(find.text('แตะเพื่อไปต่อ'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(answer, findsWidgets, reason: 'the voice has only just finished');
    expect(nextItem, findsNothing);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump();
    expect(nextItem, findsWidgets);
    expect(find.textContaining('ลองอีกทีนะ'), findsNothing);
  }

  const phrases = [
    SayItItem(id: 'a', promptTh: 'ฉันหิว', answerEn: "I'm hungry"),
    SayItItem(id: 'b', promptTh: 'ฉันเหนื่อย', answerEn: "I'm tired"),
  ];

  testWidgets('Say It gives a second try before the answer', (tester) async {
    await open(
      tester,
      const SayItScreen(topicId: 'time', initialItems: phrases),
    );
    await wrongTwice(
      tester,
      wrong: 'banana bread',
      answer: find.text("I'M HUNGRY"),
      nextItem: find.text('ฉันเหนื่อย'),
    );
    await close(tester);
  });

  testWidgets(
      'Say It: right on the second try costs nothing and is not asked '
      'again', (tester) async {
    await open(
      tester,
      const SayItScreen(topicId: 'time', initialItems: phrases),
    );
    await say(tester, 'banana bread');
    await say(tester, "I'm hungry");
    expect(find.text("I'M HUNGRY"), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('ฉันเหนื่อย'), findsOneWidget);
    expect(_hearts, findsNWidgets(3));
    expect(find.textContaining('/ 3'), findsNothing);
    await close(tester);
  });

  testWidgets('a tap ends the reveal early, but not at once', (tester) async {
    await open(
      tester,
      const SayItScreen(topicId: 'time', initialItems: phrases),
    );
    tts.length = const Duration(seconds: 5);
    await say(tester, 'banana bread');
    await say(tester, 'banana bread');
    await tester.tapAt(const Offset(195, 500));
    await tester.pump();
    expect(find.text("I'M HUNGRY"), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(195, 500));
    await tester.pump();
    expect(find.text('ฉันเหนื่อย'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the skip-chapter quiz still shows the answer at once',
      (tester) async {
    await open(
      tester,
      const SayItScreen(
        topicId: 'time',
        initialItems: phrases,
        skipQuizChapterId: 'c2',
        skipQuizAttemptId: 'x',
      ),
    );
    await say(tester, 'banana bread');
    expect(find.text("I'M HUNGRY"), findsOneWidget);
    await close(tester);
  });

  testWidgets('See & Say gives a second try before the answer', (tester) async {
    const pool = 'pool';
    await open(
      tester,
      const DescribeItScreen(poolId: pool),
      overrides: [
        describeItPreparedDealProvider(pool).overrideWith(
          (ref) => const [
            DescribeItItem(
              id: 'a',
              promptTh: 'เขาทำอะไร',
              answerEn: 'He is running',
              imageUrl: '',
            ),
            DescribeItItem(
              id: 'b',
              promptTh: 'เธอทำอะไร',
              answerEn: 'She is reading',
              imageUrl: '',
            ),
          ],
        ),
      ],
    );
    await wrongTwice(
      tester,
      wrong: 'banana bread',
      answer: find.textContaining(
        RegExp('he is running', caseSensitive: false),
      ),
      nextItem: find.text('เธอทำอะไร'),
    );
    await close(tester);
  });

  testWidgets('In On At gives a second try before the answer', (tester) async {
    await open(
      tester,
      const InOnAtPlayScreen(topicId: 'time'),
      overrides: [inOnAtRepositoryProvider.overrideWithValue(_InOnAt())],
    );
    await wrongTwice(
      tester,
      wrong: 'at July',
      answer: find.text('IN JULY'),
      nextItem: find.text('___ August.'),
    );
    await close(tester);
  });

  testWidgets('Emoji Speak restarts the clock for the second try',
      (tester) async {
    await open(
        tester, const EmojiSpeakScreen(poolId: 'emoji_speak_first_contact'));
    tts.length = const Duration(seconds: 5);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('3'), findsWidgets);
    expect(find.text('10'), findsNothing);
    await say(tester, 'zzz');
    expect(find.textContaining('ลองอีกทีนะ'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(_hearts, findsNWidgets(3));
    expect(tts.said, isEmpty);
    await say(tester, 'zzz');
    expect(tts.said, hasLength(1));
    expect(_hearts, findsNWidgets(2));
    final step = find.textContaining('1/');
    expect(step, findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(step, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump();
    expect(find.textContaining('2/'), findsOneWidget);
    await close(tester);
  });

  testWidgets('New Words recall gives a second try before the answer',
      (tester) async {
    const words = {'🍎': 'apple', '📘': 'book', '💧': 'water'};
    await open(tester, const NewWordsScreen(poolId: 'new_words_demo'));
    for (final word in words.values) {
      await say(tester, word);
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('✨ จำได้ไหม?'), findsOneWidget);
    tts.length = const Duration(seconds: 5);
    tts.said.clear();
    await say(tester, 'zzz');
    expect(find.textContaining('ลองอีกทีนะ'), findsOneWidget);
    expect(tts.said, isEmpty);
    await say(tester, 'zzz');
    expect(tts.said, hasLength(1));
    final answer = find.text(tts.said.single.toUpperCase());
    expect(answer, findsWidgets);
    await tester.pump(const Duration(seconds: 5));
    expect(answer, findsWidgets);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump();
    expect(find.text('แตะเพื่อไปต่อ'), findsNothing);
    expect(find.textContaining('2 / 4'), findsOneWidget);
    await close(tester);
  });

  testWidgets('RevealHold: a silent voice still leaves time to read',
      (tester) async {
    final hold = RevealHold();
    var done = 0;
    hold.start(speech: Future<void>.value(), then: () => done++);
    await tester.pump(const Duration(milliseconds: 2400));
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(done, 1);

    hold.start(speech: Completer<void>().future, then: () => done++);
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(milliseconds: 1300));
    expect(done, 2, reason: 'a voice that never ends does not trap anyone');

    hold.start(speech: Future<void>.error('no voice'), then: () => done++);
    hold.cancel();
    await tester.pump(const Duration(seconds: 20));
    expect(done, 2);
  });
}
