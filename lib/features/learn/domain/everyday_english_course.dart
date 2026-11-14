import 'package:flutter/material.dart' show Color;

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/entities.dart';
import 'lesson_briefings.dart';

enum EverydayEnglishItemStatus {
  completed,
  inProgress,
  notStarted,
  locked,
}

/// One lesson (or challenge) inside an Everyday English sub-chapter.
class EverydayEnglishItem {
  const EverydayEnglishItem({
    required this.id,
    required this.code,
    required this.titleEn,
    required this.titleTh,
    required this.estimatedMinutes,
    this.estimatedSeconds,
    this.isChallenge = false,
    this.isChapterReview = false,
    this.simulationId,
    this.relatedMissionId,
    this.isEmojiSpeak = false,
    this.isSpeakChallenge = false,
    this.isWordChoice = false,
    this.isStoryBuilder = false,
    this.isWhatsHappen = false,
    this.isComingSoon = false,
    this.unlockAfterLessonIds = const [],
  });

  final String id;
  final String code;
  final String titleEn;
  final String titleTh;
  final int estimatedMinutes;

  /// When set (e.g. Emoji Speak ~45s), path UI shows seconds instead of minutes.
  final int? estimatedSeconds;
  final bool isChallenge;

  /// Grammar / chapter wrap-up after all regular lessons in the chapter.
  final bool isChapterReview;

  /// When set, this row opens a speaking mission (`/mission/:id`) instead of a lesson.
  final String? simulationId;

  /// Soft-gate mission offered on the lesson result screen (optional practice).
  final String? relatedMissionId;

  /// Mini-game row that opens `/learn/emoji-speak/:id/intro`.
  final bool isEmojiSpeak;

  /// Sentence Speak Challenge row that opens `/learn/speak-challenge/:id`.
  final bool isSpeakChallenge;

  /// Word Choice mini-game row that opens `/learn/word-choice/:id`.
  final bool isWordChoice;

  /// Story Builder mini-game row that opens `/learn/story-builder/:id`.
  final bool isStoryBuilder;

  /// What's happen? mini-game row that opens `/learn/whats-happen/:id`.
  final bool isWhatsHappen;

  /// Placeholder row (e.g. Chapter Boss) — visible but not playable yet.
  final bool isComingSoon;

  /// Lesson ids that must be completed before this mini-game unlocks.
  final List<String> unlockAfterLessonIds;

  bool get isChallengeMission => simulationId != null;

  bool get isMiniGame =>
      isEmojiSpeak ||
      isSpeakChallenge ||
      isWordChoice ||
      isStoryBuilder ||
      isWhatsHappen;

  bool get isPlayable =>
      !isComingSoon &&
      (isChallengeMission ||
          isEmojiSpeak ||
          isSpeakChallenge ||
          isWordChoice ||
          isStoryBuilder ||
          isWhatsHappen ||
          LessonBriefings.isPlayable(id));

  String titleFor({required bool english}) => english ? titleEn : titleTh;
}

/// Sub-chapter under Everyday English (e.g. About Me, Daily Life).
class EverydayEnglishChapter {
  const EverydayEnglishChapter({
    required this.id,
    required this.number,
    required this.emoji,
    required this.titleEn,
    required this.titleTh,
    required this.items,
    this.subtitleEn,
    this.subtitleTh,
    this.isComingSoon = false,
  });

  final String id;
  final int number;
  final String emoji;
  final String titleEn;
  final String titleTh;
  final String? subtitleEn;
  final String? subtitleTh;
  final List<EverydayEnglishItem> items;

  /// Entire chapter is visible but locked until ready.
  final bool isComingSoon;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  String? subtitleFor({required bool english}) {
    final value = english ? subtitleEn : subtitleTh;
    if (value == null || value.isEmpty) return null;
    return value;
  }

  /// Lessons only (excludes challenge missions, mini-games, placeholders, chapter review).
  List<EverydayEnglishItem> get progressItems => items
      .where(
        (item) =>
            !item.isChapterReview &&
            !item.isChallengeMission &&
            !item.isMiniGame &&
            !item.isComingSoon,
      )
      .toList();

  List<EverydayEnglishItem> get lessonItems => items
      .where(
        (item) =>
            !item.isChapterReview &&
            !item.isChallengeMission &&
            !item.isMiniGame &&
            !item.isComingSoon,
      )
      .toList();

  EverydayEnglishItem? get chapterReviewItem {
    for (final item in items) {
      if (item.isChapterReview) return item;
    }
    return null;
  }

  List<EverydayEnglishItem> get challengeMissionItems =>
      items.where((item) => item.isChallengeMission).toList();

  /// End-of-chapter challenges (unlock after Lesson Summary).
  List<EverydayEnglishItem> get endChallengeMissionItems => items
      .where(
        (item) => item.isChallengeMission && item.unlockAfterLessonIds.isEmpty,
      )
      .toList();

  /// Mid-chapter missions gated by [unlockAfterLessonIds].
  List<EverydayEnglishItem> get inlineChallengeMissionItems => items
      .where(
        (item) =>
            item.isChallengeMission && item.unlockAfterLessonIds.isNotEmpty,
      )
      .toList();

  bool allLessonsCompleted(LessonProgress? progress) {
    final lessons = lessonItems;
    if (lessons.isEmpty) return true;
    if (progress == null) return false;
    return lessons.every(
      (item) =>
          progress.itemFor(item.id)?.status == LessonProgressStatus.completed,
    );
  }

  bool chapterReviewCompleted(LessonProgress? progress) {
    final review = chapterReviewItem;
    if (review == null) return true;
    if (progress == null) return false;
    return progress.itemFor(review.id)?.status ==
        LessonProgressStatus.completed;
  }

  /// Emoji Speak unlocks after the listed parent lesson(s) are completed.
  bool isEmojiSpeakUnlocked(
    EverydayEnglishItem item, {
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

  /// Speak Challenge unlocks after the listed lessons are completed.
  bool isSpeakChallengeUnlocked(
    EverydayEnglishItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (!item.isSpeakChallenge) return false;
    if (item.unlockAfterLessonIds.isEmpty) return true;
    if (progress == null) return false;
    return item.unlockAfterLessonIds.every(
      (id) => progress.itemFor(id)?.status == LessonProgressStatus.completed,
    );
  }

  /// Word Choice unlocks after the listed lessons are completed.
  bool isWordChoiceUnlocked(
    EverydayEnglishItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (!item.isWordChoice) return false;
    if (item.unlockAfterLessonIds.isEmpty) return true;
    if (progress == null) return false;
    return item.unlockAfterLessonIds.every(
      (id) => progress.itemFor(id)?.status == LessonProgressStatus.completed,
    );
  }

  /// Story Builder unlocks after the listed lessons are completed.
  bool isStoryBuilderUnlocked(
    EverydayEnglishItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (!item.isStoryBuilder) return false;
    if (item.unlockAfterLessonIds.isEmpty) return true;
    if (progress == null) return false;
    return item.unlockAfterLessonIds.every(
      (id) => progress.itemFor(id)?.status == LessonProgressStatus.completed,
    );
  }

  /// What's happen? unlocks after the listed lessons are completed.
  bool isWhatsHappenUnlocked(
    EverydayEnglishItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (!item.isWhatsHappen) return false;
    if (item.unlockAfterLessonIds.isEmpty) return true;
    if (progress == null) return false;
    return item.unlockAfterLessonIds.every(
      (id) => progress.itemFor(id)?.status == LessonProgressStatus.completed,
    );
  }

  /// Challenge mission unlocks after the listed parent lesson(s) are completed.
  /// End-of-chapter missions (no [unlockAfterLessonIds]) unlock after Lesson Summary.
  bool isChallengeMissionUnlocked(
    EverydayEnglishItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (!item.isChallengeMission) return false;
    if (item.unlockAfterLessonIds.isNotEmpty) {
      if (progress == null) return false;
      return item.unlockAfterLessonIds.every(
        (id) => progress.itemFor(id)?.status == LessonProgressStatus.completed,
      );
    }
    return chapterReviewCompleted(progress);
  }

  bool isItemUnlocked(
    EverydayEnglishItem item, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (item.isChapterReview) return allLessonsCompleted(progress);
    if (item.isChallengeMission) {
      return isChallengeMissionUnlocked(
        item,
        progress: progress,
        forceUnlock: forceUnlock,
      );
    }
    if (item.isEmojiSpeak) {
      return isEmojiSpeakUnlocked(
        item,
        progress: progress,
        forceUnlock: forceUnlock,
      );
    }
    if (item.isSpeakChallenge) {
      return isSpeakChallengeUnlocked(
        item,
        progress: progress,
        forceUnlock: forceUnlock,
      );
    }
    if (item.isWordChoice) {
      return isWordChoiceUnlocked(
        item,
        progress: progress,
        forceUnlock: forceUnlock,
      );
    }
    if (item.isStoryBuilder) {
      return isStoryBuilderUnlocked(
        item,
        progress: progress,
        forceUnlock: forceUnlock,
      );
    }
    if (item.isWhatsHappen) {
      return isWhatsHappenUnlocked(
        item,
        progress: progress,
        forceUnlock: forceUnlock,
      );
    }
    return true;
  }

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

  /// Playable lessons + review used for chapter-progress gates.
  List<EverydayEnglishItem> get playableProgressItems =>
      progressItems.where((item) => item.isPlayable).toList();

  /// True when every playable lesson in this chapter is completed.
  /// Chapters with progress rows but no playable content are not complete yet.
  bool isFullyCompleted(LessonProgress? progress) {
    final playable = playableProgressItems;
    if (playable.isEmpty) return progressItems.isEmpty;
    if (progress == null) return false;
    return playable.every(
      (item) =>
          progress.itemFor(item.id)?.status == LessonProgressStatus.completed,
    );
  }

  /// Early access: a chapter opens as soon as any of its lessons has content.
  /// Prefer [EverydayEnglishCourse.isChapterUnlocked] for sequential gates.
  bool get isUnlocked => !isComingSoon && items.any((item) => item.isPlayable);
}

/// Course scaffold for Everyday English (expandable chapters + lessons).
abstract final class EverydayEnglishCourse {
  static const Color progressColor = AppColors.everydayEnglishSky;

  /// First Steps (10) + City Explorer (10) + Story Time (10) progress items.
  static const totalCount = 30;

  static const List<EverydayEnglishChapter> chapters = [
    EverydayEnglishChapter(
      id: 'about_me',
      number: 1,
      emoji: '👋',
      titleEn: 'First Steps',
      titleTh: 'ก้าวแรก',
      subtitleEn: 'Build your speaking foundation.',
      subtitleTh: 'สร้างพื้นฐานการพูดของคุณ',
      items: [
        EverydayEnglishItem(
          id: 'ee_about_me_daily_routine',
          code: '1.1',
          titleEn: 'Daily Routine',
          titleTh: 'กิจวัตรประจำวัน',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_about_me_daily_routine',
          code: '1.E0',
          titleEn: '⏰ Emoji Speak',
          titleTh: '⏰ Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_about_me_daily_routine'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_food',
          code: '1.2',
          titleEn: 'Food & Drinks',
          titleTh: 'อาหารและเครื่องดื่ม',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_about_me_food',
          code: '1.E1',
          titleEn: '🍕 Emoji Speak',
          titleTh: '🍕 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_about_me_food'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_home',
          code: '1.3',
          titleEn: 'Home',
          titleTh: 'บ้าน',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_about_me_home',
          code: '1.E2',
          titleEn: '🏠 Emoji Speak',
          titleTh: '🏠 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_about_me_home'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_work_school',
          code: '1.4',
          titleEn: 'Work & School',
          titleTh: 'งานและการเรียน',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_about_me_jobs',
          code: '1.E3',
          titleEn: '👨‍💼 Emoji Speak',
          titleTh: '👨‍💼 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_about_me_work_school'],
        ),
        EverydayEnglishItem(
          id: 'small_talk_easy',
          code: '1.M1',
          titleEn: 'Talk About Yourself',
          titleTh: 'คุยเรื่องตัวเอง',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'small_talk_easy',
          unlockAfterLessonIds: ['ee_about_me_work_school'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_hobbies',
          code: '1.5',
          titleEn: 'Hobbies',
          titleTh: 'งานอดิเรก',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_about_me_activities',
          code: '1.E4',
          titleEn: '⚽ Emoji Speak',
          titleTh: '⚽ Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_about_me_hobbies'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_pets',
          code: '1.6',
          titleEn: 'Pets',
          titleTh: 'สัตว์เลี้ยง',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_about_me_animals',
          code: '1.E5',
          titleEn: '🐾 Emoji Speak',
          titleTh: '🐾 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_about_me_pets'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_people',
          code: '1.7',
          titleEn: 'People in My Life',
          titleTh: 'คนในชีวิตฉัน',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_about_me_personality',
          code: '1.E6',
          titleEn: '😀 Emoji Speak',
          titleTh: '😀 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_about_me_people'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_friends',
          code: '1.8',
          titleEn: 'Friends & Social',
          titleTh: 'เพื่อนและสังคม',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_about_me_social',
          code: '1.SC1',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 1,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_about_me_friends'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_weather',
          code: '1.9',
          titleEn: 'Weather',
          titleTh: 'สภาพอากาศ',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_about_me_weather',
          code: '1.SC2',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 1,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_about_me_weather'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_favorites',
          code: '1.10',
          titleEn: 'Favorites',
          titleTh: 'เรื่องของโปรด',
          estimatedMinutes: 6,
        ),
        EverydayEnglishItem(
          id: 'word_choice_ee_about_me_describe',
          code: '1.WC1',
          titleEn: '🎯 Describe It!',
          titleTh: '🎯 Describe It!',
          estimatedMinutes: 1,
          isWordChoice: true,
          unlockAfterLessonIds: ['ee_about_me_favorites'],
        ),
        EverydayEnglishItem(
          id: 'meet_new_friend_easy',
          code: '1.M2',
          titleEn: 'Meet New Friend',
          titleTh: 'พบเพื่อนใหม่',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'meet_new_friend_easy',
          unlockAfterLessonIds: ['ee_about_me_favorites'],
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_chapter_boss',
          code: '1.Boss',
          titleEn: '👑 Chapter Boss - Coming soon',
          titleTh: '👑 Chapter Boss - Coming soon',
          estimatedMinutes: 0,
          isComingSoon: true,
        ),
        EverydayEnglishItem(
          id: 'ee_about_me_review',
          code: '1.R',
          titleEn: 'Lesson Summary',
          titleTh: 'สรุปบทเรียน',
          estimatedMinutes: 6,
          isChapterReview: true,
        ),
      ],
    ),
    EverydayEnglishChapter(
      id: 'everyday_life',
      number: 2,
      emoji: '🏙️',
      titleEn: 'Explore the City',
      titleTh: 'นักสำรวจเมือง',
      subtitleEn: 'Learn English in real-world situations.',
      subtitleTh: 'เรียนภาษาอังกฤษในสถานการณ์จริง',
      items: [
        EverydayEnglishItem(
          id: 'ee_around_town_shopping',
          code: '2.1',
          titleEn: 'Shopping',
          titleTh: 'ซื้อของ',
          estimatedMinutes: 9,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_everyday_life_clothes',
          code: '2.E1',
          titleEn: '👕 Emoji Speak',
          titleTh: '👕 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_around_town_shopping'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_restaurant',
          code: '2.2',
          titleEn: 'Restaurant',
          titleTh: 'ร้านอาหาร',
          estimatedMinutes: 9,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_everyday_life_menu',
          code: '2.E2',
          titleEn: '🍽️ Emoji Speak',
          titleTh: '🍽️ Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_around_town_restaurant'],
        ),
        EverydayEnglishItem(
          id: 'restaurant_order_easy',
          code: '2.M1',
          titleEn: 'Restaurant Order',
          titleTh: 'สั่งอาหาร',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'restaurant_order_easy',
          unlockAfterLessonIds: ['ee_around_town_restaurant'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_coffee',
          code: '2.3',
          titleEn: 'Coffee Shop',
          titleTh: 'ร้านกาแฟ',
          estimatedMinutes: 9,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_everyday_life_coffee',
          code: '2.E3',
          titleEn: '☕ Emoji Speak',
          titleTh: '☕ Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_around_town_coffee'],
        ),
        EverydayEnglishItem(
          id: 'coffee_order_easy',
          code: '2.M2',
          titleEn: 'Coffee Order',
          titleTh: 'สั่งกาแฟ',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'coffee_order_easy',
          unlockAfterLessonIds: ['ee_around_town_coffee'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_convenience',
          code: '2.4',
          titleEn: 'Explore the City',
          titleTh: 'สำรวจเมือง',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_everyday_life_places',
          code: '2.E4',
          titleEn: '🏛️ Emoji Speak',
          titleTh: '🏛️ Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_around_town_convenience'],
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_everyday_life_1',
          code: '2.SC1',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 1,
          isSpeakChallenge: true,
          unlockAfterLessonIds: [
            'ee_around_town_convenience',
          ],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_transport',
          code: '2.5',
          titleEn: 'Transportation',
          titleTh: 'การเดินทาง',
          estimatedMinutes: 9,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_everyday_life_vehicles',
          code: '2.E5',
          titleEn: '🚌 Emoji Speak',
          titleTh: '🚌 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_around_town_transport'],
        ),
        EverydayEnglishItem(
          id: 'taxi_ride_easy',
          code: '2.M3',
          titleEn: 'Taxi Ride',
          titleTh: 'เรียกแท็กซี่',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'taxi_ride_easy',
          unlockAfterLessonIds: ['ee_around_town_transport'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_smart_shopper',
          code: '2.6',
          titleEn: 'Smart Shopper',
          titleTh: 'ช้อปเปรียบเทียบ',
          estimatedMinutes: 7,
        ),
        EverydayEnglishItem(
          id: 'word_choice_ee_around_town_compare',
          code: '2.WC1',
          titleEn: '👀 Compare It!',
          titleTh: '👀 Compare It!',
          estimatedMinutes: 2,
          isWordChoice: true,
          unlockAfterLessonIds: ['ee_around_town_smart_shopper'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_hotel',
          code: '2.7',
          titleEn: 'Hotel',
          titleTh: 'โรงแรม',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_everyday_life_hotel',
          code: '2.SC2',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_around_town_hotel'],
        ),
        EverydayEnglishItem(
          id: 'hotel_checkin_easy',
          code: '2.M4',
          titleEn: 'Hotel Check-in',
          titleTh: 'เช็กอินโรงแรม',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'hotel_checkin_easy',
          unlockAfterLessonIds: ['ee_around_town_hotel'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_airport',
          code: '2.8',
          titleEn: 'Airport',
          titleTh: 'สนามบิน',
          estimatedMinutes: 9,
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_everyday_life_countries',
          code: '2.E7',
          titleEn: '✈️ Emoji Speak',
          titleTh: '✈️ Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: ['ee_around_town_airport'],
        ),
        EverydayEnglishItem(
          id: 'airport_checkin_easy',
          code: '2.M5',
          titleEn: 'Airport Check-in',
          titleTh: 'เช็กอินสนามบิน',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'airport_checkin_easy',
          unlockAfterLessonIds: ['ee_around_town_airport'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_pharmacy',
          code: '2.9',
          titleEn: 'Pharmacy',
          titleTh: 'ร้านยา',
          estimatedMinutes: 9,
          relatedMissionId: 'pharmacy_easy',
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_everyday_life_pharmacy',
          code: '2.SC3',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_around_town_pharmacy'],
        ),
        EverydayEnglishItem(
          id: 'pharmacy_easy',
          code: '2.M6',
          titleEn: 'At the Pharmacy',
          titleTh: 'ที่ร้านยา',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'pharmacy_easy',
          unlockAfterLessonIds: ['ee_around_town_pharmacy'],
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_survival',
          code: '2.10',
          titleEn: 'Survival English',
          titleTh: 'เอาตัวรอด',
          estimatedMinutes: 6,
          relatedMissionId: 'ask_help_easy',
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_everyday_life_survival',
          code: '2.SC4',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_around_town_survival'],
        ),
        EverydayEnglishItem(
          id: 'ask_help_easy',
          code: '2.M7',
          titleEn: 'Ask for Help',
          titleTh: 'ขอความช่วยเหลือ',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'ask_help_easy',
          unlockAfterLessonIds: ['ee_around_town_survival'],
        ),
        EverydayEnglishItem(
          id: 'ee_everyday_life_chapter_boss',
          code: '2.Boss',
          titleEn: '👑 Chapter Boss - Coming soon',
          titleTh: '👑 Chapter Boss - Coming soon',
          estimatedMinutes: 0,
          isComingSoon: true,
        ),
        EverydayEnglishItem(
          id: 'ee_around_town_review',
          code: '2.R',
          titleEn: 'Lesson Summary',
          titleTh: 'สรุปบทเรียน',
          estimatedMinutes: 6,
          isChapterReview: true,
        ),
      ],
    ),
    EverydayEnglishChapter(
      id: 'stories',
      number: 3,
      emoji: '📖',
      titleEn: 'Story Time',
      titleTh: 'เวลาเล่าเรื่อง',
      subtitleEn: 'Share memories and tell your stories.',
      subtitleTh: 'เล่าความทรงจำและเรื่องราวของคุณ',
      items: [
        EverydayEnglishItem(
          id: 'ee_stories_yesterday',
          code: '3.1',
          titleEn: 'Yesterday',
          titleTh: 'เมื่อวาน',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'word_choice_ee_stories_yesterday',
          code: '3.WC1',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isWordChoice: true,
          unlockAfterLessonIds: ['ee_stories_yesterday'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_last_weekend',
          code: '3.2',
          titleEn: 'Last Weekend',
          titleTh: 'สุดสัปดาห์ที่แล้ว',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'ee_stories_vacation',
          code: '3.3',
          titleEn: 'Vacation',
          titleTh: 'ท่องเที่ยว',
          estimatedMinutes: 4,
          relatedMissionId: 'talk_about_trip_easy',
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_stories_1',
          code: '3.E1',
          titleEn: '🥾 Emoji Speak',
          titleTh: '🥾 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: [
            'ee_stories_yesterday',
            'ee_stories_last_weekend',
            'ee_stories_vacation',
          ],
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_stories_last_weekend',
          code: '3.SC1',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_stories_last_weekend'],
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_stories_vacation',
          code: '3.SC2',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_stories_vacation'],
        ),
        EverydayEnglishItem(
          id: 'talk_about_trip_easy',
          code: '3.M1',
          titleEn: 'Talk About Your Trip',
          titleTh: '✈️ เล่าเรื่องทริป',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'talk_about_trip_easy',
          unlockAfterLessonIds: ['ee_stories_vacation'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_birthday',
          code: '3.4',
          titleEn: 'Birthday',
          titleTh: 'วันเกิด',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'story_builder_ee_stories_birthday',
          code: '3.SB1',
          titleEn: '🧩 Story Builder',
          titleTh: '🧩 Story Builder',
          estimatedMinutes: 2,
          isStoryBuilder: true,
          unlockAfterLessonIds: ['ee_stories_birthday'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_school',
          code: '3.5',
          titleEn: 'School Memories',
          titleTh: 'ความทรงจำโรงเรียน',
          estimatedMinutes: 4,
          relatedMissionId: 'catch_up_old_friend_easy',
        ),
        EverydayEnglishItem(
          id: 'ee_stories_funny',
          code: '3.6',
          titleEn: 'Funny Story',
          titleTh: 'เรื่องตลก',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'story_builder_ee_stories_funny',
          code: '3.SB2',
          titleEn: '🧩 Story Builder',
          titleTh: '🧩 Story Builder',
          estimatedMinutes: 2,
          isStoryBuilder: true,
          unlockAfterLessonIds: ['ee_stories_funny'],
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_stories_2',
          code: '3.E2',
          titleEn: '🎂 Emoji Speak',
          titleTh: '🎂 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: [
            'ee_stories_birthday',
            'ee_stories_school',
            'ee_stories_funny',
          ],
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_stories_birthday',
          code: '3.SC4',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_stories_birthday'],
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_stories_school',
          code: '3.SC3',
          titleEn: '🎤 Speak Challenge',
          titleTh: '🎤 Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_stories_school'],
        ),
        EverydayEnglishItem(
          id: 'catch_up_old_friend_easy',
          code: '3.M2',
          titleEn: 'Catch Up With an Old Friend',
          titleTh: '🏫 เจอเพื่อนเก่า',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'catch_up_old_friend_easy',
          unlockAfterLessonIds: ['ee_stories_school'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_bad_day',
          code: '3.7',
          titleEn: 'Bad Day',
          titleTh: 'วันที่แย่',
          estimatedMinutes: 4,
          relatedMissionId: 'explain_what_happened_easy',
        ),
        EverydayEnglishItem(
          id: 'whats_happen_ee_stories_bad_day',
          code: '3.WH',
          titleEn: "❓ What's happen?",
          titleTh: "❓ What's happen?",
          estimatedMinutes: 2,
          isWhatsHappen: true,
          unlockAfterLessonIds: ['ee_stories_bad_day'],
        ),
        EverydayEnglishItem(
          id: 'explain_what_happened_easy',
          code: '3.M3',
          titleEn: 'Explain What Happened',
          titleTh: '😩 อธิบายเรื่องที่เกิดขึ้น',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'explain_what_happened_easy',
          unlockAfterLessonIds: ['ee_stories_bad_day'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_first_time',
          code: '3.8',
          titleEn: 'First Time',
          titleTh: 'ครั้งแรก',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'word_choice_ee_stories_first_time',
          code: '3.WC2',
          titleEn: '🎤 Speak Challenge',
          titleTh: '🎤 Speak Challenge',
          estimatedMinutes: 2,
          isWordChoice: true,
          unlockAfterLessonIds: ['ee_stories_first_time'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_favorite',
          code: '3.9',
          titleEn: 'Favorite Memory',
          titleTh: 'ความทรงจำโปรด',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'story_builder_ee_stories_favorite',
          code: '3.SB3',
          titleEn: '🧩 Story Builder',
          titleTh: '🧩 Story Builder',
          estimatedMinutes: 2,
          isStoryBuilder: true,
          unlockAfterLessonIds: ['ee_stories_favorite'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_last_night',
          code: '3.10',
          titleEn: 'Last Night',
          titleTh: 'เมื่อคืน',
          estimatedMinutes: 6,
          relatedMissionId: 'what_were_you_doing_easy',
        ),
        EverydayEnglishItem(
          id: 'emoji_speak_ee_stories_3',
          code: '3.E3',
          titleEn: '😫 Emoji Speak',
          titleTh: '😫 Emoji Speak',
          estimatedMinutes: 1,
          isEmojiSpeak: true,
          unlockAfterLessonIds: [
            'ee_stories_bad_day',
            'ee_stories_first_time',
            'ee_stories_favorite',
            'ee_stories_last_night',
          ],
        ),
        EverydayEnglishItem(
          id: 'speak_challenge_ee_stories_last_night',
          code: '3.SC5',
          titleEn: '🗣️ Speak Challenge',
          titleTh: '🗣️ Speak Challenge',
          estimatedMinutes: 2,
          isSpeakChallenge: true,
          unlockAfterLessonIds: ['ee_stories_last_night'],
        ),
        EverydayEnglishItem(
          id: 'what_were_you_doing_easy',
          code: '3.M4',
          titleEn: 'What Were You Doing?',
          titleTh: '🌙 เมื่อคืนทำอะไรอยู่',
          estimatedMinutes: 8,
          isChallenge: true,
          simulationId: 'what_were_you_doing_easy',
          unlockAfterLessonIds: ['ee_stories_last_night'],
        ),
        EverydayEnglishItem(
          id: 'ee_stories_review',
          code: '3.R',
          titleEn: 'Lesson Summary',
          titleTh: 'สรุปบทเรียน',
          estimatedMinutes: 6,
          isChapterReview: true,
        ),
      ],
    ),
    EverydayEnglishChapter(
      id: 'future_plans',
      number: 4,
      emoji: '🚀',
      titleEn: 'Future Plans',
      titleTh: 'แผนในอนาคต',
      subtitleEn: 'Talk about plans, goals, and dreams.',
      subtitleTh: 'พูดถึงแผน เป้าหมาย และความฝัน',
      items: [
        EverydayEnglishItem(
          id: 'ee_future_1',
          code: '4.1',
          titleEn: 'This Weekend',
          titleTh: 'สุดสัปดาห์นี้',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'ee_future_2',
          code: '4.2',
          titleEn: 'Next Month',
          titleTh: 'เดือนหน้า',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'ee_future_3',
          code: '4.3',
          titleEn: 'Travel Plans',
          titleTh: 'แผนเที่ยว',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'ee_future_4',
          code: '4.4',
          titleEn: 'Career Goals',
          titleTh: 'เป้าหมายงาน',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'ee_future_5',
          code: '4.5',
          titleEn: 'Learning Goals',
          titleTh: 'เป้าหมายการเรียน',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'ee_future_6',
          code: '4.6',
          titleEn: 'Dreams',
          titleTh: 'ความฝัน',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'ee_future_challenge',
          code: '4.C',
          titleEn: 'Future Plans Challenge',
          titleTh: 'ท้าทาย: แผนในอนาคต',
          estimatedMinutes: 7,
          isChallenge: true,
        ),
      ],
    ),
    EverydayEnglishChapter(
      id: 'life_experiences',
      number: 5,
      emoji: '⭐',
      titleEn: 'Life Journey',
      titleTh: 'การเดินทางของชีวิต',
      isComingSoon: true,
      items: [
        EverydayEnglishItem(
          id: 'ee_life_1',
          code: '5.1',
          titleEn: 'First Time',
          titleTh: 'ครั้งแรก',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'ee_life_2',
          code: '5.2',
          titleEn: 'A Challenge',
          titleTh: 'ความท้าทาย',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'ee_life_3',
          code: '5.3',
          titleEn: 'A Win',
          titleTh: 'ชัยชนะ',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'ee_life_4',
          code: '5.4',
          titleEn: 'Something New',
          titleTh: 'สิ่งใหม่',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'ee_life_5',
          code: '5.5',
          titleEn: 'Advice',
          titleTh: 'คำแนะนำ',
          estimatedMinutes: 4,
        ),
        EverydayEnglishItem(
          id: 'ee_life_6',
          code: '5.6',
          titleEn: 'What I Learned',
          titleTh: 'สิ่งที่ฉันได้เรียนรู้',
          estimatedMinutes: 5,
        ),
        EverydayEnglishItem(
          id: 'ee_life_challenge',
          code: '5.C',
          titleEn: 'Life Journey Challenge',
          titleTh: 'ท้าทาย: การเดินทางของชีวิต',
          estimatedMinutes: 7,
          isChallenge: true,
        ),
      ],
    ),
  ];

  static EverydayEnglishChapter? chapterForLesson(String lessonId) {
    for (final chapter in chapters) {
      for (final item in chapter.items) {
        if (item.id == lessonId) return chapter;
      }
    }
    return null;
  }

  /// Collapsed chapter header art on the Adventure course card.
  static String? chapterHeaderBgAssetFor(String chapterId) {
    switch (chapterId) {
      case 'about_me':
        return 'assets/images/learn/first_steps_header_bg.webp';
      case 'everyday_life':
        return 'assets/images/learn/city_explorer_header_bg.webp';
      case 'stories':
        return 'assets/images/learn/story_time_header_bg.webp';
      case 'future_plans':
        return 'assets/images/learn/future_plans_header_bg.webp';
      default:
        return null;
    }
  }

  static String? chapterHeaderBgAssetForLesson(String lessonId) {
    final chapter = chapterForLesson(lessonId);
    if (chapter == null) return null;
    return chapterHeaderBgAssetFor(chapter.id);
  }

  /// Chat scene hero background for an entire Adventure chapter.
  static String? chapterSceneHeroBgAssetFor(String chapterId) {
    switch (chapterId) {
      case 'stories':
        return 'assets/images/learn/story_time_hero_bg.webp';
      case 'future_plans':
        return 'assets/images/learn/future_plans_hero_bg.webp';
      default:
        return null;
    }
  }

  static String? chapterSceneHeroBgAssetForLesson(String lessonId) {
    final chapter = chapterForLesson(lessonId);
    if (chapter == null) return null;
    return chapterSceneHeroBgAssetFor(chapter.id);
  }

  static EverydayEnglishItem? itemById(String lessonId) {
    for (final chapter in chapters) {
      for (final item in chapter.items) {
        if (item.id == lessonId) return item;
      }
    }
    return null;
  }

  /// A chapter unlocks only after the previous world is fully completed
  /// (all progress lessons). Coming-soon worlds stay locked.
  static bool isChapterUnlocked(
    EverydayEnglishChapter chapter, {
    LessonProgress? progress,
    bool forceUnlock = false,
  }) {
    if (forceUnlock) return true;
    if (chapter.isComingSoon) return false;
    final index = chapters.indexWhere((c) => c.id == chapter.id);
    if (index < 0) return false;
    if (index == 0) {
      return chapter.items.any((item) => item.isPlayable);
    }
    return chapters[index - 1].isFullyCompleted(progress);
  }

  /// Previous world in course order, if any.
  static EverydayEnglishChapter? previousChapter(
    EverydayEnglishChapter chapter,
  ) {
    final index = chapters.indexWhere((c) => c.id == chapter.id);
    if (index <= 0) return null;
    return chapters[index - 1];
  }

  static int completedCount(LessonProgress? progress) => chapters.fold(
      0, (sum, chapter) => sum + chapter.completedCount(progress));

  static double progressFraction(LessonProgress? progress) {
    if (totalCount == 0) return 0;
    return completedCount(progress) / totalCount;
  }

  /// Node status: completed / in-progress (current or next) / not started / locked.
  /// Chapter review unlocks after all lessons; challenge missions after review.
  static EverydayEnglishItemStatus itemStatus(
    EverydayEnglishItem item, {
    LessonProgress? progress,
    Set<String> emojiSpeakCompleted = const {},
    Set<String> speakChallengeCompleted = const {},
    Set<String> wordChoiceCompleted = const {},
    Set<String> storyBuilderCompleted = const {},
    Set<String> whatsHappenCompleted = const {},
    bool forceUnlock = false,
  }) {
    if (item.isComingSoon) {
      return EverydayEnglishItemStatus.locked;
    }

    final parentChapter = chapterForLesson(item.id);
    if (parentChapter != null &&
        !isChapterUnlocked(
          parentChapter,
          progress: progress,
          forceUnlock: forceUnlock,
        )) {
      return EverydayEnglishItemStatus.locked;
    }

    if (parentChapter != null && parentChapter.isComingSoon && !forceUnlock) {
      return EverydayEnglishItemStatus.locked;
    }

    if (item.isEmojiSpeak) {
      if (emojiSpeakCompleted.contains(item.id)) {
        return EverydayEnglishItemStatus.completed;
      }
      final chapter = chapterForLesson(item.id);
      if (chapter != null &&
          !chapter.isItemUnlocked(
            item,
            progress: progress,
            forceUnlock: forceUnlock,
          )) {
        return EverydayEnglishItemStatus.locked;
      }
      return EverydayEnglishItemStatus.notStarted;
    }

    if (item.isSpeakChallenge) {
      if (speakChallengeCompleted.contains(item.id)) {
        return EverydayEnglishItemStatus.completed;
      }
      final chapter = chapterForLesson(item.id);
      if (chapter != null &&
          !chapter.isItemUnlocked(
            item,
            progress: progress,
            forceUnlock: forceUnlock,
          )) {
        return EverydayEnglishItemStatus.locked;
      }
      return EverydayEnglishItemStatus.notStarted;
    }

    if (item.isWordChoice) {
      if (wordChoiceCompleted.contains(item.id)) {
        return EverydayEnglishItemStatus.completed;
      }
      final chapter = chapterForLesson(item.id);
      if (chapter != null &&
          !chapter.isItemUnlocked(
            item,
            progress: progress,
            forceUnlock: forceUnlock,
          )) {
        return EverydayEnglishItemStatus.locked;
      }
      return EverydayEnglishItemStatus.notStarted;
    }

    if (item.isStoryBuilder) {
      if (storyBuilderCompleted.contains(item.id)) {
        return EverydayEnglishItemStatus.completed;
      }
      final chapter = chapterForLesson(item.id);
      if (chapter != null &&
          !chapter.isItemUnlocked(
            item,
            progress: progress,
            forceUnlock: forceUnlock,
          )) {
        return EverydayEnglishItemStatus.locked;
      }
      return EverydayEnglishItemStatus.notStarted;
    }

    if (item.isWhatsHappen) {
      if (whatsHappenCompleted.contains(item.id)) {
        return EverydayEnglishItemStatus.completed;
      }
      final chapter = chapterForLesson(item.id);
      if (chapter != null &&
          !chapter.isItemUnlocked(
            item,
            progress: progress,
            forceUnlock: forceUnlock,
          )) {
        return EverydayEnglishItemStatus.locked;
      }
      return EverydayEnglishItemStatus.notStarted;
    }

    final progressStatus = progress?.itemFor(item.id)?.status;
    if (progressStatus == LessonProgressStatus.completed) {
      return EverydayEnglishItemStatus.completed;
    }
    if (!item.isPlayable) return EverydayEnglishItemStatus.locked;

    final chapter = chapterForLesson(item.id);
    if (chapter != null &&
        !chapter.isItemUnlocked(
          item,
          progress: progress,
          forceUnlock: forceUnlock,
        )) {
      return EverydayEnglishItemStatus.locked;
    }

    final nextId = nextPlayableLessonId(progress);
    if (nextId != null && item.id == nextId) {
      return EverydayEnglishItemStatus.inProgress;
    }
    if (progressStatus == LessonProgressStatus.inProgress) {
      return EverydayEnglishItemStatus.inProgress;
    }
    return EverydayEnglishItemStatus.notStarted;
  }

  /// Next voice lesson after [itemId] in course order (skips mini-games / missions).
  static EverydayEnglishItem? nextLessonAfter(String itemId) {
    final flat = <EverydayEnglishItem>[
      for (final chapter in chapters) ...chapter.items,
    ];
    final index = flat.indexWhere((item) => item.id == itemId);
    if (index < 0) return null;
    for (var i = index + 1; i < flat.length; i++) {
      final item = flat[i];
      if (item.isMiniGame || item.isChallengeMission) continue;
      if (item.isPlayable) return item;
    }
    return null;
  }

  /// Next playable row on the chapter path (includes Emoji Speak / mini-games / missions).
  static EverydayEnglishItem? nextPathItemAfter(String itemId) {
    final flat = <EverydayEnglishItem>[
      for (final chapter in chapters) ...chapter.items,
    ];
    final index = flat.indexWhere((item) => item.id == itemId);
    if (index < 0) return null;
    for (var i = index + 1; i < flat.length; i++) {
      final item = flat[i];
      if (!item.isPlayable) continue;
      return item;
    }
    return null;
  }

  /// Route for a path row (lesson chat, emoji speak, mission, …).
  static String routeForItem(EverydayEnglishItem item) {
    if (item.isEmojiSpeak) return '/learn/emoji-speak/${item.id}/intro';
    if (item.isSpeakChallenge) return '/learn/speak-challenge/${item.id}';
    if (item.isWordChoice) return '/learn/word-choice/${item.id}';
    if (item.isStoryBuilder) return '/learn/story-builder/${item.id}';
    if (item.isWhatsHappen) return '/learn/whats-happen/${item.id}';
    final simulationId = item.simulationId;
    if (simulationId != null) return '/mission/$simulationId';
    return '/learn/lesson/${item.id}';
  }

  /// Resume the last studied Everyday English lesson when still incomplete;
  /// otherwise the first incomplete playable lesson in catalog order.
  static String? nextPlayableLessonId(LessonProgress? progress) {
    if (progress == null) {
      for (final chapter in chapters) {
        if (!isChapterUnlocked(chapter, progress: null)) continue;
        for (final item in chapter.items) {
          if (item.isChallengeMission || item.isMiniGame || !item.isPlayable) {
            continue;
          }
          if (!chapter.isItemUnlocked(item, progress: null)) continue;
          return item.id;
        }
      }
      return null;
    }
    final orderedIds = [
      for (final chapter in chapters)
        for (final item in chapter.items) item.id,
    ];
    return progress.resumeOrFirstIncomplete(
      orderedIds,
      isEligible: (id) {
        final item = itemById(id);
        if (item == null ||
            item.isChallengeMission ||
            item.isMiniGame ||
            !item.isPlayable) {
          return false;
        }
        final chapter = chapterForLesson(id);
        if (chapter == null) return false;
        if (!isChapterUnlocked(chapter, progress: progress)) return false;
        return chapter.isItemUnlocked(item, progress: progress);
      },
    );
  }
}
