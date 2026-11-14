import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// App-wide haptic helpers.
///
/// - [light] / [selection] use Flutter's built-in feedback
/// - [success] / [warning] use native notification haptics when available
abstract final class AppHaptics {
  static const _channel = MethodChannel('app.channel.shared.data');

  static void light() {
    unawaited(HapticFeedback.lightImpact());
  }

  static void selection() {
    unawaited(HapticFeedback.selectionClick());
  }

  static void success() {
    unawaited(_invoke('hapticSuccess', HapticFeedback.mediumImpact));
  }

  /// Soft wrong-answer cue (iOS warning / Android reject).
  static void warning() {
    unawaited(_invoke('hapticWarning', HapticFeedback.lightImpact));
  }

  static Future<void> _invoke(
    String method,
    Future<void> Function() fallback,
  ) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>(method);
    } catch (_) {
      await fallback();
    }
  }
}
