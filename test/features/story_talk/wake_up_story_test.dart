import 'dart:io';

import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/story_talk/domain/story_talk.dart';
import 'package:banana_english/features/story_talk/domain/wake_up_story.dart';
import 'package:banana_english/features/story_talk/presentation/story_art.dart';
import 'package:banana_english/features/story_talk/presentation/wake_up_scene.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const seven = WakeUpClock.seven,
      fifteen = WakeUpClock.fifteen,
      thirty = WakeUpClock.thirty;

  WakeUpMiss? miss(String heard, int step, [WakeUpClock clock = seven]) =>
      judgeWakeUp(heard, step, clock).miss;

  test('every model answer passes its own step', () {
    for (final clock in WakeUpClock.values) {
      for (var step = 0; step < storyTalkSteps; step++) {
        for (final ready in [true, false]) {
          final said = wakeUpAnswer(step, clock, ready: ready).full;
          expect(miss(said, step, clock), isNull, reason: said);
        }
      }
    }
  });

  test('times pass the way speech to text writes them', () {
    for (final said in [
      "It's 7:30.",
      'It is 7.30',
      "It's 730",
      'Its 7 30 am'
    ]) {
      expect(miss(said, 0, thirty), isNull, reason: said);
    }
    expect(miss("It's half past seven", 0, thirty), isNull);
    expect(miss("It's quarter past seven", 0, fifteen), isNull);
    expect(miss('It is 7:15 a.m.', 0, fifteen), isNull);
    expect(miss('It is seven fifty', 0, fifteen), isNull);
    expect(miss("It’s 7 o'clock", 0), isNull);
    expect(miss("It's 7:00.", 0), isNull);
  });

  test('a wrong time says which hand to look at', () {
    expect(miss('It is seven', 0, thirty), WakeUpMiss.minutes);
    expect(miss('It is 7:15', 0, thirty), WakeUpMiss.minutes);
    expect(miss('It is 7:45', 0), WakeUpMiss.minutes);
    expect(miss('It is seven thirty', 0), WakeUpMiss.minutes);
    expect(miss('It is six', 0), WakeUpMiss.hour);
    expect(miss('It is 6:30', 0, thirty), WakeUpMiss.hour);
    expect(miss('Seven thirty', 0, thirty), WakeUpMiss.fullSentence);
    expect(miss('Good morning', 0), WakeUpMiss.other);
    expect(miss('', 0), WakeUpMiss.other);
  });

  test('the bag belongs to the learner', () {
    for (final said in [
      "No, it isn't.",
      'No, it is my bag',
      'This is my bag',
      "It's mine!",
      'No this is my back',
      'This is not your bag',
    ]) {
      expect(miss(said, 1), isNull, reason: said);
    }
    for (final said in [
      'Yes, it is',
      'Yes, this is your bag',
      'This is your bag',
      'This is not my bag',
    ]) {
      expect(miss(said, 1), WakeUpMiss.bag, reason: said);
    }
    expect(miss('No', 1), WakeUpMiss.fullSentence);
    expect(miss('my bag', 1), WakeUpMiss.fullSentence);
    expect(miss('hello', 1), WakeUpMiss.other);
  });

  test('ready and not ready are both right, and Max hears which', () {
    bool? ready(String said) => judgeWakeUp(said, 2, seven).ready;
    expect(ready("Yes, I'm ready!"), isTrue);
    expect(ready('Yes, I am'), isTrue);
    expect(ready("I'm already"), isTrue);
    expect(ready("No, I'm not ready"), isFalse);
    expect(ready("No, I'm not."), isFalse);
    expect(miss('ready', 2), WakeUpMiss.fullSentence);
    expect(miss('No', 2), WakeUpMiss.fullSentence);
    expect(miss('I like bananas', 2), WakeUpMiss.other);
  });

  test('every line has a clip, and the mouth closes when it ends', () {
    expect(WakeUpLines.all, hasLength(8));
    for (final line in WakeUpLines.all) {
      expect(File('assets/${line.asset}').existsSync(), isTrue,
          reason: line.asset);
      expect(line.length, greaterThan(const Duration(seconds: 2)));
      expect(line.mouthAt(line.length.inMilliseconds / 1000), 0);
    }
  });

  test('its node opens the drawn story, and other ids still play a clip', () {
    String route(String pool) =>
        FoundationPath.routeForNode(FoundationPathNode.fromJson({
          'id': 'v7_u09_st1',
          'code': '9.S',
          'titleEn': "We're Late!",
          'titleTh': 'สายแล้ว!',
          'type': 'story_bites',
          'poolId': pool,
        }));
    expect(route('wake_up'), '/learn/story-talk/wake_up');
    expect(route('class_ticket'), '/learn/story-bites/class_ticket');
  });

  test('something that has not happened yet has not started moving', () {
    // The learner's bag is drawn while "taken back" is below 1; NaN hid it.
    const at = WakeUpState.notYet;
    expect(artSeg(12, at, at + .55), 0);
    expect(artOutBack((12 - at) / .5), closeTo(0, 1e-9));
  });
}
