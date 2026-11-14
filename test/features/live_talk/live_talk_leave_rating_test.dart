import 'package:banana_english/features/live_talk/domain/live_talk_leave_rating.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 11, 4, 14, 30);

  test('skips rating before 3 minutes', () {
    expect(
      shouldAskLiveTalkLeaveRating(
        listened: const Duration(minutes: 2, seconds: 59),
        now: now,
        askedToday: false,
        sample: 0.0,
      ),
      isFalse,
    );
  });

  test('skips rating when this user was already asked today', () {
    expect(
      shouldAskLiveTalkLeaveRating(
        listened: const Duration(minutes: 10),
        now: now,
        askedToday: true,
        sample: 0.0,
      ),
      isFalse,
    );
  });

  test('keeps 30 percent of eligible exits', () {
    expect(
      shouldAskLiveTalkLeaveRating(
        listened: const Duration(minutes: 3),
        now: now,
        askedToday: false,
        sample: 0.29,
      ),
      isTrue,
    );
    expect(
      shouldAskLiveTalkLeaveRating(
        listened: const Duration(minutes: 3),
        now: now,
        askedToday: false,
        sample: 0.3,
      ),
      isFalse,
    );
  });

  test('marks at most one ask per local day', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(wasAskedLiveTalkRatingToday(prefs, now), isFalse);
    await markLiveTalkRatingAsked(prefs, now);
    expect(wasAskedLiveTalkRatingToday(prefs, now), isTrue);
    expect(
      wasAskedLiveTalkRatingToday(prefs, DateTime(2026, 11, 5, 1)),
      isFalse,
    );
  });
}
