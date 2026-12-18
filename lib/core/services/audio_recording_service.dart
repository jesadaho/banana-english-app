import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'file_reader.dart';

class AudioRecordingService {
  AudioRecordingService({this.onPermissionPrompted});

  /// Called once per app run with the answer to the first permission request.
  final void Function(bool granted)? onPermissionPrompted;
  bool _permissionReported = false;

  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  Future<void>? _startFuture;
  String _extension = 'm4a';
  String? _currentRecordPath;
  bool _warmedUp = false;

  /// In-flight warm-up take; a real press waits for it instead of racing it.
  Future<void>? _warmFuture;
  StreamSubscription<Amplitude>? _amplitudeSub;
  double? _peakDb;
  double? _floorDb;
  int _ampSamples = 0;
  double? _lastPeakDb;
  double? _lastFloorDb;
  int _lastAmpSamples = 0;
  DateTime? _startedAt;
  Duration? _lastDuration;
  // Cached per app run: each lookup is a platform-channel hop on the
  // press-and-hold path, which made the mic slow to turn red on Android.
  bool _permissionGranted = false;
  String? _tempDirPath;

  bool get supportsRecording => true;

  /// Loudest level (dBFS, ≤ 0) of the last finished recording, or null when
  /// the platform reported no amplitude samples.
  double? get lastRecordingPeakDb => _lastPeakDb;

  /// Quietest level (dBFS) of the last recording; ignores -inf style readings.
  double? get lastRecordingFloorDb => _lastFloorDb;

  /// Amplitude samples (every 100 ms) collected in the last recording.
  int get lastRecordingAmplitudeSamples => _lastAmpSamples;

  /// How long the last finished take actually recorded, or null if unknown.
  Duration? get lastRecordingDuration => _lastDuration;

  String get lastRecordingFilename => 'recording.$_extension';

  Future<bool> hasPermission({bool request = false}) async {
    if (_permissionGranted) return true;
    final granted = await _recorder.hasPermission(request: request);
    if (granted) {
      _permissionGranted = true;
      // First grant mid-session (the very first press): prime the input
      // pipeline now so the next press is fast.
      if (!_warmedUp && !_isRecording && _startFuture == null) {
        unawaited(warmUp());
      }
    }
    if (request && !_permissionReported) {
      _permissionReported = true;
      onPermissionPrompted?.call(granted);
    }
    return granted;
  }

  /// Checks and requests microphone access (record package prompts if needed).
  Future<bool> requestPermission() => hasPermission(request: true);

  /// Primes the native audio input pipeline so the *first* real mic press
  /// isn't slow. The first `AudioRecord`/audio-session creation has a cold
  /// start cost; doing a tiny throwaway record once at launch (while nothing
  /// is playing) removes the initial lag. Never throws — best effort only.
  Future<void> warmUp() async {
    if (kIsWeb || _warmedUp || _isRecording || _startFuture != null) return;

    try {
      // No mic permission yet (first run): don't mark warmed, or the
      // first real press after granting stays cold for the whole run.
      if (!await hasPermission()) return;
      if (_warmedUp || _isRecording || _startFuture != null) return;
      _warmedUp = true;

      final run = () async {
        final config = await _resolveConfig();
        final path = await _resolveRecordPath();
        await _recorder.start(config, path: path);
        await _recorder.stop();
      }();
      _warmFuture = run;
      await run;
    } catch (e) {
      debugPrint('Recorder warm-up skipped: $e');
    } finally {
      _warmFuture = null;
    }
  }

  /// [shareAudioSession]: record inside the session another engine already
  /// owns (Live Talk / LiveKit) — don't deactivate or re-categorise it on
  /// iOS, or the room's mic and speaker go silent.
  Future<void> start({bool shareAudioSession = false}) async {
    if (_isRecording) return;
    if (_startFuture != null) {
      await _startFuture;
      return;
    }
    final warming = _warmFuture;
    if (warming != null) {
      try {
        await warming.timeout(const Duration(milliseconds: 800));
      } catch (_) {}
    }

    _startFuture = _startRecording(shareAudioSession: shareAudioSession);
    try {
      await _startFuture;
    } finally {
      _startFuture = null;
    }
  }

  Future<void> _startRecording({bool shareAudioSession = false}) async {
    final startWatch = Stopwatch()..start();
    final granted = await hasPermission(request: true);
    if (!granted) {
      throw RecordingException('ไม่ได้รับอนุญาตให้ใช้ไมโครโฟน');
    }

    final base = await _resolveConfig();
    final config = shareAudioSession && !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
        ? RecordConfig(
            encoder: base.encoder,
            bitRate: base.bitRate,
            sampleRate: base.sampleRate,
            numChannels: base.numChannels,
            iosConfig: IosRecordConfig(
              categoryOptions: base.iosConfig.categoryOptions,
              manageAudioSession: false,
            ),
          )
        : base;
    final path = await _resolveRecordPath();
    _currentRecordPath = path;

    try {
      // Teacher playback leaves AVAudioSession in playback. Starting the mic
      // without releasing it records silence (built-in mic and AirPods A2DP).
      if (shareAudioSession) {
        await _ensureIosRecordCategory();
      } else {
        await _prepareIosMicSession();
      }
      await _recorder.start(config, path: path);
      _isRecording = true;
      _startedAt = DateTime.now();
      debugPrint(
        'Mic start: ${startWatch.elapsedMilliseconds}ms '
        '(${defaultTargetPlatform.name}, $_extension)',
      );
      _peakDb = null;
      _floorDb = null;
      _ampSamples = 0;
      await _amplitudeSub?.cancel();
      _amplitudeSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 100))
          .listen((amp) {
        final db = amp.current;
        if (db.isNaN || db.isInfinite || db <= -100) return;
        _ampSamples += 1;
        if (_peakDb == null || db > _peakDb!) _peakDb = db;
        if (_floorDb == null || db < _floorDb!) _floorDb = db;
      }, onError: (_) {});
    } catch (e) {
      _currentRecordPath = null;
      debugPrint('Audio recording start failed: $e');
      throw RecordingException('เปิดไมโครโฟนไม่ได้ — ลองปิดแล้วเปิดแอปใหม่');
    }
  }

  Future<String> _resolveRecordPath() async {
    if (kIsWeb) return '';

    final dirPath = _tempDirPath ??= (await getTemporaryDirectory()).path;
    return '$dirPath/recording_${DateTime.now().millisecondsSinceEpoch}.$_extension';
  }

  Future<RecordConfig> _resolveConfig() async {
    if (kIsWeb) {
      const webmConfig = RecordConfig(
        encoder: AudioEncoder.opus,
        sampleRate: 48000,
        numChannels: 1,
      );
      if (await _recorder.isEncoderSupported(AudioEncoder.opus)) {
        _extension = 'webm';
        return webmConfig;
      }

      _extension = 'wav';
      return const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 44100,
        numChannels: 1,
      );
    }

    // Plain 16 kHz mono PCM WAV on every native platform: Groq Whisper and
    // both GCP Speech engines decode it, so the GCP fallback always works
    // (it cannot read the AAC/M4A iOS used to record). It also skips the
    // AAC encoder spin-up on each press. ~32 KB per second of speech.
    _extension = 'wav';
    return const RecordConfig(
      encoder: AudioEncoder.wav,
      sampleRate: 16000,
      numChannels: 1,
      // A2DP is output-only. Leaving it on keeps AirPods off the mic route.
      iosConfig: IosRecordConfig(
        categoryOptions: [
          IosAudioCategoryOption.defaultToSpeaker,
          IosAudioCategoryOption.allowBluetooth,
        ],
      ),
    );
  }

  /// Live Talk: LiveKit switches the session to playback-only once the room
  /// mic is off, so the recorder would capture silence (Whisper then invents
  /// text like "you can't do it?"). Switch it back to playAndRecord without
  /// deactivating, so LiveKit audio keeps running.
  Future<void> _ensureIosRecordCategory() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final ios = _recorder.ios;
    if (ios == null) return;
    try {
      await ios.setAudioSessionCategory(
        category: IosAudioCategory.playAndRecord,
        options: const [
          IosAudioCategoryOptions.defaultToSpeaker,
          IosAudioCategoryOptions.allowBluetooth,
        ],
      );
      await ios.setAudioSessionActive(true);
      await Future<void>.delayed(const Duration(milliseconds: 120));
    } catch (e) {
      debugPrint('iOS record category (shared session) failed: $e');
    }
  }

  /// After a take that owned the session (Live Talk Game Mic): put the
  /// session back to playAndRecord + active so LiveKit audio runs again.
  Future<void> restoreSharedSession() => _ensureIosRecordCategory();

  /// Releases the playback session, then opens the mic before recording starts.
  Future<void> _prepareIosMicSession() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    final ios = _recorder.ios;
    if (ios == null) return;

    const options = [
      IosAudioCategoryOptions.defaultToSpeaker,
      IosAudioCategoryOptions.allowBluetooth,
    ];

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        try {
          await ios.setAudioSessionActive(false);
        } catch (e) {
          debugPrint('iOS session deactivate skipped: $e');
        }
        await ios.setAudioSessionCategory(
          category: IosAudioCategory.playAndRecord,
          options: options,
        );
        await ios.setAudioSessionActive(true);
        // The input route is not live on the same turn the category changes.
        await Future<void>.delayed(const Duration(milliseconds: 120));
        return;
      } catch (e) {
        debugPrint('iOS mic session setup failed: $e');
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 80));
        }
      }
    }
  }

  Future<Uint8List?> stop() async {
    if (_startFuture != null) {
      await _startFuture;
    }
    if (!_isRecording) return null;

    final path = await _recorder.stop();
    _isRecording = false;
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    _lastPeakDb = _peakDb;
    _lastFloorDb = _floorDb;
    _lastAmpSamples = _ampSamples;
    _lastDuration =
        _startedAt == null ? null : DateTime.now().difference(_startedAt!);
    _startedAt = null;
    final recordPath = path ?? _currentRecordPath;
    _currentRecordPath = null;
    if (recordPath == null || recordPath.isEmpty) return null;

    final bytes = await readBytesFromPath(recordPath);
    if (bytes.isEmpty) return null;

    return Uint8List.fromList(bytes);
  }

  Future<void> dispose() async {
    if (_startFuture != null) {
      await _startFuture;
    }
    if (_isRecording) {
      await _recorder.stop();
      _isRecording = false;
    }
    await _amplitudeSub?.cancel();
    _amplitudeSub = null;
    _currentRecordPath = null;
    await _recorder.dispose();
  }
}

class RecordingException implements Exception {
  RecordingException(this.message);
  final String message;

  @override
  String toString() => message;
}
