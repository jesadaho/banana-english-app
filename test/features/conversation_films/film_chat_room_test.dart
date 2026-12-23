import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/chat_room/domain/chat_character_state.dart';
import 'package:banana_english/features/chat_room/providers/chat_room_provider.dart';
import 'package:banana_english/features/conversation_films/film_chat_hint.dart';
import 'package:banana_english/features/conversation_films/film_chat_room.dart';
import 'package:banana_english/features/conversation_films/film_stage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _hello = ChatTurn(
    speaker: ChatSpeaker.ai, textEn: 'Nice to meet you.', textTh: 'ยินดี');
const _reply = ChatTurn(speaker: ChatSpeaker.user, textEn: 'Hello Max');
const _name = ChatTurn(speaker: ChatSpeaker.ai, textEn: 'What is your name?');

void main() {
  Future<void> show(WidgetTester tester, ChatRoomState chat,
      {VoidCallback? onClose, FilmChatHint? hint}) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FilmChatRoom(
          chat: chat,
          goals: const [true, false],
          cueTh: 'บอกชื่อ',
          hint: hint,
          closingLabel: 'ไปดูผลภารกิจ',
          onLeave: () {},
          onReplay: () {},
          onHints: () {},
          onSubtitles: () {},
          onMicStart: () {},
          onMicEnd: () {},
          onContinue: () {},
          onClose: onClose ?? () {},
          onSelectChoice: (_) {},
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));
  }

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('keeps the whole talk and cues the next answer at $size',
        (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await show(tester,
          const ChatRoomState(isLoading: false, conversationHistory: [_hello]));
      expect(find.text('Nice to meet you.'), findsOneWidget);
      expect(find.text('บอกชื่อ'), findsOneWidget);
      expect(find.text('ยินดี'), findsNothing);

      // The learner's words show once, before and after the log has them.
      await show(
          tester,
          const ChatRoomState(
              isLoading: false,
              characterState: ChatCharacterState.thinking,
              lastTranscript: 'Hello Max',
              conversationHistory: [_hello]));
      expect(find.text('Hello Max'), findsOneWidget);
      expect(find.text('บอกชื่อ'), findsNothing);
      await show(
          tester,
          const ChatRoomState(
              isLoading: false,
              characterState: ChatCharacterState.speaking,
              lastTranscript: 'Hello Max',
              conversationHistory: [_hello, _reply, _name]));
      expect(find.text('Hello Max'), findsOneWidget);
      expect(find.text('Nice to meet you.'), findsOneWidget);
      expect(find.text('What is your name?'), findsOneWidget);
      expect(find.byTooltip('ฟังอีกครั้ง'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('dots run from the answer until the voice starts',
      (tester) async {
    Future<int> dots(ChatCharacterState state,
        {List<ChatTurn> turns = const [_hello, _reply]}) async {
      await show(
          tester,
          ChatRoomState(
              isLoading: false,
              characterState: state,
              lastTranscript: 'Hello Max',
              conversationHistory: turns));
      return tester
          .widgetList(find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == '_Dots'))
          .length;
    }

    expect(await dots(ChatCharacterState.listening), 1);
    expect(find.text('กำลังฟังคุณพูด...'), findsOneWidget);
    expect(await dots(ChatCharacterState.thinking), 1);
    const answered = [_hello, _reply, _name];
    expect(await dots(ChatCharacterState.preparingSpeech, turns: answered), 1);
    expect(await dots(ChatCharacterState.speaking, turns: answered), 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the last line turns the microphone into the way on',
      (tester) async {
    var closed = 0;
    await show(
        tester,
        const ChatRoomState(
            isLoading: false,
            isClosingTurn: true,
            conversationHistory: [_hello]),
        onClose: () => closed++);
    expect(find.bySemanticsLabel('กดค้างเพื่อพูด'), findsNothing);
    await tester.tap(find.text('ไปดูผลภารกิจ'));
    expect(closed, 1);
  });

  test('hint words are the same words in another order', () {
    for (final sentence in const [
      'My name is Maya.',
      'Thank you!',
      'How much is the red shirt?',
      'Go straight and turn left.',
    ]) {
      final words = sentence.replaceAll(RegExp('[.!?]'), '').split(' ');
      final [row] = scrambleWords(sentence);
      expect(row, unorderedEquals(words));
      expect(row, isNot(orderedEquals(words)));
      expect(scrambleWords(sentence).single, row);
    }
    expect(scrambleWords('My name is…').single.last, hintBlank);
    expect(scrambleWords('She wakes up. She works.'), hasLength(2));
    // Nothing to put in order: straight to the answer.
    expect(FilmChatHint.first('Hello.').full, isTrue);
    expect(FilmChatHint.first('M A Y A').full, isTrue);
    expect(FilmChatHint.first('My name is…').full, isFalse);
  });

  testWidgets('the hint stays while the learner speaks', (tester) async {
    for (final state in const [
      ChatCharacterState.idle,
      ChatCharacterState.listening,
    ]) {
      await show(
          tester,
          ChatRoomState(
              isLoading: false,
              characterState: state,
              conversationHistory: const [_name]),
          hint: FilmChatHint.first('My name is Maya.'));
      for (final word in const ['My', 'name', 'is', 'Maya']) {
        expect(find.text(word), findsOneWidget);
      }
      expect(find.text('My name is Maya.'), findsNothing);
    }
    expect(find.text('ดูเฉลย'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (size, width) in const [
    (Size(390, 844), 390.0),
    (Size(1080, 1920), 1080.0),
    (Size(1024, 1366), 768.4),
    (Size(1366, 1024), 576.0),
  ]) {
    testWidgets('a film keeps the shape of a phone at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late Size seen;
      await tester.pumpWidget(MaterialApp(
        home: FilmPhoneFrame(builder: (context) {
          seen = MediaQuery.sizeOf(context);
          return const SizedBox.expand(key: Key('film'));
        }),
      ));
      final rect = tester.getRect(find.byKey(const Key('film')));
      expect(rect.width, closeTo(width, .1));
      expect(rect.height, size.height);
      expect(rect.center.dx, closeTo(size.width / 2, .1));
      expect(seen.width, closeTo(width, .1));
    });
  }

  testWidgets('leaving halfway says it will not count', (tester) async {
    bool? left;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => left = await confirmFilmChatLeave(context),
            child: const Text('back'),
          ),
        ),
      ),
    ));
    for (final (button, result) in const [('คุยต่อ', false), ('ออก', true)]) {
      await tester.tap(find.text('back'));
      await tester.pumpAndSettle();
      expect(find.textContaining('จะยังไม่ผ่าน'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(left, result);
    }
  });
}
