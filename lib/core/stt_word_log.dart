import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/app_providers.dart';

/// Send one expected-word take to the API for the admin STT words page.
/// Fire-and-forget: a failed log must not change the game.
void reportSttWordAttempt(
  T Function<T>(ProviderListenable<T> provider) read, {
  required String activity,
  required String expected,
  required String heard,
  required bool matched,
  String? contentId,
  String reason = 'scored',
}) {
  final word = expected.trim();
  if (word.isEmpty) return;
  final provider = read(groqSttServiceProvider).lastProvider;
  unawaited(() async {
    try {
      await read(dioProvider).post<void>(
        '/api/v2/stt/attempts',
        data: {
          'activity': activity,
          'expected': word,
          'heard': heard,
          'matched': matched,
          'reason': reason,
          if (contentId != null && contentId.trim().isNotEmpty)
            'contentId': contentId.trim(),
          if (provider != null) 'provider': provider,
        },
      );
    } catch (e) {
      debugPrint('STT word log failed: $e');
    }
  }());
}
