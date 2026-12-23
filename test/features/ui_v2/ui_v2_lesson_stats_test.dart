import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/ui_v2/domain/ui_v2_lesson_stats.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('game celebration uses the lesson score cutoffs', () {
    expect(
      uiV2GameCelebrationLevel(correct: 5, total: 5),
      UiV2CelebrationLevel.perfect,
    );
    expect(
      uiV2GameCelebrationLevel(correct: 4, total: 5),
      UiV2CelebrationLevel.great,
    );
    expect(
      uiV2GameCelebrationLevel(correct: 3, total: 5),
      UiV2CelebrationLevel.normal,
    );
  });

  test('lesson stats count spoken turns and score assessment tiers', () {
    final stats = captureUiV2LessonStats(
      lessonId: 'greetings',
      history: const [
        ChatTurn(speaker: ChatSpeaker.ai, textEn: 'Say hello'),
        ChatTurn(speaker: ChatSpeaker.user, textEn: 'Hello'),
        ChatTurn(speaker: ChatSpeaker.user, textEn: '[skip]'),
        ChatTurn(speaker: ChatSpeaker.user, textEn: 'Hi'),
      ],
      elapsedSec: 75,
      assessmentTiers: const ['correct', 'close'],
    );

    expect(stats.spokenTurns, 2);
    expect(stats.elapsedSec, 75);
    expect(stats.accuracyPercent, 90);
    expect(formatUiV2Elapsed(stats.elapsedSec), '1:15');
  });

  test('lesson stats fall back to the spoken-turn counter', () {
    final stats = captureUiV2LessonStats(
      lessonId: 'greetings',
      history: const [],
      elapsedSec: 12,
      spokenFallback: 3,
    );
    expect(stats.spokenTurns, 3);
    expect(stats.accuracyPercent, isNull);
  });
}
