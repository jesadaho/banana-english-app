import '../../../core/config/content_locale.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/simulation_display.dart';
import 'basics_course.dart';
import 'basics_lessons.dart';
import 'everyday_english_course.dart';
import 'everyday_english_lessons.dart';
import 'foundation_path.dart';
import 'lesson_briefings.dart';
import 'pronunciation_course.dart';
import 'pronunciation_lessons.dart';

/// Learn chapter ids used for routing and analytics.
abstract final class LearnChapters {
  static const basics = 'basics';
  static const everydayEnglish = 'everyday_english';
  static const pronunciation = 'pronunciation';

  static const everydayEnglishLessonIds = {
    'ee_about_me_daily_routine',
    'ee_about_me_food',
    'ee_about_me_home',
    'ee_about_me_work_school',
    'ee_about_me_hobbies',
    'ee_about_me_pets',
    'ee_about_me_people',
    'ee_about_me_friends',
    'ee_about_me_weather',
    'ee_about_me_favorites',
    'ee_about_me_review',
    'ee_around_town_shopping',
    'ee_around_town_restaurant',
    'ee_around_town_coffee',
    'ee_around_town_convenience',
    'ee_around_town_transport',
    'ee_around_town_smart_shopper',
    'ee_around_town_hotel',
    'ee_around_town_airport',
    'ee_around_town_pharmacy',
    'ee_around_town_survival',
    'ee_around_town_review',
    'ee_stories_yesterday',
    'ee_stories_last_weekend',
    'ee_stories_vacation',
    'ee_stories_birthday',
    'ee_stories_school',
    'ee_stories_funny',
    'ee_stories_bad_day',
    'ee_stories_first_time',
    'ee_stories_favorite',
    'ee_stories_last_night',
    'ee_stories_review',
  };

  static String chapterIdForLesson(String lessonId) {
    // Adventure A2 path content lives on the Adventure (Everyday English) tab.
    if (lessonId.startsWith('a2_')) return everydayEnglish;
    if (lessonId.startsWith('pron_') ||
        lessonId.startsWith('fnd_v6_pron_') ||
        lessonId.startsWith('fnd_v7_pron_') ||
        PronunciationCourse.lessonIds.contains(lessonId)) {
      return pronunciation;
    }
    if (everydayEnglishLessonIds.contains(lessonId)) {
      return everydayEnglish;
    }
    return basics;
  }

  /// Display title for a lesson intro / result header.
  static String lessonTitleFor(String lessonId, ContentLocale locale) {
    final en = ContentLocaleResolver.isEnglish(locale);
    final foundationNode =
        activeLearnPathFor(lessonId)?.nodeByContentId(lessonId);
    if (foundationNode != null) {
      return foundationNode.displayTitleFor(english: en);
    }
    final ee = EverydayEnglishCourse.itemById(lessonId);
    if (ee != null) return ee.titleFor(english: en);
    final pron = PronunciationCourse.itemById(lessonId);
    if (pron != null) return pron.titleFor(english: en);
    final basics = BasicsCourse.itemById(lessonId);
    if (basics != null) return basics.titleFor(english: en);
    return ContentLocaleResolver.learnLessonTitle(lessonId, locale);
  }

  static bool isLessonCompleted(
    String lessonId, {
    LessonProgress? progress,
    FoundationPath? path,
    LessonQuote? quote,
  }) {
    if (quote != null) return quote.completed;
    if (progress?.itemFor(lessonId)?.status == LessonProgressStatus.completed) {
      return true;
    }
    final foundation = path ?? activeLearnPathFor(lessonId);
    return foundation?.isContentCompleted(lessonId) ?? false;
  }

  static int bananaCostForLesson(
    String lessonId, {
    LessonProgress? progress,
    FoundationPath? path,
    LessonQuote? quote,
  }) {
    if (quote != null) return quote.bananaCost;
    final itemCost = progress?.itemFor(lessonId)?.bananaCost;
    if (itemCost != null) return itemCost;
    if (path != null && path.isMiniGameReplayFree(lessonId)) return 0;
    return progress?.bananaCost ?? 1;
  }

  /// Badge on lesson intro: sub-chapter name when available.
  static String badgeLabelForLesson(String lessonId, ContentLocale locale) {
    final pron = PronunciationCourse.chapterForLesson(lessonId);
    if (pron != null) {
      return pron.titleFor(english: ContentLocaleResolver.isEnglish(locale));
    }
    final ee = EverydayEnglishCourse.chapterForLesson(lessonId);
    if (ee != null) {
      return ee.titleFor(english: ContentLocaleResolver.isEnglish(locale));
    }
    final basicsChapter = BasicsCourse.chapterForLesson(lessonId);
    if (basicsChapter != null) {
      return basicsChapter.titleFor(
        english: ContentLocaleResolver.isEnglish(locale),
      );
    }
    return ContentLocaleResolver.learnChapterBasics(locale);
  }

  static String chapterRoute(String chapterId) {
    switch (chapterId) {
      case everydayEnglish:
        return '/learn/everyday-english';
      case pronunciation:
        return '/learn/pronunciation';
      case basics:
      default:
        return '/train';
    }
  }

  static String routeForLesson(String lessonId) =>
      chapterRoute(chapterIdForLesson(lessonId));

  static BasicsLesson? lessonById(
    String lessonId, {
    LessonProgress? progress,
  }) {
    return PronunciationLessons.byId(lessonId, progress: progress) ??
        EverydayEnglishLessons.byId(lessonId, progress: progress) ??
        BasicsLessons.byId(lessonId, progress: progress);
  }

  static BasicsLesson? nextInChapter(
    String lessonId, {
    LessonProgress? progress,
  }) {
    // Foundation map wins over Pronunciation / EE catalogs — otherwise a
    // foundation pronunciation node "continues" into the Games pronunciation path.
    final foundation = activeLearnPathFor(lessonId);
    if (foundation != null) {
      final onFoundation = foundation.nodeByContentId(lessonId) != null;
      final nextNode = foundation.nextPathItemAfter(lessonId);
      if (nextNode != null && nextNode.isPlayable) {
        final chapter = foundation.chapterForNode(nextNode.id);
        final simId = nextNode.simulationId;
        final missionTitle = simId == null
            ? null
            : SimulationBriefings.englishTitleFor(simId)
                .replaceAll(RegExp(r'[()]'), '')
                .trim();
        return BasicsLesson(
          number: 0,
          id: nextNode.id,
          title: (missionTitle != null && missionTitle.isNotEmpty)
              ? missionTitle
              : nextNode.displayTitleFor(english: true),
          emoji: nextNode.mapEmoji() ?? chapter?.emoji ?? '🍌',
          iconAsset:
              nextNode.type == FoundationNodeType.mission && simId != null
                  ? SimulationBriefings.bannerAssetFor(simId)
                  : (LessonBriefings.byId(nextNode.lessonId ?? nextNode.id)
                          ?.iconAsset ??
                      nextNode.mapIconAsset()),
          estimatedMinutes: nextNode.estimatedMinutes ?? 3,
          status: BasicsLessonStatus.available,
        );
      }
      if (onFoundation) return null;
    }

    if (chapterIdForLesson(lessonId) == pronunciation) {
      return PronunciationLessons.nextAfter(lessonId, progress: progress);
    }
    if (everydayEnglishLessonIds.contains(lessonId) ||
        EverydayEnglishCourse.itemById(lessonId) != null) {
      return EverydayEnglishLessons.nextAfter(lessonId, progress: progress);
    }

    final basicsNext = BasicsCourse.nextPathItemAfter(lessonId);
    if (basicsNext != null) {
      final chapter = BasicsCourse.chapterForLesson(basicsNext.id);
      return BasicsLesson(
        number: 0,
        id: basicsNext.id,
        title: basicsNext.titleEn,
        emoji: chapter?.emoji ?? '🍌',
        iconAsset: null,
        estimatedMinutes: basicsNext.estimatedMinutes,
        status: BasicsLessonStatus.available,
      );
    }
    return BasicsLessons.nextAfter(lessonId, progress: progress);
  }
}
