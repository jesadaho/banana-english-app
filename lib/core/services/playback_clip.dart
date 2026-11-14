import 'dart:typed_data';

sealed class PlaybackClip {
  const PlaybackClip();
}

class WavePlaybackClip extends PlaybackClip {
  const WavePlaybackClip(this.bytes);

  final Uint8List bytes;
}

class TtsPlaybackClip extends PlaybackClip {
  const TtsPlaybackClip(
    this.text, {
    this.voice,
    this.prompt,
  });

  final String text;

  /// Optional per-line Gemini TTS voice (e.g. Aoede, Puck).
  final String? voice;

  /// Optional per-line speaking style prompt.
  final String? prompt;
}
