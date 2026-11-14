import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../features/chat_room/domain/chat_character_state.dart';
import '../constants/app_constants.dart';

/// Looped classroom BGM (Free Talk + lessons) with volume ducking
/// by chat character state.
class FreeTalkBgmService {
  FreeTalkBgmService();

  /// Idle / waiting — audible but under voice (~15–20%).
  static const idleVolume = 0.175;

  /// Teacher TTS — duck so speech stays clear (~5–8%).
  static const duckedVolume = 0.065;

  /// Mic open / recording — near mute (~0–3%).
  static const mutedVolume = 0.015;

  static const fadeDurationMs = 250;
  static const _fadeTickMs = 16;

  final AudioPlayer _player = AudioPlayer();
  bool _started = false;
  double _currentVolume = 0;
  double _targetVolume = 0;
  Timer? _fadeTimer;

  bool get isStarted => _started;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(0);
      await _player.play(AssetSource(AppConstants.freeTalkBgmAsset));
      await _fadeTo(idleVolume);
    } catch (e) {
      _started = false;
      debugPrint('Free Talk BGM start failed: $e');
    }
  }

  Future<void> stop() async {
    _fadeTimer?.cancel();
    _fadeTimer = null;
    if (!_started) return;
    try {
      await _fadeTo(0);
      await _player.stop();
    } catch (e) {
      debugPrint('Free Talk BGM stop failed: $e');
    } finally {
      _started = false;
      _currentVolume = 0;
      _targetVolume = 0;
    }
  }

  void updateForCharacterState(ChatCharacterState state) {
    if (!_started) return;
    final volume = _volumeFor(state);
    unawaited(_fadeTo(volume));
  }

  static double _volumeFor(ChatCharacterState state) {
    return switch (state) {
      ChatCharacterState.preparingMic ||
      ChatCharacterState.listening =>
        mutedVolume,
      ChatCharacterState.preparingSpeech ||
      ChatCharacterState.speaking =>
        duckedVolume,
      ChatCharacterState.idle || ChatCharacterState.thinking => idleVolume,
    };
  }

  Future<void> _fadeTo(double target) async {
    _targetVolume = target.clamp(0.0, 1.0);
    _fadeTimer?.cancel();

    if ((_currentVolume - _targetVolume).abs() < 0.001) {
      _currentVolume = _targetVolume;
      await _player.setVolume(_currentVolume);
      return;
    }

    final startVolume = _currentVolume;
    final completer = Completer<void>();
    var elapsed = 0;

    _fadeTimer = Timer.periodic(
      const Duration(milliseconds: _fadeTickMs),
      (timer) async {
        elapsed += _fadeTickMs;
        final t = (elapsed / fadeDurationMs).clamp(0.0, 1.0);
        _currentVolume = startVolume + (_targetVolume - startVolume) * t;
        try {
          await _player.setVolume(_currentVolume);
        } catch (e) {
          debugPrint('Free Talk BGM volume fade failed: $e');
        }
        if (t >= 1.0) {
          timer.cancel();
          _fadeTimer = null;
          _currentVolume = _targetVolume;
          if (!completer.isCompleted) completer.complete();
        }
      },
    );

    return completer.future;
  }

  Future<void> dispose() async {
    _fadeTimer?.cancel();
    _fadeTimer = null;
    _started = false;
    await _player.dispose();
  }
}
