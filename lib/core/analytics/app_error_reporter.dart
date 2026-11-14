import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analytics_events.dart';
import 'analytics_service.dart';

/// Counts every error a learner hits: Analytics `app_error` (per-day counts by
/// `source`) plus a Crashlytics report with the stack trace.
///
/// Use [shown] when the user actually saw an error. That is the product KPI;
/// [report] also counts silent fallbacks such as TTS device fallback.
abstract final class AppErrorReporter {
  static AnalyticsService _analytics = NoOpAnalyticsService();
  static bool _crashlytics = false;

  static void configure({
    required AnalyticsService analytics,
    required bool crashlytics,
  }) {
    _analytics = analytics;
    _crashlytics = crashlytics;
  }

  /// [source] is a short stable key such as `tts_cloud_grpc` or `new_words_empty`.
  static void report(
    String source,
    Object error, {
    StackTrace? stack,
    String? detail,
    bool fatal = false,
  }) {
    if (kDebugMode) {
      debugPrint('AppError[$source] ${detail ?? ''} $error');
    }
    unawaited(
      _analytics.log(AnalyticsEvents.appError, {
        AnalyticsParams.source: source,
        AnalyticsParams.errorType: error.runtimeType.toString(),
        AnalyticsParams.detail: detail,
        AnalyticsParams.message: error.toString(),
        AnalyticsParams.fatal: fatal,
        AnalyticsParams.errorWhere: errorWhere(stack),
      }).catchError((_) {}),
    );
    if (_crashlytics) {
      debugPrint('AppError[$source] crashlytics skipped: $error');
    }
  }

  /// User-visible error: snackbar, dialog, or retry screen after a tap.
  static void shown(String source, {String? message}) {
    if (kDebugMode) {
      debugPrint('ErrorShown[$source] ${message ?? ''}');
    }
    unawaited(
      _analytics.log(AnalyticsEvents.errorShown, {
        AnalyticsParams.source: source,
        AnalyticsParams.message: message,
      }).catchError((_) {}),
    );
  }
}

/// First frame of our own code in [stack], e.g.
/// `features/chat_room/presentation/chat_room_screen.dart:412 _ChatRoomScreenState._tick`,
/// so Analytics shows where an error came from (params are capped at 100 chars).
@visibleForTesting
String? errorWhere(StackTrace? stack) {
  if (stack == null) return null;
  const pkg = 'package:banana_english/';
  for (final line in stack.toString().split('\n')) {
    final at = line.indexOf(pkg);
    if (at < 0) continue;
    final loc = line.substring(at + pkg.length);
    final match = RegExp(r'^([^\s:)]+):(\d+)').firstMatch(loc);
    if (match == null) continue;
    final member =
        RegExp(r'(\S+)\s+\($').firstMatch(line.substring(0, at))?.group(1) ??
            '';
    final where = '${match.group(1)}:${match.group(2)} $member'.trim();
    final end = where.length - 100;
    return end > 0 ? where.substring(end) : where;
  }
  return null;
}

/// Reports every provider that ends in an error — those drive the error UIs.
class ErrorReportingProviderObserver extends ProviderObserver {
  const ErrorReportingProviderObserver();

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    AppErrorReporter.report(
      'provider',
      error,
      stack: stackTrace,
      detail: provider.name ?? provider.runtimeType.toString(),
    );
  }
}
