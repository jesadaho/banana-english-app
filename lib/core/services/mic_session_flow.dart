import 'dart:async';

import 'audio_playback_service.dart';
import 'audio_recording_service.dart';
import 'groq_stt_service.dart';

enum MicSessionPhase {
  idle,
  preparing,
  listening,
}

typedef MicPhaseListener = void Function(MicSessionPhase phase);

/// Shared press-and-hold mic startup: orange (preparing) → red (listening).
class MicSessionFlow {
  MicSessionFlow({
    required this.recorder,
    required this.stt,
    this.playback,
  });

  final AudioRecordingService recorder;
  final GroqSttService stt;
  final AudioPlaybackService? playback;

  bool releasePending = false;

  void noteReleaseWhilePreparing() {
    releasePending = true;
  }

  bool consumeReleasePending() {
    if (!releasePending) return false;
    releasePending = false;
    return true;
  }

  void resetReleasePending() {
    releasePending = false;
  }

  /// Returns true when the recorder is actively listening.
  Future<bool> begin({
    required MicPhaseListener onPhaseChanged,
    bool stopPlaybackFirst = false,
    bool checkPermission = true,
    bool shareAudioSession = false,
  }) async {
    resetReleasePending();
    onPhaseChanged(MicSessionPhase.preparing);

    try {
      if (stopPlaybackFirst && playback != null) {
        try {
          await playback!.stop().timeout(const Duration(milliseconds: 400));
        } catch (_) {}
      }

      if (checkPermission) {
        final granted = await recorder.hasPermission(request: true);
        if (!granted) {
          onPhaseChanged(MicSessionPhase.idle);
          return false;
        }
      }

      await stt
          .startListening(shareAudioSession: shareAudioSession)
          .timeout(const Duration(seconds: 3));
      onPhaseChanged(MicSessionPhase.listening);
      return true;
    } on RecordingException {
      onPhaseChanged(MicSessionPhase.idle);
      rethrow;
    } catch (_) {
      onPhaseChanged(MicSessionPhase.idle);
      rethrow;
    }
  }
}
