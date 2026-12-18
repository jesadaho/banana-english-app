import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/learn/domain/learn_chapters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const firstPlayProgress = LessonProgress(
    bananaCost: 1,
    lessonReward: LessonRewardInfo(xp: 20, seeds: 5),
    completedCount: 0,
    totalPlayable: 1,
    currentLessonId: 'greetings',
    lessons: [
      LessonProgressItem(
        lessonId: 'greetings',
        order: 1,
        titleEn: 'Greetings',
        titleTh: 'การทักทาย',
        estimatedMinutesMin: 3,
        estimatedMinutesMax: 5,
        status: LessonProgressStatus.available,
        isPlayable: true,
      ),
    ],
  );

  const completedHubProgress = LessonProgress(
    bananaCost: 1,
    lessonReward: LessonRewardInfo(xp: 20, seeds: 5),
    completedCount: 1,
    totalPlayable: 1,
    currentLessonId: null,
    lessons: [
      LessonProgressItem(
        lessonId: 'greetings',
        order: 1,
        titleEn: 'Greetings',
        titleTh: 'การทักทาย',
        estimatedMinutesMin: 3,
        estimatedMinutesMax: 5,
        status: LessonProgressStatus.completed,
        isPlayable: true,
      ),
    ],
  );

  test('first play still costs one banana', () {
    expect(
      LearnChapters.bananaCostForLesson(
        'greetings',
        progress: firstPlayProgress,
      ),
      1,
    );
  });

  test('completed hub lesson still costs without a same-day quote', () {
    expect(
      LearnChapters.isLessonCompleted(
        'greetings',
        progress: completedHubProgress,
      ),
      isTrue,
    );
    expect(
      LearnChapters.bananaCostForLesson(
        'greetings',
        progress: completedHubProgress,
      ),
      1,
    );
  });

  test('API quote is the source of truth for banana cost', () {
    expect(
      LearnChapters.bananaCostForLesson(
        'greetings',
        progress: firstPlayProgress,
        quote: const LessonQuote(
          lessonId: 'greetings',
          bananaCost: 0,
          completed: true,
        ),
      ),
      0,
    );
    expect(
      LearnChapters.bananaCostForLesson(
        'greetings',
        progress: completedHubProgress,
        quote: const LessonQuote(
          lessonId: 'greetings',
          bananaCost: 1,
          completed: false,
        ),
      ),
      1,
    );
  });
}
