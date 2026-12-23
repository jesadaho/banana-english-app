import 'dart:io';

import 'package:banana_english/features/story_talk/domain/club_box_story.dart';
import 'package:banana_english/features/story_talk/domain/story_talk.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ClubBoxMiss? miss(String heard, int step) => judgeClubBox(heard, step).miss;

  test('every model answer passes its own step', () {
    for (var step = 0; step < storyTalkSteps; step++) {
      for (final hobby in ClubHobby.values) {
        for (final likes in [true, false]) {
          final said =
              clubBoxAnswer(step, likesBaking: likes, hobby: hobby).full;
          expect(miss(said, step), isNull, reason: said);
        }
      }
    }
  });

  test('liking and not liking baking are both right', () {
    bool? likes(String said) => judgeClubBox(said, 0).likesBaking;
    for (final said in [
      'Yes, I do.',
      'Yes, I love baking!',
      'I like to bake',
      'Yes I light baking',
      'Yes, I like it',
    ]) {
      expect(likes(said), isTrue, reason: said);
    }
    for (final said in [
      "No, I don't.",
      'No, I don’t like baking',
      'I do not enjoy baking',
    ]) {
      expect(likes(said), isFalse, reason: said);
    }
    expect(miss('Yes', 0), ClubBoxMiss.fullSentence);
    expect(miss('baking', 0), ClubBoxMiss.fullSentence);
    expect(miss('I am a student', 0), ClubBoxMiss.other);
    expect(miss('', 0), ClubBoxMiss.other);
  });

  test('any hobby is right, and Bogy knows the ones he has gear for', () {
    ClubBoxVerdict say(String said) => judgeClubBox(said, 1);
    expect(say('I like hiking').hobby, ClubHobby.hiking);
    expect(say('I love to skate').hobby, ClubHobby.skating);
    expect(say('I enjoy surfing very much').hobby, ClubHobby.surfing);
    for (final said in [
      'I enjoy cooking.',
      'I like playing football',
      'I love music',
      'My hobby is reading',
    ]) {
      expect(say(said).miss, isNull, reason: said);
      expect(say(said).hobby, isNull, reason: said);
    }
    // Their own sentence comes back, not the one in the hint.
    expect(say('I like playing football').said, 'I like playing football.');
    expect(miss('Cooking', 1), ClubBoxMiss.fullSentence);
    expect(miss('I like', 1), ClubBoxMiss.fullSentence);
    expect(miss("I don't like hiking", 1), ClubBoxMiss.dislike);
    expect(miss('Good morning', 1), ClubBoxMiss.other);
  });

  test('Capy is fishing', () {
    for (final said in [
      'Capy likes fishing',
      'He is fishing',
      "He's fishing!",
      'Copy enjoys fishing',
      'It likes fish',
    ]) {
      expect(miss(said, 2), isNull, reason: said);
    }
    expect(miss('Fishing', 2), ClubBoxMiss.fullSentence);
    expect(miss('Capy likes hiking', 2), ClubBoxMiss.capy);
    expect(miss('I am a student', 2), ClubBoxMiss.other);
  });

  test('every line has a clip, and the mouth closes when it ends', () {
    expect(ClubBoxLines.all, hasLength(9));
    for (final line in ClubBoxLines.all) {
      expect(File('assets/${line.asset}').existsSync(), isTrue,
          reason: line.asset);
      expect(line.length, greaterThan(const Duration(seconds: 2)));
      expect(line.mouthAt(line.length.inMilliseconds / 1000), 0);
    }
    for (final name in ['rumble', 'burst', 'splat', 'crash', 'reel']) {
      expect(File('assets/audio/story_talk/$name.mp3').existsSync(), isTrue);
    }
  });
}
