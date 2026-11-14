import 'dart:math' as math;
import 'dart:typed_data';

/// Pitch-preserving speed change for 16-bit little-endian mono PCM.
///
/// [speed] above 1 plays faster. 1 leaves the bytes untouched.
class PcmTimeStretch {
  PcmTimeStretch(this.speed);

  final double speed;

  static const _frame = 1024;
  static const _hopOut = 256;

  final List<int> _input = <int>[];
  int _emitted = 0;

  bool get _bypass => speed <= 0 || (speed - 1).abs() < 0.02;

  int get _hopIn => math.max(1, (_hopOut * speed).round());

  Uint8List add(Uint8List pcm, {bool flush = false}) {
    if (_bypass) return pcm;
    _append(pcm);
    final rendered = _render(flush: flush);
    if (rendered.length <= _emitted) return Uint8List(0);
    final fresh = rendered.sublist(_emitted);
    _emitted = rendered.length;
    return _encode(fresh);
  }

  void _append(Uint8List pcm) {
    final even = pcm.length - (pcm.length.isOdd ? 1 : 0);
    for (var i = 0; i < even; i += 2) {
      final sample = pcm[i] | (pcm[i + 1] << 8);
      _input.add(sample >= 0x8000 ? sample - 0x10000 : sample);
    }
  }

  List<int> _render({required bool flush}) {
    if (_input.length < _frame) {
      return flush ? List<int>.from(_input) : const <int>[];
    }

    final window = List<double>.generate(
      _frame,
      (i) => 0.5 - 0.5 * math.cos(2 * math.pi * i / (_frame - 1)),
      growable: false,
    );
    final outLen = (_input.length / speed).ceil() + _frame;
    final acc = Float64List(outLen);
    final norm = Float64List(outLen);

    var inPos = 0;
    var outPos = 0;
    while (inPos + _frame <= _input.length && outPos + _frame <= outLen) {
      for (var i = 0; i < _frame; i++) {
        acc[outPos + i] += _input[inPos + i] * window[i];
        norm[outPos + i] += window[i];
      }
      inPos += _hopIn;
      outPos += _hopOut;
    }

    // Samples before the last frame are final. On flush, keep the last frame too.
    final end = flush ? math.min(outPos - _hopOut + _frame, outLen) : outPos - _hopOut;
    final samples = <int>[];
    for (var i = 0; i < end; i++) {
      final weight = norm[i] == 0 ? 1.0 : norm[i];
      samples.add((acc[i] / weight).round().clamp(-32768, 32767));
    }
    return samples;
  }

  Uint8List _encode(List<int> samples) {
    if (samples.isEmpty) return Uint8List(0);
    final bytes = Uint8List(samples.length * 2);
    final data = ByteData.sublistView(bytes);
    for (var i = 0; i < samples.length; i++) {
      data.setInt16(i * 2, samples[i], Endian.little);
    }
    return bytes;
  }
}
