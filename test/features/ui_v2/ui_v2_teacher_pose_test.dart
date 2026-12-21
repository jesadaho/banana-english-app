import 'package:banana_english/features/chat_room/domain/chat_character_state.dart';
import 'package:banana_english/features/ui_v2/domain/ui_v2_teacher_pose.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a repeat prompt is not a question, and a finished line is not either', () {
    expect(
      uiV2TeacherQuestion(
        textEn: 'ลองพูดตามครับ Hello',
        expectsUserSpeech: true,
      ),
      isFalse,
    );
    expect(
      uiV2TeacherQuestion(
        textEn: 'What do you say?',
        expectsUserSpeech: false,
      ),
      isFalse,
    );
  });

  test('question lines use the ask pose while speaking and while waiting', () {
    expect(
      uiV2TeacherQuestion(
        textEn: 'What do you say?',
        expectsUserSpeech: true,
      ),
      isTrue,
    );
    expect(
      uiV2TeacherMood(
        characterState: ChatCharacterState.speaking,
        openingWave: false,
        teacherQuestion: true,
        expectsUserSpeech: true,
        reactionMood: null,
      ),
      'ask',
    );
    expect(
      uiV2TeacherMood(
        characterState: ChatCharacterState.idle,
        openingWave: false,
        teacherQuestion: true,
        expectsUserSpeech: true,
        reactionMood: null,
      ),
      'ask',
    );
  });

  test('listen and think follow the chat state', () {
    expect(
      uiV2TeacherMood(
        characterState: ChatCharacterState.listening,
        openingWave: false,
        teacherQuestion: true,
        expectsUserSpeech: true,
        reactionMood: 'yay',
      ),
      'listen',
    );
    expect(
      uiV2TeacherMood(
        characterState: ChatCharacterState.thinking,
        openingWave: false,
        teacherQuestion: false,
        expectsUserSpeech: true,
        reactionMood: null,
      ),
      'think',
    );
  });

  test('correct answers step from happy to combo, and a miss resets', () {
    final first = uiV2ReactionForTier('correct', 0);
    expect(first.mood, 'yay');
    expect(first.correctStreak, 1);
    expect(first.thenThumb, isFalse);

    final second = uiV2ReactionForTier('correct', first.correctStreak);
    expect(second.mood, 'yay');
    expect(second.thenThumb, isTrue);

    final third = uiV2ReactionForTier('correct', second.correctStreak);
    expect(third.mood, 'combo');
    expect(third.correctStreak, 3);

    final close = uiV2ReactionForTier('close', third.correctStreak);
    expect(close.mood, 'thumb');
    expect(close.correctStreak, 0);

    final miss = uiV2ReactionForTier('incorrect', 2);
    expect(miss.mood, 'kind');
    expect(miss.correctStreak, 0);
  });

  test('the opening wave stays up while the first line is spoken', () {
    expect(
      uiV2TeacherMood(
        characterState: ChatCharacterState.speaking,
        openingWave: true,
        teacherQuestion: false,
        expectsUserSpeech: true,
        reactionMood: null,
      ),
      'wave',
    );
  });

  test('a reaction wins over the question pose until it finishes', () {
    expect(
      uiV2TeacherMood(
        characterState: ChatCharacterState.speaking,
        openingWave: false,
        teacherQuestion: true,
        expectsUserSpeech: true,
        reactionMood: 'kind',
      ),
      'kind',
    );
  });
}
