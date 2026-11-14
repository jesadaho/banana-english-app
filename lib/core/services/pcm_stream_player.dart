import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';

import 'pcm_time_stretch.dart';

/// Gapless PCM playback for streamed TTS.
///
/// Unlike playing discrete WAV clips through `audioplayers` (which reloads and
/// restarts a source per clip, leaving audible gaps), this feeds 16-bit mono
/// PCM into a single continuous native AudioTrack/AudioUnit via
/// `flutter_pcm_sound`. Incoming network chunks are aggregated into larger
/// blocks and a small pre-buffer cushion is accumulated before playback starts,
/// which absorbs network jitter and removes the micro-stutters between clips.
class PcmStreamPlayer {
  bool _setupDone = false;
  int _setupSampleRate = 0;

  int _sampleRate = 24000;
  final BytesBuilder _agg = BytesBuilder(copy: false);
  Future<void> _feedChain = Future<void>.value();
  int _inFlight = 0;
  int _totalFedBytes = 0;

  bool _started = false;
  bool _ended = false;
  bool _active = false;
  bool _starved = false;
  Completer<void>? _drained;
  VoidCallback? _onStart;
  PcmTimeStretch _stretch = PcmTimeStretch(1);

  // 16-bit mono => 2 bytes per frame.
  int get _bytesPerSecond => _sampleRate * 2;
  // ~800ms cushion before the first sound — absorbs slow-network jitter.
  int get _preBufferBytes => (_bytesPerSecond * 0.8).round();
  // Aggregate tiny network chunks into ~4KB blocks before feeding.
  static const int _minFeedBytes = 4 * 1024;

  /// Prepares native audio for a new utterance. [onStart] fires once, when the
  /// pre-buffer is filled and the first audio is about to play.
  Future<void> begin({
    required int sampleRate,
    double playbackRate = 1,
    VoidCallback? onStart,
  }) async {
    _sampleRate = sampleRate;
    _stretch = PcmTimeStretch(playbackRate <= 0 ? 1 : playbackRate);
    _onStart = onStart;
    _agg.clear();
    _feedChain = Future<void>.value();
    _inFlight = 0;
    _totalFedBytes = 0;
    _started = false;
    _ended = false;
    _starved = false;
    _active = true;
    _drained = Completer<void>();

    if (!_setupDone || _setupSampleRate != sampleRate) {
      await _releaseNative();
      await FlutterPcmSound.setup(sampleRate: sampleRate, channelCount: 1);
      // Ask for more audio when less than ~100ms remains in the native buffer.
      await FlutterPcmSound.setFeedThreshold((sampleRate * 0.1).round());
      FlutterPcmSound.setFeedCallback(_onFeed);
      _setupDone = true;
      _setupSampleRate = sampleRate;
    }
  }

  /// Adds a raw PCM chunk (16-bit LE mono) to the playback queue.
  void add(Uint8List pcm) {
    if (!_active || pcm.isEmpty) return;
    _agg.add(pcm);

    if (!_started) {
      if (_agg.length >= _preBufferBytes) {
        _flush();
        _start();
      }
      return;
    }

    if (_starved || _agg.length >= _minFeedBytes) {
      _starved = false;
      _flush();
    }
  }

  /// Signals no more PCM will arrive; resolves once playback fully drains.
  Future<void> end() async {
    if (!_active) return;

    _flush(flushAll: true);
    if (!_started) _start();
    _ended = true;

    final estMs = _bytesPerSecond == 0
        ? 0
        : (_totalFedBytes / _bytesPerSecond * 1000).round();
    // Safety net: never hang if the drain callback is missed.
    await _drained!.future.timeout(
      Duration(milliseconds: estMs + 2000),
      onTimeout: () {},
    );
  }

  /// Stops immediately and tears down native audio.
  Future<void> stop() async {
    if (!_active && !_setupDone) return;
    _active = false;
    if (!(_drained?.isCompleted ?? true)) _drained!.complete();
    await _releaseNative();
  }

  void _start() {
    if (_started) return;
    _started = true;
    // Native / feed callbacks can fire mid-frame; defer UI side-effects so
    // Riverpod rebuilds don't hit `_elements.contains(element)`.
    final onStart = _onStart;
    if (onStart != null) {
      scheduleMicrotask(onStart);
    }
    FlutterPcmSound.start();
  }

  void _flush({bool flushAll = false}) {
    if (_agg.isEmpty && !flushAll) return;

    var bytes = _agg.isEmpty ? Uint8List(0) : _agg.takeBytes();
    if (bytes.isEmpty && !flushAll) return;

    // Feed only whole 16-bit samples; carry an odd trailing byte over unless
    // this is the final flush (then pad to keep the sample aligned).
    if (bytes.length.isOdd) {
      if (flushAll) {
        final padded = Uint8List(bytes.length + 1)
          ..setRange(0, bytes.length, bytes);
        bytes = padded;
      } else {
        _agg.add(Uint8List.sublistView(bytes, bytes.length - 1));
        bytes = Uint8List.sublistView(bytes, 0, bytes.length - 1);
      }
    }

    bytes = _stretch.add(bytes, flush: flushAll);
    if (bytes.isEmpty) return;

    _totalFedBytes += bytes.length;
    _inFlight++;
    _feedChain = _feedChain.then((_) async {
      if (!_active) {
        _inFlight--;
        return;
      }
      try {
        await FlutterPcmSound.feed(
          PcmArrayInt16(
            bytes: ByteData.view(
              bytes.buffer,
              bytes.offsetInBytes,
              bytes.length,
            ),
          ),
        );
      } catch (e) {
        debugPrint('PCM feed failed: $e');
      } finally {
        _inFlight--;
      }
    });
  }

  void _onFeed(int remainingFrames) {
    if (!_active) return;

    if (remainingFrames > 0) return;

    if (_ended && _agg.isEmpty && _inFlight == 0) {
      if (!(_drained?.isCompleted ?? true)) _drained!.complete();
    } else if (!_ended) {
      // Buffer underrun mid-stream — resume feeding as soon as data arrives.
      _starved = true;
    }
  }

  Future<void> _releaseNative() async {
    if (!_setupDone) return;
    _setupDone = false;
    try {
      await FlutterPcmSound.release();
    } catch (e) {
      debugPrint('PCM release failed: $e');
    }
  }
}
