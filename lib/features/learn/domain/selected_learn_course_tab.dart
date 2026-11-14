import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/app_providers.dart';

/// Course ids shown in the Learn tab bar.
const learnCourseTabIds = [
  'basics',
  'everyday_english',
  'business_english',
];

/// Selected Learn course tab id — one of [learnCourseTabIds].
class SelectedLearnCourseTabNotifier extends StateNotifier<String> {
  SelectedLearnCourseTabNotifier(this._prefs)
      : super(_read(_prefs) ?? learnCourseTabIds.first);

  final SharedPreferences _prefs;

  static String? _read(SharedPreferences prefs) {
    final raw = prefs.getString(AppConstants.selectedLearnCourseTabKey);
    if (raw == null) return null;
    return learnCourseTabIds.contains(raw) ? raw : null;
  }

  Future<void> select(String courseId) async {
    if (state == courseId) return;
    if (!learnCourseTabIds.contains(courseId)) return;
    state = courseId;
    await _prefs.setString(AppConstants.selectedLearnCourseTabKey, courseId);
  }
}

final selectedLearnCourseTabProvider =
    StateNotifierProvider<SelectedLearnCourseTabNotifier, String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SelectedLearnCourseTabNotifier(prefs);
});
