import 'dart:io';

import 'package:banana_english/features/learn/domain/foundation_path.dart';
import 'package:banana_english/features/story_talk/domain/flying_photo_story.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mother = PhotoPerson.mother, father = PhotoPerson.father;

  StoryTalkMiss? miss(String heard, int step, [PhotoPerson p = mother]) =>
      judgeFlyingPhoto(heard, step, p).miss;

  test('every model answer passes its own step', () {
    for (final p in PhotoPerson.values) {
      for (var step = 0; step < FlyingPhotoStory.steps; step++) {
        expect(miss(flyingPhotoAnswer(step, p).full, step, p), isNull);
      }
    }
  });

  test('natural variations pass', () {
    expect(miss('This is my mom', 0), isNull);
    expect(miss("She's a doctor.", 1), isNull);
    expect(miss('No, she is a doctor', 1), isNull);
    expect(miss('Sea is doctor', 1), isNull);
    expect(miss('Yes, he is a teacher.', 1, father), isNull);
    expect(miss('Yes, he is.', 1, father), isNull);
    expect(miss('Yes, they are!', 2), isNull);
    expect(miss("They’re happy", 2), isNull);
  });

  test('naming someone else in the photo follows the learner', () {
    expect(judgeFlyingPhoto('This is my father', 0, mother).person, father);
  });

  test('misses say what to fix', () {
    expect(miss('mother', 0), StoryTalkMiss.fullSentence);
    expect(miss('hello', 0), StoryTalkMiss.other);
    expect(miss('He is a doctor', 1), StoryTalkMiss.pronoun);
    expect(miss('She is a teacher', 1), StoryTalkMiss.job);
    expect(miss('Yes, she is', 1), StoryTalkMiss.job);
    expect(miss("No, she isn't", 1), StoryTalkMiss.job);
    expect(miss('No, he is not', 1, father), StoryTalkMiss.job);
    expect(miss('doctor', 1), StoryTalkMiss.fullSentence);
    expect(miss('happy', 2), StoryTalkMiss.fullSentence);
    expect(miss('They are not happy', 2), StoryTalkMiss.other);
    expect(miss('', 2), StoryTalkMiss.other);
  });

  test('every line has a clip, and the mouth closes when it ends', () {
    final lines = [
      MaxLine.who,
      MaxLine.end,
      for (final p in PhotoPerson.values) ...[
        MaxLine.isTeacher(p),
        MaxLine.areTheyHappy(p),
      ],
    ];
    for (final line in lines) {
      expect(File('assets/${line.asset}').existsSync(), isTrue,
          reason: line.asset);
      expect(line.length, greaterThan(const Duration(seconds: 2)));
      expect(line.mouthAt(line.length.inMilliseconds / 1000), 0);
    }
  });

  test('story_bites nodes open the story and never gate the path', () {
    final node = FoundationPathNode.fromJson({
      'id': 'v7_u04_st1',
      'code': '4.S',
      'titleEn': 'The Flying Photo',
      'titleTh': 'รูปปลิว!',
      'type': 'story_bites',
      'nodeType': 'story_bites',
      'countsTowardProgress': false,
      'unlockAfterNodeIds': ['v7_u04n03'],
      'poolId': FlyingPhotoStory.id,
    });
    expect(node.type, FoundationNodeType.storyBites);
    expect(node.isPlayable, isTrue);
    expect(FoundationPath.routeForNode(node), '/learn/story-talk/flying_photo');
  });
}
