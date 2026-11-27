import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/app_providers.dart';

/// Tap Mode ("ไม่สะดวกพูด"): build the answer from word chips instead of
/// speaking. Lessons and Say It only (Pronunciation, Conversation,
/// Interactive Scenario and Emoji Speak stay spoken).
///
/// Every node starts spoken: "ไม่สะดวกพูด" only switches the node that is
/// open (screen state), nothing is remembered for the next node.

/// Remote Config `tap_mode_enabled` (fail-closed). Off hides the button and
/// the board everywhere.
final tapModeAvailableProvider = Provider<bool>((ref) {
  return ref.watch(featureFlagsProvider).valueOrNull?.tapModeEnabled ?? true;
});

/// One question to build chips for.
class TapItemRequest {
  const TapItemRequest({
    required this.id,
    required this.answer,
    this.accepted = const [],
    this.options = const [],
  });

  final String id;
  final String answer;
  final List<String> accepted;

  /// Choice steps: every option sentence (any of them may be built).
  final List<String> options;

  Map<String, Object?> toJson() => {
        'id': id,
        'answer': answer,
        if (accepted.isNotEmpty) 'accepted': accepted,
        if (options.isNotEmpty) 'options': options,
      };
}

/// `POST /tap-mode/choices` — chips (answer words + distractors the learner
/// met on earlier nodes), shuffled, stable per item.
class TapModeApi {
  TapModeApi(this._dio);

  final Dio _dio;

  /// `POST /tap-mode/answer` (admin Speak vs Tap). Errors are ignored.
  Future<void> reportAnswer({
    required String kind,
    required String mode,
    required bool correct,
  }) async {
    try {
      await _dio.post<void>(
        '/tap-mode/answer',
        data: {'kind': kind, 'mode': mode, 'correct': correct},
      );
    } catch (e) {
      debugPrint('Tap mode answer report failed: $e');
    }
  }

  /// `{ itemId: chips }`; empty map on any error (the screen then offers
  /// the answer's own words only, see [fallbackChips]).
  Future<Map<String, List<String>>> choices({
    String? lessonId,
    String? topicId,
    String? poolId,
    required List<TapItemRequest> items,
  }) async {
    if (items.isEmpty) return const {};
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/tap-mode/choices',
        data: {
          if (lessonId != null) 'lessonId': lessonId,
          if (topicId != null) 'topicId': topicId,
          if (poolId != null) 'poolId': poolId,
          'items': [for (final i in items) i.toJson()],
        },
      );
      final raw = res.data?['items'];
      if (raw is! Map) return const {};
      return {
        for (final e in raw.entries)
          if (e.value is List)
            '${e.key}': [for (final w in e.value as List) '$w'],
      };
    } catch (e) {
      debugPrint('Tap mode choices failed: $e');
      return const {};
    }
  }
}

/// Node kinds that offer Tap Mode (admin "Speak vs Tap" buckets).
enum AnswerKind { lesson, sayIt, wordCards, seeAndSay, newWords, inOnAt }

extension on AnswerKind {
  String get apiName => switch (this) {
        AnswerKind.lesson => 'lesson',
        AnswerKind.sayIt => 'say_it',
        AnswerKind.wordCards => 'word_cards',
        AnswerKind.seeAndSay => 'see_and_say',
        AnswerKind.newWords => 'new_words',
        AnswerKind.inOnAt => 'in_on_at',
      };
}

/// Count one answer (spoken or tapped) for admin + Firebase analytics.
/// Fire-and-forget: never blocks or fails the game.
/// Pass `ref.read` (works from widgets and notifiers).
void reportAnswerMode(
  T Function<T>(ProviderListenable<T> provider) read, {
  required AnswerKind kind,
  required bool tapped,
  required bool correct,
  String? contentId,
}) {
  final mode = tapped ? 'tap' : 'speak';
  unawaited(read(analyticsServiceProvider).log('answer_mode', {
    'kind': kind.apiName,
    'mode': mode,
    'correct': correct ? 'true' : 'false',
    if (contentId != null) 'content_id': contentId,
  }));
  unawaited(read(tapModeApiProvider).reportAnswer(
        kind: kind.apiName,
        mode: mode,
        correct: correct,
      ));
}

final tapModeApiProvider = Provider<TapModeApi>((ref) {
  return TapModeApi(ref.watch(dioProvider));
});

/// Offline / API error: the answer's words, shuffled (no distractors).
List<String> fallbackChips(String answer) {
  final words = answer
      .split(RegExp(r'\s+'))
      .map((w) => w.replaceAll(RegExp(r"^[^A-Za-z0-9']+|[^A-Za-z0-9']+$"), ''))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isNotEmpty && !RegExp(r"^I('|$)").hasMatch(words.first)) {
    words[0] = words.first[0].toLowerCase() + words.first.substring(1);
  }
  return words..shuffle();
}

/// Same comparison as the API: letters and digits only.
String tapKey(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r"[’']"), '')
    .replaceAll(RegExp(r'[^a-z0-9]'), '');
