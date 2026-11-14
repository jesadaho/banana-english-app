import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';

/// Persisted expand/collapse for Learn course cards + nested chapter cards.
@immutable
class LearnCardExpansionSnapshot {
  const LearnCardExpansionSnapshot({
    required this.courseExpanded,
    required this.expandedChapters,
  });

  final Map<String, bool> courseExpanded;
  final Map<String, Set<String>> expandedChapters;

  static const courseBasics = 'basics';
  static const courseEverydayEnglish = 'everyday_english';
  static const coursePronunciation = 'pronunciation';

  static LearnCardExpansionSnapshot defaults() =>
      const LearnCardExpansionSnapshot(
        courseExpanded: {
          courseBasics: true,
          courseEverydayEnglish: true,
          coursePronunciation: true,
        },
        expandedChapters: {
          courseBasics: {'first_contact'},
          courseEverydayEnglish: {'about_me'},
          coursePronunciation: {'unlock_sound_code'},
        },
      );

  bool isCourseExpanded(String courseId) => courseExpanded[courseId] ?? true;

  Set<String> chaptersFor(String courseId) =>
      expandedChapters[courseId] ?? const <String>{};

  LearnCardExpansionSnapshot copyWithCourse({
    required String courseId,
    required bool expanded,
  }) {
    return LearnCardExpansionSnapshot(
      courseExpanded: {...courseExpanded, courseId: expanded},
      expandedChapters: {
        for (final entry in expandedChapters.entries)
          entry.key: Set<String>.from(entry.value),
      },
    );
  }

  LearnCardExpansionSnapshot copyWithChapters({
    required String courseId,
    required Set<String> chapters,
  }) {
    return LearnCardExpansionSnapshot(
      courseExpanded: Map<String, bool>.from(courseExpanded),
      expandedChapters: {
        for (final entry in expandedChapters.entries)
          entry.key: Set<String>.from(entry.value),
        courseId: Set<String>.from(chapters),
      },
    );
  }

  Map<String, dynamic> toJson() => {
        'courseExpanded': courseExpanded,
        'expandedChapters': {
          for (final entry in expandedChapters.entries)
            entry.key: entry.value.toList()..sort(),
        },
      };

  factory LearnCardExpansionSnapshot.fromJson(Map<String, dynamic> json) {
    final defaults = LearnCardExpansionSnapshot.defaults();
    final courseRaw = json['courseExpanded'];
    final chaptersRaw = json['expandedChapters'];

    final courseExpanded = <String, bool>{
      ...defaults.courseExpanded,
    };
    if (courseRaw is Map) {
      for (final entry in courseRaw.entries) {
        final value = entry.value;
        if (value is bool) {
          courseExpanded[entry.key.toString()] = value;
        }
      }
    }

    final expandedChapters = <String, Set<String>>{
      for (final entry in defaults.expandedChapters.entries)
        entry.key: Set<String>.from(entry.value),
    };
    if (chaptersRaw is Map) {
      for (final entry in chaptersRaw.entries) {
        final value = entry.value;
        if (value is List) {
          expandedChapters[entry.key.toString()] = {
            for (final item in value) item.toString(),
          };
        }
      }
    }

    return LearnCardExpansionSnapshot(
      courseExpanded: courseExpanded,
      expandedChapters: expandedChapters,
    );
  }
}

class LearnCardExpansionNotifier
    extends StateNotifier<LearnCardExpansionSnapshot> {
  LearnCardExpansionNotifier(this._prefs, LearnCardExpansionSnapshot initial)
      : super(initial);

  final SharedPreferences _prefs;

  /// Per app session: courseId → resume chapterId we already auto-expanded.
  /// Lets the user collapse after open without being forced open again until
  /// the resume chapter changes (or the app restarts).
  final Map<String, String> _sessionAutoExpandedResumeChapter = {};

  void toggleCourse(String courseId) {
    final next = !state.isCourseExpanded(courseId);
    state = state.copyWithCourse(courseId: courseId, expanded: next);
    unawaited(_persist());
  }

  void toggleChapter(String courseId, String chapterId) {
    final current = Set<String>.from(state.chaptersFor(courseId));
    if (current.contains(chapterId)) {
      current.remove(chapterId);
    } else {
      current.add(chapterId);
    }
    state = state.copyWithChapters(courseId: courseId, chapters: current);
    unawaited(_persist());
  }

  /// Expand chapters that should start open (e.g. in-progress). No-op if already expanded.
  void ensureChaptersExpanded(String courseId, Iterable<String> chapterIds) {
    final needed = chapterIds.toSet();
    if (needed.isEmpty) return;
    final current = state.chaptersFor(courseId);
    if (needed.every(current.contains)) return;
    state = state.copyWithChapters(
      courseId: courseId,
      chapters: {...current, ...needed},
    );
    unawaited(_persist());
  }

  /// On app open (once per resume chapter per session): expand the chapter
  /// that contains the resume / continue lesson. User can still collapse.
  void ensureResumeChapterExpandedOnce(String courseId, String? chapterId) {
    if (chapterId == null || chapterId.isEmpty) return;
    if (_sessionAutoExpandedResumeChapter[courseId] == chapterId) return;
    _sessionAutoExpandedResumeChapter[courseId] = chapterId;
    ensureChaptersExpanded(courseId, [chapterId]);
  }

  Future<void> _persist() async {
    final ok = await _prefs.setString(
      AppConstants.learnCardExpansionKey,
      jsonEncode(state.toJson()),
    );
    if (!ok && kDebugMode) {
      debugPrint('Failed to persist ${AppConstants.learnCardExpansionKey}');
    }
  }
}

LearnCardExpansionSnapshot _readLearnCardExpansion(SharedPreferences prefs) {
  final raw = prefs.getString(AppConstants.learnCardExpansionKey);
  if (raw == null || raw.isEmpty) {
    return LearnCardExpansionSnapshot.defaults();
  }
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return LearnCardExpansionSnapshot.fromJson(decoded);
    }
    if (decoded is Map) {
      return LearnCardExpansionSnapshot.fromJson(
        Map<String, dynamic>.from(decoded),
      );
    }
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Failed to parse learn card expansion: $e');
    }
  }
  return LearnCardExpansionSnapshot.defaults();
}

final learnCardExpansionProvider = StateNotifierProvider<
    LearnCardExpansionNotifier, LearnCardExpansionSnapshot>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LearnCardExpansionNotifier(prefs, _readLearnCardExpansion(prefs));
});
