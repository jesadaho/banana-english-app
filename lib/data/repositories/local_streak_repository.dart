import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/repositories/repositories.dart';

class LocalStreakRepository implements StreakRepository {
  LocalStreakRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<int> getStreak() async {
    return _prefs.getInt(AppConstants.streakPrefsKey) ?? 3;
  }

  @override
  Future<int> incrementStreak() async {
    final today = DateTime.now();
    final todayKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final lastDate = _prefs.getString(AppConstants.lastSessionDateKey);
    var streak = _prefs.getInt(AppConstants.streakPrefsKey) ?? 0;

    if (lastDate == todayKey) {
      return streak;
    }

    if (lastDate != null) {
      final last = DateTime.parse(lastDate);
      final difference = today.difference(last).inDays;
      if (difference == 1) {
        streak += 1;
      } else if (difference > 1) {
        streak = 1;
      }
    } else {
      streak = 1;
    }

    await _prefs.setInt(AppConstants.streakPrefsKey, streak);
    await _prefs.setString(AppConstants.lastSessionDateKey, todayKey);
    return streak;
  }
}
