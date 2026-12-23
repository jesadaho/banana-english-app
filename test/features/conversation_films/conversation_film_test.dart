import 'dart:io';
import 'dart:ui' as ui;

import 'package:banana_english/features/chat_room/domain/chat_character_state.dart';
import 'package:banana_english/features/conversation_films/conversation_film.dart';
import 'package:banana_english/features/conversation_films/conversation_film_room.dart';
import 'package:banana_english/features/mission_intro/conversation_cutscene.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void paint(ConversationFilm film, double t,
      {double tap = -1, double end = -1, double kept = -1}) {
    final recorder = ui.PictureRecorder();
    film.paint(Canvas(recorder), t: t, tap: tap, end: end, kept: kept);
    recorder.endRecording().dispose();
  }

  for (final film in ConversationFilm.values) {
    test('${film.name} draws from the first frame to the last', () {
      ConversationFilm.retain();
      film.resetPose();
      for (var t = 0.0; t < film.wait + 1; t += .25) {
        paint(film, t);
      }
      for (var tap = 0.0; tap < film.chat + 1; tap += .1) {
        paint(film, film.wait + 1 + tap, tap: tap);
      }
      for (final pose in FilmPose.values) {
        for (var i = 0; i < 6; i++) {
          final t = film.wait + 8 + pose.index * 2 + i * .3;
          film.step(.1, t, pose, mouth: i / 6);
          paint(film, t, tap: 8);
        }
      }
      if (film.ending) {
        film.resetPose();
        for (var end = 0.0; end < 5; end += .2) {
          paint(film, 30 + end,
              tap: 10, end: end, kept: end > 3.5 ? end - 3.5 : -1);
        }
      }
      ConversationFilm.release();
      // The backgrounds are painted again after they were freed.
      ConversationFilm.retain();
      paint(film, film.wait);
      ConversationFilm.release();
    });

    test('${film.name} has its sounds', () {
      for (final name in [
        'intro',
        'tap',
        if (film.ending) 'ending',
        if (film == ConversationFilm.minnie) 'keep',
      ]) {
        expect(File('assets/${film.sound(name)}').existsSync(), isTrue);
      }
    });
  }

  test('only the three conversations have a film', () {
    expect(ConversationFilm.forSimulation('foundation_first_conversation'),
        ConversationFilm.max);
    expect(ConversationFilm.forScenario('final_interview_minnie'),
        ConversationFilm.minnie);
    expect(ConversationFilm.forScenario('final_interview_john'),
        ConversationFilm.john);
    expect(ConversationFilm.forScenario('placement'), isNull);
    expect(ConversationFilm.forSimulation(null), isNull);
    // Max's scene shows even when the path carries no clip.
    expect(
      conversationCutsceneAfterIntro(
        simulationId: 'foundation_first_conversation',
        cutsceneUrl: null,
        isDailyMission: false,
      ),
      '/mission/foundation_first_conversation/cutscene',
    );
  });

  testWidgets('the character lives above the chat in every state',
      (tester) async {
    for (final film in ConversationFilm.values) {
      for (final state in ChatCharacterState.values) {
        await tester.pumpWidget(MaterialApp(
          home: Center(
            child: SizedBox(
              width: 358,
              height: 300,
              child: ConversationFilmRoom(film: film, characterState: state),
            ),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
    }
    await tester.pumpWidget(const SizedBox());
  });
}
