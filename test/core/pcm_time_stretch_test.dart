import 'dart:math' as math;
import 'dart:typed_data';

import 'package:banana_english/core/services/pcm_time_stretch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('speed 1 keeps the original bytes', () {
    final pcm = _sine(samples: 4000, freq: 200);
    final stretch = PcmTimeStretch(1);
    final out = stretch.add(pcm, flush: true);
    expect(out, pcm);
  });

  test('faster speech keeps the pitch and shortens the clip', () {
    const freq = 200.0;
    final pcm = _sine(samples: 24000, freq: freq);
    final stretch = PcmTimeStretch(1.5);
    final out = stretch.add(pcm, flush: true);
    expect(out.length, lessThan(pcm.length));
    expect(out.length, greaterThan(pcm.length ~/ 2));
    final original = _period(_samples(pcm));
    final sped = _period(_samples(out));
    expect((sped - original).abs() / original, lessThan(0.08));
  });

  test('chunked audio matches one full stretch', () {
    final pcm = _sine(samples: 12000, freq: 180);
    final whole = PcmTimeStretch(0.8).add(pcm, flush: true);
    final chunked = PcmTimeStretch(0.8);
    final joined = BytesBuilder();
    const size = 3000;
    for (var i = 0; i < pcm.length; i += size) {
      final end = math.min(i + size, pcm.length);
      joined.add(chunked.add(Uint8List.sublistView(pcm, i, end)));
    }
    joined.add(chunked.add(Uint8List(0), flush: true));
    final out = joined.toBytes();
    expect((out.length - whole.length).abs(), lessThan(64));
  });
}

Uint8List _sine({required int samples, required double freq}) {
  const rate = 24000.0;
  final bytes = Uint8List(samples * 2);
  final data = ByteData.sublistView(bytes);
  for (var i = 0; i < samples; i++) {
    final value = (math.sin(2 * math.pi * freq * i / rate) * 12000).round();
    data.setInt16(i * 2, value, Endian.little);
  }
  return bytes;
}

List<int> _samples(Uint8List pcm) {
  final data = ByteData.sublistView(pcm);
  return [
    for (var i = 0; i < pcm.length; i += 2) data.getInt16(i, Endian.little),
  ];
}

double _period(List<int> samples) {
  final peaks = <int>[];
  for (var i = 1; i < samples.length - 1; i++) {
    if (samples[i] > 8000 &&
        samples[i] >= samples[i - 1] &&
        samples[i] > samples[i + 1]) {
      if (peaks.isEmpty || i - peaks.last > 40) peaks.add(i);
    }
  }
  expect(peaks.length, greaterThan(5));
  var total = 0;
  for (var i = 1; i < peaks.length; i++) {
    total += peaks[i] - peaks[i - 1];
  }
  return total / (peaks.length - 1);
}
