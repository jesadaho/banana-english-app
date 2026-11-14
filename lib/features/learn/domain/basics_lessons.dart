import 'package:flutter/material.dart';

import '../../../domain/entities/entities.dart';

enum BasicsLessonStatus { completed, inProgress, available, locked }

class BasicsLesson {
  const BasicsLesson({
    required this.number,
    required this.id,
    required this.title,
    required this.emoji,
    required this.estimatedMinutes,
    required this.status,
    this.iconAsset,
  });

  final int number;
  final String id;
  final String title;
  final String emoji;
  final String? iconAsset;
  final int estimatedMinutes;
  final BasicsLessonStatus status;

  BasicsLesson copyWith({BasicsLessonStatus? status}) {
    return BasicsLesson(
      number: number,
      id: id,
      title: title,
      emoji: emoji,
      estimatedMinutes: estimatedMinutes,
      status: status ?? this.status,
      iconAsset: iconAsset,
    );
  }

  /// Lesson card background (currently same soft screen color for all).
  Color get cardColor {
    if (status == BasicsLessonStatus.completed) {
      return BasicsLessons.completedCardColor;
    }
    final row = (number - 1) ~/ 3;
    return BasicsLessons.rowColors[row % BasicsLessons.rowColors.length];
  }
}

abstract final class BasicsLessons {
  static const totalCount = 16;
  static const progressColor = Color(0xFFF7930E);
  static const completedCardColor = Color(0xFFE8F5E9);

  /// Row colors for a 3-column grid (row 0..3).
  static const rowColors = [
    Color(0xFFFFFBF5), // soft cream / white
  ];

  static const _catalog = [
    BasicsLesson(
      number: 1,
      id: 'greetings',
      title: 'Greetings',
      emoji: '👋',
      iconAsset: 'assets/images/learn/lessons/greetings.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 2,
      id: 'introductions',
      title: 'Introductions',
      emoji: '🙋',
      iconAsset: 'assets/images/learn/lessons/introductions.webp',
      estimatedMinutes: 3,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 3,
      id: 'yes_no_maybe',
      title: 'Yes, No & Basics',
      emoji: '✅',
      iconAsset: 'assets/images/learn/lessons/yes_no_maybe.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 4,
      id: 'polite_expressions',
      title: 'Polite Expressions',
      emoji: '🙏',
      iconAsset: 'assets/images/learn/lessons/polite_expressions.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 5,
      id: 'meet_people',
      title: 'Talking About Yourself',
      emoji: '👤',
      iconAsset: 'assets/images/learn/lessons/meet_people.webp',
      estimatedMinutes: 4,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 6,
      id: 'talk_about_groups',
      title: 'Talking About People & Things',
      emoji: '👥',
      iconAsset: 'assets/images/learn/lessons/talk_about_groups.webp',
      estimatedMinutes: 4,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 7,
      id: 'ee_about_me_family',
      title: 'Family',
      emoji: '🏡',
      iconAsset: 'assets/images/learn/lessons/family.webp',
      estimatedMinutes: 4,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 8,
      id: 'numbers',
      title: 'Numbers',
      emoji: '🔢',
      iconAsset: 'assets/images/learn/lessons/numbers.webp',
      estimatedMinutes: 4,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 9,
      id: 'telling_time',
      title: 'Time',
      emoji: '🕒',
      iconAsset: 'assets/images/learn/lessons/telling_time.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 10,
      id: 'everyday_numbers',
      title: 'More Numbers',
      emoji: '💯',
      iconAsset: 'assets/images/learn/lessons/numbers.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 11,
      id: 'money_prices',
      title: 'Money & Prices',
      emoji: '💰',
      iconAsset: 'assets/images/learn/lessons/money_prices.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 12,
      id: 'likes_dislikes',
      title: 'Likes & Dislikes',
      emoji: '❤️',
      iconAsset: 'assets/images/learn/lessons/likes_dislikes.webp',
      estimatedMinutes: 4,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 13,
      id: 'wants_needs',
      title: 'Wants & Needs',
      emoji: '🎯',
      iconAsset: 'assets/images/learn/lessons/wants_needs.webp',
      estimatedMinutes: 4,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 14,
      id: 'can_cant',
      title: "Can & Can't",
      emoji: '💪',
      iconAsset: 'assets/images/learn/lessons/can_cant.webp',
      estimatedMinutes: 4,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 15,
      id: 'asking_for_help',
      title: 'Asking for Help',
      emoji: '🆘',
      iconAsset: 'assets/images/learn/lessons/asking_for_help.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
    BasicsLesson(
      number: 16,
      id: 'asking_questions',
      title: 'Simple Questions',
      emoji: '❓',
      iconAsset: 'assets/images/learn/lessons/asking_questions.webp',
      estimatedMinutes: 5,
      status: BasicsLessonStatus.available,
    ),
  ];

  static List<BasicsLesson> get lessons => _catalog;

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

    return _catalog
        .map(
          (lesson) => lesson.copyWith(
            status: _mapStatus(statusById[lesson.id]),
          ),
        )
        .toList();
  }

  static BasicsLesson? currentLesson(LessonProgress progress) {
    final orderedIds = [for (final lesson in _catalog) lesson.id];
    final resumeId = progress.resumeOrFirstIncomplete(
      orderedIds,
      isEligible: (_) => true,
    );
    if (resumeId != null) {
      return byId(resumeId, progress: progress);
    }
    return null;
  }

  static BasicsLesson? byId(
    String id, {
    LessonProgress? progress,
  }) {
    final source = progress == null ? _catalog : withProgress(progress);
    for (final lesson in source) {
      if (lesson.id == id) return lesson;
    }
    return null;
  }

  /// Next lesson in catalog order, or null if [id] is last / unknown.
  static BasicsLesson? nextAfter(
    String id, {
    LessonProgress? progress,
  }) {
    final source = progress == null ? _catalog : withProgress(progress);
    final index = source.indexWhere((lesson) => lesson.id == id);
    if (index < 0 || index >= source.length - 1) return null;
    return source[index + 1];
  }

  static Set<String> get lessonIds => {for (final l in _catalog) l.id};

  static int completedCount(LessonProgress? progress) {
    if (progress == null) return 0;
    return progress.lessons
        .where(
          (lesson) =>
              lessonIds.contains(lesson.lessonId) &&
              lesson.status == LessonProgressStatus.completed,
        )
        .length;
  }

  static double progressFraction(LessonProgress? progress) {
    if (totalCount == 0) return 0;
    return completedCount(progress) / totalCount;
  }
}
