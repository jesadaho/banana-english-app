import 'dart:math';
import 'dart:typed_data';

/// RMS (root-mean-square) level for 16-bit LE mono PCM chunks.
class PcmRmsAnalyzer {
  PcmRmsAnalyzer._();

  /// Returns normalized amplitude in roughly 0.0–1.0.
  static double compute(Uint8List pcm) {
    final sampleCount = pcm.length ~/ 2;
    if (sampleCount == 0) return 0;

    var sumSquares = 0.0;
    for (var i = 0; i < sampleCount; i++) {
      final lo = pcm[i * 2];
      final hi = pcm[i * 2 + 1];
      var sample = lo | (hi << 8);
      if (sample >= 0x8000) sample -= 0x10000;
      final normalized = sample / 32768.0;
      sumSquares += normalized * normalized;
    }

    return sqrt(sumSquares / sampleCount);
  }
}
