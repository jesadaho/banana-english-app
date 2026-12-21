import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Short celebration hits for Nice and Great. Perfect and the moon film play mix.wav.
Uint8List celebrationChime({required bool great}) {
  const rate = 22050;
  final seconds = great ? 2.4 : 2.0;
  final n = (rate * seconds).round();
  final pcm = Int16List(n);
  void tone(double freq, double at, double dur, double vol) {
    final start = (at * rate).round();
    final len = (dur * rate).round();
    for (var i = 0; i < len && start + i < n; i++) {
      final env = math.sin(math.pi * i / len);
      final sample = math.sin(2 * math.pi * freq * i / rate) * env * vol;
      final next = pcm[start + i] + (sample * 28000).round();
      pcm[start + i] = next.clamp(-32767, 32767);
    }
  }

  if (!great) {
    tone(420, 0, .28, .35);
    tone(180, .7, .18, .7);
    tone(523, .85, .35, .4);
    tone(659, .95, .35, .4);
    tone(784, 1.05, .4, .45);
  } else {
    tone(220, .45, .4, .7);
    tone(523, 1.08, .3, .4);
    tone(659, 1.16, .3, .4);
    tone(784, 1.24, .3, .4);
    tone(1046, 1.32, .7, .45);
  }

  final bytes = BytesBuilder();
  void u32(int v) =>
      bytes.add([v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255]);
  void u16(int v) => bytes.add([v & 255, (v >> 8) & 255]);
  final data = pcm.buffer.asUint8List();
  bytes.add('RIFF'.codeUnits);
  u32(36 + data.length);
  bytes.add('WAVEfmt '.codeUnits);
  u32(16);
  u16(1);
  u16(1);
  u32(rate);
  u32(rate * 2);
  u16(2);
  u16(16);
  bytes.add('data'.codeUnits);
  u32(data.length);
  bytes.add(data);
  return bytes.toBytes();
}

Future<void> playCelebrationSound(AudioPlayer player,
    {required String level}) async {
  try {
    if (level == 'perfect') {
      await player.play(AssetSource('ui_v2_web/studio/lesson-ending/mix.wav'));
    } else if (level == 'judges') {
      await player.play(AssetSource('ui_v2_web/studio/judges/mix.wav'));
    } else if (level == 'milestone') {
      await player.play(AssetSource('ui_v2_web/studio/end-moon/mix.wav'));
    } else {
      await player.play(BytesSource(celebrationChime(great: level == 'great'),
          mimeType: 'audio/wav'));
    }
  } catch (_) {}
}
