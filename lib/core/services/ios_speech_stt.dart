import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// On-device / Apple Speech for a recorded WAV. iOS only.
class IosSpeechStt {
  IosSpeechStt._();

  static const _channel = MethodChannel('app.channel.shared.data');
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Ask for Speech Recognition before the learner talks, so the sheet
  /// does not appear after they already held the mic.
  static Future<bool> prepare() async {
    if (!isSupported) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('prepareSpeech');
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> transcribe(
    Uint8List wav, {
    List<String> hints = const [],
  }) async {
    if (!isSupported || wav.isEmpty) return null;
    try {
      final text = await _channel
          .invokeMethod<String>('transcribeSpeech', {
            'audio': wav,
            'hints': hints
                .map((h) => h.trim())
                .where((h) => h.isNotEmpty)
                .take(12)
                .toList(),
            'locale': 'en-US',
          })
          .timeout(const Duration(seconds: 8));
      final heard = text?.trim() ?? '';
      return heard.isEmpty ? null : heard;
    } catch (e) {
      debugPrint('iOS speech failed: $e');
      return null;
    }
  }
}
