import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/learn/domain/lesson_briefings.dart';
import 'package:banana_english/features/learn/domain/pronunciation_course.dart';
import 'package:banana_english/features/learn/domain/pronunciation_lessons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Clear English course is 7 chapters and 54 playable lessons', () {
    expect(PronunciationCourse.chapters, hasLength(7));
    expect(PronunciationCourse.totalCount, 54);
    expect(PronunciationCourse.lessonIds, hasLength(54));

    final flat = [
      for (final chapter in PronunciationCourse.chapters) ...chapter.items,
    ];
    expect(flat, hasLength(54));
    expect(flat.first.id, 'pron_phonics_01_first_code');
    expect(flat[9].id, 'pron_phonics_10_first_phrases');
    expect(flat[10].id, 'pron_phonics_11_sh');
    expect(flat[19].id, 'pron_phonics_20_oa');
    expect(
      flat.any((item) => item.id.startsWith('fnd_v6_')),
      isFalse,
    );
    expect(
      flat.every((item) => LessonBriefings.isPlayable(item.id)),
      isTrue,
    );
    expect(
      PronunciationCourse.nextPlayableLessonId(null),
      'pron_phonics_01_first_code',
    );
  });

  test('phonics lessons have Vocab Drill words', () {
    final phonicsIds = PronunciationCourse.lessonIds
        .where((id) => id.startsWith('pron_phonics_'));
    expect(phonicsIds, hasLength(20));
    for (final id in phonicsIds) {
      expect(
        PronunciationLessons.drillWordsFor(id),
        isNotEmpty,
        reason: '$id needs Vocab Drill words',
      );
    }
  });

  test('chapter titles match Clear English names', () {
    expect(
      PronunciationCourse.chapters.map((chapter) => chapter.titleEn).toList(),
      [
        'Unlock the Sound Code',
        'Patterns That Travel',
        'Clear Sounds for Thai Speakers',
        'Clean Word Endings',
        'Tune Your Vowels',
        'Find the Beat',
        'Speak in Smooth Chunks',
      ],
    );
  });

  test('phonics completions on lesson progress check off the node and advance',
      () {
    expect(
      PronunciationCourse.itemStatus(
        PronunciationCourse.itemById('pron_phonics_01_first_code')!,
        progress: null,
      ),
      PronunciationItemStatus.inProgress,
    );

    const progress = LessonProgress(
      bananaCost: 1,
      lessonReward: LessonRewardInfo(xp: 20, seeds: 10),
      completedCount: 1,
      totalPlayable: 54,
      currentLessonId: 'greetings',
      lastStudiedLessonId: 'pron_phonics_01_first_code',
      lessons: [
        LessonProgressItem(
          lessonId: 'pron_phonics_01_first_code',
          order: 1,
          titleEn: 'Your First Sound Code',
          titleTh: 'เสียงแรกที่อ่านเป็นคำ',
          estimatedMinutesMin: 3,
          estimatedMinutesMax: 5,
          status: LessonProgressStatus.completed,
          isPlayable: true,
        ),
      ],
    );

    expect(PronunciationCourse.completedCount(progress), 1);
    expect(
      PronunciationCourse.itemStatus(
        PronunciationCourse.itemById('pron_phonics_01_first_code')!,
        progress: progress,
      ),
      PronunciationItemStatus.completed,
    );
    expect(
      PronunciationCourse.nextPlayableLessonId(progress),
      'pron_phonics_02_more_words',
    );
    expect(
      PronunciationCourse.itemStatus(
        PronunciationCourse.itemById('pron_phonics_02_more_words')!,
        progress: progress,
      ),
      PronunciationItemStatus.inProgress,
    );
  });
}
