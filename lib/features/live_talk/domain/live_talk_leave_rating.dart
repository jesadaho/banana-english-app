import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Listen this long before we may ask how the conversation went.
const liveTalkRatingMinListen = Duration(minutes: 3);

/// Share of eligible exits that show thumbs.
const liveTalkRatingSampleRate = 0.3;

const liveTalkRatingAskedDateKey = 'live_talk_rating_asked_date';

String liveTalkLocalDateKey(DateTime now) {
  final y = now.year.toString().padLeft(4, '0');
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

bool wasAskedLiveTalkRatingToday(SharedPreferences prefs, DateTime now) {
  return prefs.getString(liveTalkRatingAskedDateKey) ==
      liveTalkLocalDateKey(now);
}

Future<void> markLiveTalkRatingAsked(
  SharedPreferences prefs,
  DateTime now,
) {
  return prefs.setString(
    liveTalkRatingAskedDateKey,
    liveTalkLocalDateKey(now),
  );
}

/// Leave confirmation always shows. Rating is 30% of exits after 3 minutes,
/// at most once per local day.
bool shouldAskLiveTalkLeaveRating({
  required Duration listened,
  required DateTime now,
  required bool askedToday,
  double? sample,
}) {
  if (listened < liveTalkRatingMinListen) return false;
  if (askedToday) return false;
  final roll = sample ?? Random().nextDouble();
  return roll >= 0 && roll < liveTalkRatingSampleRate;
}
