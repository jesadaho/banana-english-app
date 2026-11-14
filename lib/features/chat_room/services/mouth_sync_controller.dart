import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/services/audio_playback_service.dart';
import '../domain/mouth_shape.dart';
import '../domain/teacher_banana_lottie_config.dart';

/// Teacher B mouth animation — simple timed loop while TTS is speaking.
class MouthSyncController extends ChangeNotifier {
  MouthSyncController({Random? random}) : _random = random ?? Random();

  static const _loopIntervalMs = 155;

  static const _mouthCycle = <MouthShape>[
    MouthShape.small,
    MouthShape.open,
    MouthShape.open,
    MouthShape.small,
    MouthShape.closed,
    MouthShape.closed,
  ];

  final Random _random;

  MouthShape _mouth = MouthShape.closed;
  bool _blinking = false;
  bool _utteranceActive = false;
  bool _idleSceneVisible = false;
  int _poseIndex = 0;
  Timer? _mouthLoopTimer;
  Timer? _blinkTimer;
  int _mouthStep = 0;

  MouthSyncSnapshot get snapshot {
    return MouthSyncSnapshot(
      mouth: _mouth,
      blinking: _blinking,
      headBobY: 0,
      headBobRotation: 0,
      poseIndex: _poseIndex,
      utteranceActive: _utteranceActive,
      loopActive: _mouthLoopTimer != null,
    );
  }

  void onPlaybackPhase(AudioPlaybackPhase phase) {
    switch (phase) {
      case AudioPlaybackPhase.loadingTts:
        _beginUtterance();
      case AudioPlaybackPhase.speaking:
        _utteranceActive = true;
        _startMouthLoop();
        _scheduleBlink();
      case AudioPlaybackPhase.idle:
        _endUtterance();
    }
  }

  void onIdleScene({required bool visible}) {
    _idleSceneVisible = visible;
    if (visible) {
      _scheduleBlink();
    } else {
      _blinkTimer?.cancel();
      _blinkTimer = null;
    }
  }

  void reset() {
    _mouth = MouthShape.closed;
    _blinking = false;
    _utteranceActive = false;
    _poseIndex = 0;
    _mouthStep = 0;
    _blinkTimer?.cancel();
    _blinkTimer = null;
    _stopMouthLoop();
    notifyListeners();
  }

  void _beginUtterance() {
    _utteranceActive = true;
    _mouth = MouthShape.closed;
    _mouthStep = 0;
    _blinking = false;
    _blinkTimer?.cancel();
    _blinkTimer = null;
    _stopMouthLoop();
    _updatePoseIndex();
    notifyListeners();
  }

  void _endUtterance() {
    _utteranceActive = false;
    _stopMouthLoop();
    _mouth = MouthShape.closed;
    _mouthStep = 0;
    _blinking = false;
    _updatePoseIndex();
    _blinkTimer?.cancel();
    _blinkTimer = null;
    if (_idleSceneVisible) {
      _scheduleBlink();
    }
    notifyListeners();
  }

  void _startMouthLoop() {
    if (!_utteranceActive) return;
    _stopMouthLoop();
    _mouthStep = 0;
    _mouthLoopTimer =
        Timer.periodic(const Duration(milliseconds: _loopIntervalMs), (_) {
      if (!_utteranceActive) {
        _stopMouthLoop();
        return;
      }
      _mouth = _mouthCycle[_mouthStep % _mouthCycle.length];
      _mouthStep++;
      _updatePoseIndex();
      notifyListeners();
    });
  }

  void _stopMouthLoop() {
    _mouthLoopTimer?.cancel();
    _mouthLoopTimer = null;
  }

  void _updatePoseIndex() {
    _poseIndex = TeacherBananaLottieConfig.poseIndex(
      mouth: _mouth,
      blinking: _blinking,
      speaking: _utteranceActive,
    );
  }

  void _scheduleBlink() {
    final canIdleBlink = _idleSceneVisible && !_utteranceActive;
    final canSpeakBlink = _utteranceActive;
    if (!canIdleBlink && !canSpeakBlink) return;
    _blinkTimer?.cancel();
    final delayMs = canSpeakBlink
        ? 2800 + _random.nextInt(3200)
        : 2200 + _random.nextInt(4800);
    _blinkTimer = Timer(Duration(milliseconds: delayMs), () {
      if (_utteranceActive) {
        unawaited(_triggerBlink());
        _scheduleBlink();
        return;
      }
      if (_idleSceneVisible && !_utteranceActive) {
        unawaited(_triggerBlink());
        _scheduleBlink();
      }
    });
  }

  Future<void> _triggerBlink() async {
    final canIdleBlink = _idleSceneVisible && !_utteranceActive;
    final canSpeakBlink = _utteranceActive;
    if (!canIdleBlink && !canSpeakBlink) return;
    _blinking = true;
    _updatePoseIndex();
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 130));
    _blinking = false;
    _updatePoseIndex();
    notifyListeners();
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _stopMouthLoop();
    super.dispose();
  }
}
