import 'package:flutter/material.dart' show Color;

import '../../../domain/entities/entities.dart';
import 'basics_lessons.dart';
import 'lesson_briefings.dart';

enum BasicsItemStatus {
  completed,
  inProgress,
  notStarted,
  locked,
}

/// One lesson (or mini-game) inside a Basics sub-chapter.
class BasicsItem {
  const BasicsItem({
    required this.id,
    required this.code,
    required this.titleEn,
    required this.titleTh,
    required this.estimatedMinutes,
    this.estimatedSeconds,
    this.isEmojiSpeak = false,
    this.unlockAfterLessonIds = const [],
  });

  final String id;
  final String code;
  final String titleEn;
  final String titleTh;
  final int estimatedMinutes;

  /// When set (e.g. Emoji Speak ~45s), path UI shows seconds instead of minutes.
  final int? estimatedSeconds;

  /// Vocab review mini-game (not a voice lesson).
  final bool isEmojiSpeak;

  /// Lesson ids that must be completed before this mini-game unlocks.
  final List<String> unlockAfterLessonIds;

  bool get isPlayable => isEmojiSpeak || LessonBriefings.isPlayable(id);

  String titleFor({required bool english}) => english ? titleEn : titleTh;
}

/// Sub-chapter under Basics (e.g. First Contact, People Around You).
class BasicsChapter {
  const BasicsChapter({
    required this.id,
    required this.number,
    required this.emoji,
    required this.titleEn,
    required this.titleTh,
    required this.items,
  });

  final String id;
  final int number;
  final String emoji;
  final String titleEn;
  final String titleTh;
  final List<BasicsItem> items;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  /// Lessons that count toward chapter progress (excludes mini-games).
  List<BasicsItem> get progressItems =>
      items.where((item) => !item.isEmojiSpeak).toList();

  int get totalCount => progressItems.length;

  int completedCount(LessonProgress? progress) {
    if (progress == null) return 0;
    return progressItems.where((item) {
      final status = progress.itemFor(item.id)?.status;
      return status == LessonProgressStatus.completed;
    }).length;
  }

  double progressFraction(LessonProgress? progress) {
    if (totalCount == 0) return 0;
    return completedCount(progress) / totalCount;
  }

  /// A chapter opens as soon as any of its voice lessons has content.
  bool get isUnlocked =>
      progressItems.any((item) => LessonBriefings.isPlayable(item.id));
}

/// Course scaffold for Basics (expandable chapters + lessons).
abstract final class BasicsCourse {
  static const Color progressColor = BasicsLessons.progressColor;

  static const totalCount = 16;

  static const List<BasicsChapter> chapters = [
    BasicsChapter(
      id: 'first_contact',
      number: 1,
      emoji: '👋',
      titleEn: 'First Contact',
      titleTh: 'เปิดสนทนา',
      items: [
        BasicsItem(
          id: 'greetings',
          code: '1.1',
          titleEn: 'Greetings',
          titleTh: 'การทักทาย',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'introductions',
          code: '1.2',
          titleEn: 'Introductions',
          titleTh: 'การแนะนำตัว',
          estimatedMinutes: 3,
        ),
        BasicsItem(
          id: 'yes_no_maybe',
          code: '1.3',
          titleEn: 'Yes, No & Basics',
          titleTh: 'ใช่ ไม่ และพื้นฐาน',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'polite_expressions',
          code: '1.4',
          titleEn: 'Polite Expressions',
          titleTh: 'คำสุภาพ',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'emoji_speak_first_contact',
          code: '1.E',
          titleEn: '🎮 Emoji Speak',
          titleTh: '🎮 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: [
            'greetings',
            'introductions',
            'yes_no_maybe',
            'polite_expressions',
          ],
        ),
      ],
    ),
    BasicsChapter(
      id: 'people_around_you',
      number: 2,
      emoji: '👥',
      titleEn: 'People Around You',
      titleTh: 'คนรอบตัว',
      items: [
        BasicsItem(
          id: 'meet_people',
          code: '2.1',
          titleEn: 'Talking About Yourself',
          titleTh: 'พูดเกี่ยวกับตัวเอง',
          estimatedMinutes: 4,
        ),
        BasicsItem(
          id: 'talk_about_groups',
          code: '2.2',
          titleEn: 'Talking About People & Things',
          titleTh: 'พูดถึงคนอื่นและสิ่งของ',
          estimatedMinutes: 4,
        ),
        BasicsItem(
          id: 'ee_about_me_family',
          code: '2.3',
          titleEn: 'Family',
          titleTh: 'ครอบครัว',
          estimatedMinutes: 4,
        ),
        BasicsItem(
          id: 'emoji_speak_people_around_you',
          code: '2.E',
          titleEn: '🎮 Emoji Speak',
          titleTh: '🎮 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: [
            'meet_people',
            'talk_about_groups',
            'ee_about_me_family',
          ],
        ),
      ],
    ),
    BasicsChapter(
      id: 'numbers_daily_utility',
      number: 3,
      emoji: '🔢',
      titleEn: 'Numbers & Daily Utility',
      titleTh: 'ตัวเลขและเรื่องใกล้ตัว',
      items: [
        BasicsItem(
          id: 'numbers',
          code: '3.1',
          titleEn: 'Numbers',
          titleTh: 'ตัวเลข',
          estimatedMinutes: 4,
        ),
        BasicsItem(
          id: 'telling_time',
          code: '3.2',
          titleEn: 'Time',
          titleTh: 'เวลา',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'everyday_numbers',
          code: '3.3',
          titleEn: 'More Numbers',
          titleTh: 'ตัวเลขเพิ่มเติม',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'money_prices',
          code: '3.4',
          titleEn: 'Money & Prices',
          titleTh: 'เงินและราคา',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'emoji_speak_numbers_daily_utility',
          code: '3.E',
          titleEn: '🎮 Emoji Speak',
          titleTh: '🎮 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: [
            'numbers',
            'telling_time',
            'everyday_numbers',
            'money_prices',
          ],
        ),
      ],
    ),
    BasicsChapter(
      id: 'expressing_yourself',
      number: 4,
      emoji: '💬',
      titleEn: 'Expressing Yourself',
      titleTh: 'บอกความต้องการ',
      items: [
        BasicsItem(
          id: 'likes_dislikes',
          code: '4.1',
          titleEn: 'Likes & Dislikes',
          titleTh: 'ชอบและไม่ชอบ',
          estimatedMinutes: 4,
        ),
        BasicsItem(
          id: 'wants_needs',
          code: '4.2',
          titleEn: 'Wants & Needs',
          titleTh: 'อยากได้และความจำเป็น',
          estimatedMinutes: 4,
        ),
        BasicsItem(
          id: 'can_cant',
          code: '4.3',
          titleEn: "Can & Can't",
          titleTh: 'ความสามารถ',
          estimatedMinutes: 4,
        ),
        BasicsItem(
          id: 'asking_for_help',
          code: '4.4',
          titleEn: 'Asking for Help',
          titleTh: 'ขอความช่วยเหลือ',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'asking_questions',
          code: '4.5',
          titleEn: 'Simple Questions',
          titleTh: 'คำถามง่ายๆ',
          estimatedMinutes: 5,
        ),
        BasicsItem(
          id: 'emoji_speak_expressing_yourself',
          code: '4.E',
          titleEn: '🎮 Emoji Speak',
          titleTh: '🎮 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: [
            'likes_dislikes',
            'wants_needs',
            'can_cant',
            'asking_for_help',
            'asking_questions',
          ],
        ),
      ],
    ),
  ];

  static BasicsChapter? chapterForLesson(String lessonId) {
    for (final chapter in chapters) {
      for (final item in chapter.items) {
        if (item.id == lessonId) return chapter;
      }
    }
    return null;
  }

  static BasicsItem? itemById(String lessonId) {
    for (final chapter in chapters) {
      for (final item in chapter.items) {
        if (item.id == lessonId) return item;
      }
    }
    return null;
  }

  /// Next voice lesson after [itemId] in course order (skips mini-games).
  static BasicsItem? nextLessonAfter(String itemId) {
    final flat = <BasicsItem>[
      for (final chapter in chapters) ...chapter.items,
    ];
    final index = flat.indexWhere((item) => item.id == itemId);
    if (index < 0) return null;
    for (var i = index + 1; i < flat.length; i++) {
      final item = flat[i];
      if (!item.isEmojiSpeak && item.isPlayable) return item;
    }
    return null;
  }

  /// Next playable row on the Basics path (includes Emoji Speak).
  static BasicsItem? nextPathItemAfter(String itemId) {
    final flat = <BasicsItem>[
      for (final chapter in chapters) ...chapter.items,
    ];
    final index = flat.indexWhere((item) => item.id == itemId);
    if (index < 0) return null;
    for (var i = index + 1; i < flat.length; i++) {
      final item = flat[i];
      if (item.isPlayable) return item;
    }
    return null;
  }

  static String routeForItem(BasicsItem item) {
    if (item.isEmojiSpeak) return '/learn/emoji-speak/${item.id}/intro';
    return '/learn/lesson/${item.id}';
  }

  static int completedCount(LessonProgress? progress) {
    if (progress == null) return 0;
    var count = 0;
    for (final chapter in chapters) {
      count += chapter.completedCount(progress);
    }
    return count;
  }

  static double progressFraction(LessonProgress? progress) {
    if (totalCount == 0) return 0;
    return completedCount(progress) / totalCount;
  }

  /// Emoji Speak unlocks after the listed parent lesson(s) are completed.
  static bool isEmojiSpeakUnlocked(
    BasicsItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (!item.isEmojiSpeak) return false;
    if (item.unlockAfterLessonIds.isEmpty) return true;
    if (progress == null) return false;
    return item.unlockAfterLessonIds.every(
      (id) => progress.itemFor(id)?.status == LessonProgressStatus.completed,
    );
  }

  /// Node status: completed / in-progress (current or next) / not started / locked.
  static BasicsItemStatus itemStatus(
    BasicsItem item, {
    LessonProgress? progress,
    Set<String> emojiSpeakCompleted = const {},
    bool forceUnlock = false,
  }) {
    if (item.isEmojiSpeak) {
      if (emojiSpeakCompleted.contains(item.id)) {
        return BasicsItemStatus.completed;
      }
      if (!isEmojiSpeakUnlocked(
        item,
        progress: progress,
        forceUnlock: forceUnlock,
      )) {
        return BasicsItemStatus.locked;
      }
      return BasicsItemStatus.notStarted;
    }

    final status = progress?.itemFor(item.id)?.status;
    if (status == LessonProgressStatus.completed) {
      return BasicsItemStatus.completed;
    }
    if (!item.isPlayable) return BasicsItemStatus.locked;

    final nextId = nextPlayableLessonId(progress);
    if (nextId != null && item.id == nextId) {
      return BasicsItemStatus.inProgress;
    }
    if (status == LessonProgressStatus.inProgress) {
      return BasicsItemStatus.inProgress;
    }
    return BasicsItemStatus.notStarted;
  }

  /// Resume the last studied Basics lesson when still incomplete; otherwise
  /// the first incomplete playable lesson in catalog order.
  /// Skips Emoji Speak mini-games.
  static String? nextPlayableLessonId(LessonProgress? progress) {
    if (progress == null) {
      for (final chapter in chapters) {
        for (final item in chapter.items) {
          if (item.isPlayable && !item.isEmojiSpeak) return item.id;
        }
      }
      return null;
    }
    final orderedIds = [
      for (final chapter in chapters)
        for (final item in chapter.items)
          if (!item.isEmojiSpeak) item.id,
    ];
    return progress.resumeOrFirstIncomplete(
      orderedIds,
      isEligible: (id) {
        final item = itemById(id);
        return item != null && item.isPlayable && !item.isEmojiSpeak;
      },
    );
  }
}
