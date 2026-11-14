import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:banana_english/core/constants/app_constants.dart';
import 'package:banana_english/features/settings/domain/rate_app.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('shouldShowFeedbackPrompt', () {
    test('never shows when permanently disabled', () async {
      await prefs.setBool(AppConstants.feedbackPromptDisabledKey, true);
      expect(
        shouldShowFeedbackPrompt(prefs: prefs, contentId: 'greetings'),
        isFalse,
      );
      expect(
        shouldShowFeedbackPrompt(
          prefs: prefs,
          contentId: 'numbers',
          random: Random(1),
        ),
        isFalse,
      );
    });

    test('always shows chapter openers (N.1) when not disabled', () {
      expect(
        shouldShowFeedbackPrompt(prefs: prefs, contentId: 'greetings'),
        isTrue,
      );
      expect(
        shouldShowFeedbackPrompt(prefs: prefs, contentId: 'new_words_praise'),
        isTrue,
      );
      expect(
        shouldShowFeedbackPrompt(prefs: prefs, contentId: 'a2_c01n01'),
        isTrue,
      );
      expect(
        shouldShowFeedbackPrompt(prefs: prefs, contentId: 'v7_u02n06'),
        isTrue,
      );
    });

    test('other content uses 10% roll', () {
      expect(
        shouldShowFeedbackPrompt(
          prefs: prefs,
          contentId: 'numbers',
          random: _FixedRandom(0.09),
        ),
        isTrue,
      );
      expect(
        shouldShowFeedbackPrompt(
          prefs: prefs,
          contentId: 'numbers',
          random: _FixedRandom(0.10),
        ),
        isFalse,
      );
    });
  });

  group('feedbackPromptOrResultLocation', () {
    test('returns result path when disabled', () async {
      await prefs.setBool(AppConstants.feedbackPromptDisabledKey, true);
      expect(
        feedbackPromptOrResultLocation(
          prefs: prefs,
          contentId: 'greetings',
          resultPath: '/lesson-result/greetings',
        ),
        '/lesson-result/greetings',
      );
    });

    test('returns rating URI for greetings', () {
      final location = feedbackPromptOrResultLocation(
        prefs: prefs,
        contentId: 'greetings',
        resultPath: '/lesson-result/greetings',
        sessionId: 'sess-1',
      );
      expect(location, contains('/lesson-rating'));
      expect(location, contains('lessonId=greetings'));
      expect(location, contains('next='));
      expect(location, contains('sessionId=sess-1'));
    });
  });

  test('dont-ask-again does not set rate_app_prompted', () async {
    await markFeedbackPromptDisabled(prefs);
    expect(isFeedbackPromptDisabled(prefs), isTrue);
    expect(hasAskedRateApp(prefs), isFalse);
  });

  test('first lesson rating visit is unmarked until shown', () async {
    expect(hasShownLessonRating(prefs), isFalse);
    await markLessonRatingShown(prefs);
    expect(hasShownLessonRating(prefs), isTrue);
  });
}

class _FixedRandom implements Random {
  _FixedRandom(this.value);

  final double value;

  @override
  double nextDouble() => value;

  @override
  bool nextBool() => value < 0.5;

  @override
  int nextInt(int max) => 0;
}
