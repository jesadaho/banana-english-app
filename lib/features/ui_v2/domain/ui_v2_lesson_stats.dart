import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/entities.dart';

class UiV2LessonStats {
  const UiV2LessonStats({
    required this.lessonId,
    required this.spokenTurns,
    required this.elapsedSec,
    this.accuracyPercent,
  });

  final String lessonId;
  final int spokenTurns;
  final int elapsedSec;
  final int? accuracyPercent;
}

final uiV2LessonStatsProvider = StateProvider<UiV2LessonStats?>((ref) => null);

bool isUiV2SpokenTurn(ChatTurn turn) {
  if (turn.speaker != ChatSpeaker.user) return false;
  final text = turn.textEn.trim();
  if (text.isEmpty) return false;
  if (text.startsWith('[') && text.endsWith(']')) return false;
  return true;
}

int? uiV2AccuracyFromTiers(Iterable<String> tiers) {
  final scored = tiers
      .map((tier) => switch (tier) {
            'correct' => 100,
            'close' => 80,
            'incorrect' => 45,
            _ => null,
          })
      .whereType<int>()
      .toList();
  if (scored.isEmpty) return null;
  final sum = scored.fold<int>(0, (total, score) => total + score);
  return (sum / scored.length).round().clamp(0, 100);
}

UiV2LessonStats captureUiV2LessonStats({
  required String lessonId,
  required List<ChatTurn> history,
  required int elapsedSec,
  int spokenFallback = 0,
  List<String> assessmentTiers = const [],
}) {
  final spoken = history.where(isUiV2SpokenTurn);
  final scored = spoken.where((turn) => turn.feedback != null).toList();
  int? accuracy;
  if (scored.isNotEmpty) {
    var sum = 0;
    for (final turn in scored) {
      sum += switch (turn.feedback!.status) {
        TurnFeedbackStatus.great => 100,
        TurnFeedbackStatus.good => 80,
        TurnFeedbackStatus.needsImprovement => 45,
      };
    }
    accuracy = (sum / scored.length).round().clamp(0, 100);
  }
  accuracy ??= uiV2AccuracyFromTiers(assessmentTiers);
  final spokenTurns = spoken.isNotEmpty ? spoken.length : spokenFallback;
  return UiV2LessonStats(
    lessonId: lessonId,
    spokenTurns: spokenTurns < 0 ? 0 : spokenTurns,
    elapsedSec: elapsedSec < 0 ? 0 : elapsedSec,
    accuracyPercent: accuracy,
  );
}

enum UiV2CelebrationLevel { normal, great, perfect, milestone }

/// Chapter-end celebration (a later phase). Off: last lessons celebrate by score.
const uiV2ChapterEndFilmEnabled = false;

UiV2CelebrationLevel uiV2CelebrationLevel({
  required bool chapterLessonMilestone,
  required int? accuracyPercent,
}) {
  // The chapter-end film waits for a later phase; the moon plays as one
  // of the Perfect films for now.
  if (uiV2ChapterEndFilmEnabled && chapterLessonMilestone) {
    return UiV2CelebrationLevel.milestone;
  }
  if (accuracyPercent != null && accuracyPercent >= 100) {
    return UiV2CelebrationLevel.perfect;
  }
  if (accuracyPercent != null && accuracyPercent >= 80) {
    return UiV2CelebrationLevel.great;
  }
  return UiV2CelebrationLevel.normal;
}

/// Game celebration uses the same score cutoffs as a lesson.
UiV2CelebrationLevel uiV2GameCelebrationLevel({
  required int correct,
  required int total,
}) {
  if (total <= 0) return UiV2CelebrationLevel.normal;
  final accuracy = ((correct / total) * 100).round().clamp(0, 100);
  return uiV2CelebrationLevel(
    chapterLessonMilestone: false,
    accuracyPercent: accuracy,
  );
}

String formatUiV2Elapsed(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final minutes = safe ~/ 60;
  final rest = safe % 60;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}
