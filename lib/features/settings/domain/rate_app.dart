import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_constants.dart';
import 'chapter_opening_content_ids.dart';

/// Result-screen `extra` stashed while the pre-result feedback / store-rating
/// interstitial is showing (minigames, Daily Speak).
final pendingResultNavigationExtraProvider =
    StateProvider<Object?>((ref) => null);

bool hasAskedRateApp(SharedPreferences prefs) =>
    prefs.getBool(AppConstants.rateAppPromptedKey) ?? false;

Future<void> markRateAppAsked(SharedPreferences prefs) async {
  await prefs.setBool(AppConstants.rateAppPromptedKey, true);
}

bool isFeedbackPromptDisabled(SharedPreferences prefs) =>
    prefs.getBool(AppConstants.feedbackPromptDisabledKey) ?? false;

Future<void> markFeedbackPromptDisabled(SharedPreferences prefs) async {
  await prefs.setBool(AppConstants.feedbackPromptDisabledKey, true);
}

bool hasShownLessonRating(SharedPreferences prefs) =>
    prefs.getBool(AppConstants.lessonRatingShownKey) ?? false;

Future<void> markLessonRatingShown(SharedPreferences prefs) async {
  await prefs.setBool(AppConstants.lessonRatingShownKey, true);
}

/// Chance to show feedback after activities that are not a chapter opener.
const feedbackPromptFollowUpChance = 0.10;

/// True for path nodes / content whose map code is `N.1` (first activity in
/// a Foundation or Adventure chapter).
bool isChapterOpeningContent(String contentId) =>
    chapterOpeningContentIds.contains(contentId.trim());

// ── Mini-game first-play rating (legacy sheet; unused after pre-result prompt)

String _gameRatingShownKey(String gameId) => 'game_rating_shown_$gameId';

bool hasShownGameRating(SharedPreferences prefs, String gameId) =>
    prefs.getBool(_gameRatingShownKey(gameId)) ?? false;

Future<void> markGameRatingShown(SharedPreferences prefs, String gameId) async {
  await prefs.setBool(_gameRatingShownKey(gameId), true);
}

/// Whether to prompt a star-rating sheet after the first completed session
/// of a mini-game (Say It in English / Explain It).
bool shouldShowGameRating(SharedPreferences prefs, String gameId) =>
    !hasShownGameRating(prefs, gameId);

String _lessonRatingSubmittedKey(String lessonId) =>
    'lesson_rating_submitted_$lessonId';

bool hasSubmittedLessonRating(SharedPreferences prefs, String lessonId) =>
    prefs.getBool(_lessonRatingSubmittedKey(lessonId)) ?? false;

Future<void> markLessonRatingSubmitted(
  SharedPreferences prefs,
  String lessonId,
) async {
  await prefs.setBool(_lessonRatingSubmittedKey(lessonId), true);
}

/// Whether to show the pre-result feedback screen for [contentId].
///
/// - Permanently disabled → never
/// - First activity of any chapter (`N.1`, e.g. greetings / new_words_praise)
///   → always
/// - Everything else → [feedbackPromptFollowUpChance] (10%) per completion
///
/// A 5★ submit still opens the native store review immediately (once) via
/// [maybePromptStoreRatingAfterFiveStars].
bool shouldShowFeedbackPrompt({
  required SharedPreferences prefs,
  required String contentId,
  Random? random,
}) {
  if (isFeedbackPromptDisabled(prefs)) return false;
  if (isChapterOpeningContent(contentId)) return true;
  final rng = random ?? Random();
  return rng.nextDouble() < feedbackPromptFollowUpChance;
}

/// Route to the feedback screen or straight to [resultPath].
String feedbackPromptOrResultLocation({
  required SharedPreferences prefs,
  required String contentId,
  required String resultPath,
  String? sessionId,
}) {
  if (!shouldShowFeedbackPrompt(prefs: prefs, contentId: contentId)) {
    return resultPath;
  }

  return Uri(
    path: '/lesson-rating',
    queryParameters: {
      'lessonId': contentId,
      'next': resultPath,
      if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
    },
  ).toString();
}

/// Lesson chat / vocab drill: feedback or `/lesson-result/{lessonId}`.
String lessonRatingOrResultLocation({
  required SharedPreferences prefs,
  required String lessonId,
  String? sessionId,
}) {
  return feedbackPromptOrResultLocation(
    prefs: prefs,
    contentId: lessonId,
    resultPath: '/lesson-result/$lessonId',
    sessionId: sessionId,
  );
}

/// Navigate to feedback (when rolled) or [resultPath], preserving [extra].
void goFeedbackPromptOrResult(
  BuildContext context,
  WidgetRef ref, {
  required SharedPreferences prefs,
  required String contentId,
  required String resultPath,
  String? sessionId,
  Object? extra,
}) {
  final location = feedbackPromptOrResultLocation(
    prefs: prefs,
    contentId: contentId,
    resultPath: resultPath,
    sessionId: sessionId,
  );
  if (extra != null && location != resultPath) {
    ref.read(pendingResultNavigationExtraProvider.notifier).state = extra;
  }
  context.go(location, extra: extra);
}

/// Leave feedback / store-rating toward [next], restoring any stashed extra.
void goPendingResultLocation(
  BuildContext context,
  WidgetRef ref, {
  required String? next,
  Object? popResult,
}) {
  final extra = ref.read(pendingResultNavigationExtraProvider);
  ref.read(pendingResultNavigationExtraProvider.notifier).state = null;
  final target = next?.trim() ?? '';
  if (target.isNotEmpty) {
    context.go(target, extra: extra);
    return;
  }
  if (context.canPop()) {
    context.pop(popResult);
    return;
  }
  context.go('/settings');
}

/// Native Play / App Store in-app review sheet (system UI).
///
/// Google / Apple may silently no-op when quota is hit or install source
/// is not the store — callers should not assume a dialog always appears.
Future<bool> requestNativeInAppReview() async {
  final review = InAppReview.instance;
  try {
    if (!await review.isAvailable()) return false;
    await review.requestReview();
    return true;
  } catch (e, st) {
    debugPrint('In-app review request failed: $e\n$st');
    return false;
  }
}

/// Opens the store listing (user-initiated Rate App).
///
/// Android: `market://` then HTTPS Play Store (same as force-update).
/// iOS / macOS: App Store listing.
Future<bool> openAppStoreListing() async {
  if (kIsWeb) return false;
  if (defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS) {
    try {
      final uri = Uri.parse(AppConstants.appStoreUrl);
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (e, st) {
      debugPrint('App Store launch failed: $e\n$st');
    }
    try {
      await InAppReview.instance.openStoreListing(
        appStoreId: AppConstants.iosAppStoreId,
      );
      return true;
    } catch (e, st) {
      debugPrint('InAppReview.openStoreListing failed: $e\n$st');
    }
    return false;
  }

  if (defaultTargetPlatform != TargetPlatform.android) return false;

  try {
    final market = Uri.parse(AppConstants.playStoreMarketUrl);
    if (await launchUrl(market, mode: LaunchMode.externalApplication)) {
      return true;
    }
  } catch (e, st) {
    debugPrint('market:// Play Store launch failed: $e\n$st');
  }

  try {
    final web = Uri.parse(AppConstants.playStoreUrl);
    if (await launchUrl(web, mode: LaunchMode.externalApplication)) {
      return true;
    }
  } catch (e, st) {
    debugPrint('HTTPS Play Store launch failed: $e\n$st');
  }

  // Last resort — package helper (needs Play services / store install).
  try {
    await InAppReview.instance.openStoreListing();
    return true;
  } catch (e, st) {
    debugPrint('InAppReview.openStoreListing failed: $e\n$st');
  }
  return false;
}

/// After Streak continue: maybe request native in-app review
/// (Android, streak ≥ 3, never asked).
///
/// Also covers learners who rated the first lesson below 5★ — we skip the
/// store sheet then and try again on this happy streak moment.
bool shouldPromptRateAppAfterStreak({
  required SharedPreferences prefs,
  required int streakDays,
}) {
  if (defaultTargetPlatform != TargetPlatform.android) return false;
  if (streakDays < AppConstants.rateAppMinStreakDays) return false;
  if (hasAskedRateApp(prefs)) return false;
  return true;
}

Future<void> maybePromptRateAppAfterStreak({
  required SharedPreferences prefs,
  required int streakDays,
}) async {
  if (!shouldPromptRateAppAfterStreak(
    prefs: prefs,
    streakDays: streakDays,
  )) {
    return;
  }

  await markRateAppAsked(prefs);
  await requestNativeInAppReview();
}

/// After an in-app 5★ activity rating: open Play / App Store review once.
///
/// Skips the interstitial “Do you like Banana English?” screen — the 5★
/// already signals intent, so go straight to the native sheet (or listing).
Future<void> maybePromptStoreRatingAfterFiveStars(
  SharedPreferences prefs,
) async {
  if (hasAskedRateApp(prefs)) return;
  await markRateAppAsked(prefs);
  final shown = await requestNativeInAppReview();
  if (!shown) {
    await openAppStoreListing();
  }
}
