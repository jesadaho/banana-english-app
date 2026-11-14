import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/entities.dart';
import 'basics_lessons.dart';
import 'everyday_english_course.dart';
import 'lesson_briefings.dart';

/// Flat helpers for Everyday English playable lessons (API-backed).
///
/// Chapter hierarchy lives in [EverydayEnglishCourse].
abstract final class EverydayEnglishLessons {
  static int get totalCount => EverydayEnglishCourse.totalCount;
  static const progressColor = AppColors.everydayEnglishSky;

  static List<BasicsLesson> get lessons {
    var number = 0;
    return [
      for (final chapter in EverydayEnglishCourse.chapters)
        for (final item in chapter.items)
          if (LessonBriefings.isPlayable(item.id))
            BasicsLesson(
              number: ++number,
              id: item.id,
              title: item.titleEn,
              emoji: chapter.emoji,
              iconAsset: _iconFor(item.id),
              estimatedMinutes: item.estimatedMinutes,
              status: BasicsLessonStatus.available,
            ),
    ];
  }

  static String? _iconFor(String id) {
    switch (id) {
      case 'ee_about_me_family':
        return 'assets/images/learn/lessons/family.webp';
      case 'ee_about_me_daily_routine':
        return 'assets/images/learn/lessons/daily_routine.webp';
      case 'ee_about_me_friends':
        return 'assets/images/learn/lessons/friends.webp';
      case 'ee_about_me_people':
        return 'assets/images/learn/lessons/talking_about_people.webp';
      case 'ee_about_me_food':
        return 'assets/images/learn/lessons/food.webp';
      case 'ee_about_me_home':
        return 'assets/images/learn/lessons/home.webp';
      case 'ee_about_me_work_school':
        return 'assets/images/learn/lessons/work_school.webp';
      case 'ee_about_me_hobbies':
        return 'assets/images/learn/lessons/hobbies.webp';
      case 'ee_about_me_pets':
        return 'assets/images/learn/lessons/pets.webp';
      case 'ee_about_me_weather':
        return 'assets/images/learn/lessons/weather.webp';
      case 'ee_about_me_favorites':
        return 'assets/images/learn/lessons/likes_dislikes.webp';
      case 'ee_about_me_review':
        return 'assets/images/learn/lessons/chapter_review.webp';
      case 'ee_around_town_shopping':
        return 'assets/images/learn/lessons/shopping_basics.webp';
      case 'ee_around_town_restaurant':
      case 'ee_around_town_coffee':
        return 'assets/images/learn/lessons/food.webp';
      case 'ee_around_town_convenience':
      case 'ee_around_town_transport':
        return 'assets/images/learn/lessons/directions.webp';
      case 'ee_around_town_smart_shopper':
        return 'assets/images/learn/lessons/shopping_basics.webp';
      case 'ee_around_town_hotel':
        return 'assets/images/missions/hotel_checkin_easy.webp';
      case 'ee_around_town_airport':
        return 'assets/images/missions/airport_checkin_easy.webp';
      case 'ee_around_town_pharmacy':
        return 'assets/images/missions/pharmacy_easy.webp';
      case 'ee_around_town_survival':
        return 'assets/images/missions/ask_help_easy.webp';
      case 'ee_around_town_review':
        return 'assets/images/learn/lessons/chapter_review.webp';
      case 'ee_stories_yesterday':
        return 'assets/images/learn/lessons/dates_days.webp';
      case 'ee_stories_last_weekend':
        return 'assets/images/learn/lessons/hobbies.webp';
      case 'ee_stories_vacation':
        return 'assets/images/missions/hotel_checkin_easy.webp';
      case 'ee_stories_birthday':
        return 'assets/images/learn/lessons/friends.webp';
      case 'ee_stories_school':
        return 'assets/images/learn/lessons/work_school.webp';
      case 'ee_stories_funny':
        return 'assets/images/learn/lessons/everyday_sentences.webp';
      case 'ee_stories_bad_day':
        return 'assets/images/learn/lessons/weather.webp';
      case 'ee_stories_first_time':
        return 'assets/images/missions/airport_checkin_easy.webp';
      case 'ee_stories_favorite':
        return 'assets/images/learn/lessons/family.webp';
      case 'ee_stories_last_night':
        return 'assets/images/learn/lessons/telling_time.webp';
      case 'talk_about_trip_easy':
        return 'assets/images/missions/talk_about_trip_easy.webp';
      case 'catch_up_old_friend_easy':
        return 'assets/images/missions/catch_up_old_friend_easy.webp';
      case 'explain_what_happened_easy':
        return 'assets/images/missions/explain_what_happened_easy.webp';
      case 'what_were_you_doing_easy':
        return 'assets/images/missions/what_were_you_doing_easy.webp';
      case 'ee_stories_review':
        return 'assets/images/learn/lessons/chapter_review.webp';
      case 'weather':
        return 'assets/images/learn/lessons/weather.webp';
      case 'directions':
        return 'assets/images/learn/lessons/directions.webp';
      case 'shopping_basics':
        return 'assets/images/learn/lessons/shopping_basics.webp';
      default:
        return null;
    }
  }

  static Set<String> get lessonIds => {for (final l in lessons) l.id};

  static BasicsLessonStatus _mapStatus(LessonProgressStatus? status) {
    switch (status) {
      case LessonProgressStatus.completed:
        return BasicsLessonStatus.completed;
      case LessonProgressStatus.inProgress:
        return BasicsLessonStatus.inProgress;
      case LessonProgressStatus.locked:
      case LessonProgressStatus.available:
      case null:
        return BasicsLessonStatus.available;
    }
  }

  static List<BasicsLesson> withProgress(LessonProgress progress) {
    final statusById = {
      for (final lesson in progress.lessons) lesson.lessonId: lesson.status,
    };

    return lessons
        .map(
          (lesson) => lesson.copyWith(
            status: _mapStatus(statusById[lesson.id]),
          ),
        )
        .toList();
  }

  static BasicsLesson? byId(
    String id, {
    LessonProgress? progress,
  }) {
    final source = progress == null ? lessons : withProgress(progress);
    for (final lesson in source) {
      if (lesson.id == id) return lesson;
    }
    return null;
  }

  static BasicsLesson? nextAfter(
    String id, {
    LessonProgress? progress,
  }) {
    final next = EverydayEnglishCourse.nextPathItemAfter(id);
    if (next == null) return null;
    final chapter = EverydayEnglishCourse.chapterForLesson(next.id);
    final status = EverydayEnglishCourse.itemStatus(
      next,
      progress: progress,
      forceUnlock: false,
    );
    return BasicsLesson(
      number: 0,
      id: next.id,
      title: next.titleEn,
      emoji: chapter?.emoji ?? '🍌',
      iconAsset: _iconFor(next.id),
      estimatedMinutes: next.estimatedMinutes,
      status: switch (status) {
        EverydayEnglishItemStatus.completed => BasicsLessonStatus.completed,
        EverydayEnglishItemStatus.inProgress => BasicsLessonStatus.inProgress,
        EverydayEnglishItemStatus.locked => BasicsLessonStatus.locked,
        EverydayEnglishItemStatus.notStarted => BasicsLessonStatus.available,
      },
    );
  }

  static int completedCount(LessonProgress? progress) =>
      EverydayEnglishCourse.completedCount(progress);

  static double progressFraction(LessonProgress? progress) =>
      EverydayEnglishCourse.progressFraction(progress);
}
