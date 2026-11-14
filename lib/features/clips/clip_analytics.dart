import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics_service.dart';
import '../../core/providers/app_providers.dart';
import 'domain/clip_models.dart';

/// Videos (clips) feature events. Names ≤ 40 chars, params snake_case
/// (Firebase Analytics limits: ≤ 25 params, string values ≤ 100 chars).
abstract final class ClipEvents {
  // Videos tab
  static const tabViewed = 'clips_tab_viewed';
  static const searchOpened = 'clips_search_opened';
  static const searchUsed = 'clips_search_used';
  static const levelFilter = 'clips_level_filter';
  static const cardClicked = 'clip_card_clicked';
  static const modeChosen = 'clip_mode_chosen';
  static const modeSheetDismissed = 'clip_mode_sheet_dismissed';

  // Player
  static const opened = 'clip_opened';
  static const modeSwitched = 'clip_mode_switched';
  static const closed = 'clip_closed';
  static const settingChanged = 'clip_setting_changed';
  static const lineTapped = 'clip_line_tapped';
  static const replayed = 'clip_line_replayed';

  // Dictation
  static const dictationAnswered = 'clip_dictation_answered';
  static const dictationHint = 'clip_dictation_hint';
  static const dictationSkipped = 'clip_dictation_skipped';

  // Shadowing
  static const shadowingAnswered = 'clip_shadowing_answered';
  static const shadowingFailed = 'clip_shadowing_stt_failed';
  static const shadowingSkipped = 'clip_shadowing_skipped';

  // Completion
  static const modeCompleted = 'clip_mode_completed';
  static const summaryNext = 'clip_summary_next_clicked';
  static const summaryClosed = 'clip_summary_closed';

  // Word meanings
  static const wordTapped = 'clip_word_tapped';
  static const wordMeaningShown = 'clip_word_meaning_shown';
  static const wordMeaningFailed = 'clip_word_meaning_failed';
  static const wordListened = 'clip_word_listened';

  // Practice lock
  static const lockChecked = 'clip_lock_checked';
  static const lockViewed = 'clip_lock_viewed';
  static const unlockClicked = 'clip_unlock_clicked';
  static const unlocked = 'clip_unlocked';
  static const unlockFailed = 'clip_unlock_failed';
  static const upgradeClicked = 'clip_upgrade_clicked';
}

/// Shared params for one clip.
Map<String, Object?> clipParams(ClipCard clip) => {
      'clip_id': clip.id,
      'level': clip.level,
      'category': clip.category,
      'source': clip.source,
      'duration_sec': clip.durationSec,
      'sentence_count': clip.sentenceCount,
    };

/// Fire-and-forget log (analytics must never break practice).
void logClipEvent(
  WidgetRef ref,
  String event, [
  Map<String, Object?> params = const {},
]) {
  try {
    logClipEventWith(ref.read(analyticsServiceProvider), event, params);
  } catch (_) {}
}

/// Same, with a service captured earlier (e.g. for dispose()).
void logClipEventWith(
  AnalyticsService analytics,
  String event, [
  Map<String, Object?> params = const {},
]) {
  try {
    final clean = <String, Object?>{
      for (final e in params.entries)
        if (e.value != null)
          e.key: e.value is bool
              ? ((e.value as bool) ? 1 : 0) // Firebase has no bool params
              : (e.value is String && (e.value as String).length > 100)
                  ? (e.value as String).substring(0, 100)
                  : e.value,
    };
    unawaited(analytics.log(event, clean));
  } catch (_) {}
}
