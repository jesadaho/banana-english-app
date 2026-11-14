import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analytics/analytics_events.dart';
import 'providers/app_providers.dart';

/// Counts a minigame utterance after STT returns text.
/// Lessons / missions / Free Talk already count via `POST /sessions/:id/turn`.
void recordMinigameSpoken(WidgetRef ref, String? transcript) {
  if (transcript == null || transcript.trim().isEmpty) return;
  unawaited(() async {
    try {
      await ref.read(userRepositoryProvider).recordSpokenTurn();
    } catch (_) {}
  }());
}

/// `mic_pressed` with a [source] (e.g. `say_it`) so presses break down by game.
void logMicPressed(WidgetRef ref, String source) {
  unawaited(
    ref.read(analyticsServiceProvider).log(
      AnalyticsEvents.micPressed,
      {AnalyticsParams.source: source},
    ),
  );
}
