import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'beach_lines.g.dart';

/// The sea, the little tune, the effects and Teacher Bee's recorded lines.
/// Nothing here is waited for: without sound the scene goes on.
class BeachSound {
  final _music = AudioPlayer();
  final _sea = AudioPlayer();
  final _voice = AudioPlayer();
  final _fx = [AudioPlayer(), AudioPlayer(), AudioPlayer()];
  int _next = 0;

  static const _dir = 'audio/onboarding_beach';
  static const _quiet = .4;

  double _musicAt = 0, _musicTo = 0;
  double _seaAt = 0, _seaTo = 0;
  bool _playing = false;
  bool _gone = false;

  /// Seconds the line now said has been going; null when nobody speaks.
  double? _said;
  String? _line;

  Future<void> _try(Future<void> Function() act) async {
    try {
      await act().timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Beach sound failed: $e');
    }
  }

  /// Music and waves come in with the scene.
  void start() {
    if (_playing || _gone) return;
    _playing = true;
    _musicTo = 1;
    _seaTo = 1;
    unawaited(_loop(_music, 'music'));
    unawaited(_loop(_sea, 'sea'));
  }

  Future<void> _loop(AudioPlayer player, String name) => _try(() async {
        await player.setReleaseMode(ReleaseMode.loop);
        await player.play(AssetSource('$_dir/$name.mp3'), volume: 0);
        if (!_playing || _gone) await player.stop();
      });

  /// Silence under the microphone.
  void stopLoops() {
    _playing = false;
    _musicAt = _musicTo = _seaAt = _seaTo = 0;
    unawaited(_try(_music.stop));
    unawaited(_try(_sea.stop));
  }

  /// The tune steps back, as for the look in the glasses.
  void duck(bool on) => _musicTo = on ? .22 : 1;

  void fx(String name) {
    if (_gone) return;
    final player = _fx[_next++ % _fx.length];
    unawaited(_try(() async {
      await player.stop();
      await player.play(AssetSource('$_dir/$name.mp3'));
    }));
  }

  /// Says [name]; returns how long it takes, in seconds.
  double say(String name) {
    final line = beachLines[name];
    if (line == null || _gone) return 0;
    _line = name;
    _said = 0;
    unawaited(_try(() async {
      await _voice.stop();
      await _voice.play(AssetSource('$_dir/say_$name.mp3'));
    }));
    return line.$1;
  }

  void hush() {
    if (_said == null) return;
    _said = null;
    unawaited(_try(_voice.stop));
  }

  /// How open the mouth is now.
  double get mouth {
    final said = _said, line = beachLines[_line];
    if (said == null || line == null) return 0;
    final at = (said * 60).floor(), open = line.$2;
    if (at >= open.length) return 0;
    double v(int i) => i < open.length ? (open.codeUnitAt(i) - 48) / 9 : 0;
    return v(at) + (v(at + 1) - v(at)) * (said * 60 - at);
  }

  /// Moves the volumes along.
  void step(double dt) {
    if (_said case final said?) {
      _said = said + dt;
      if (said + dt > (beachLines[_line]?.$1 ?? 0)) _said = null;
    }
    if (!_playing) return;
    final music = _musicTo * (_said == null ? 1 : _quiet);
    _musicAt = _towards(_music, _musicAt, music, dt);
    _seaAt = _towards(_sea, _seaAt, _seaTo, dt);
  }

  double _towards(AudioPlayer player, double at, double to, double dt) {
    if (at == to) return at;
    final next =
        (to - at).abs() <= dt * 2 ? to : at + (to > at ? dt * 2 : -dt * 2);
    unawaited(player.setVolume(next).catchError((_) {}));
    return next;
  }

  void setActive(bool active) {
    for (final player in [_music, _sea, _voice]) {
      if (!active && player.state == PlayerState.playing) {
        unawaited(player.pause().catchError((_) {}));
      } else if (active && player.state == PlayerState.paused) {
        unawaited(player.resume().catchError((_) {}));
      }
    }
  }

  void dispose() {
    _gone = true;
    _playing = false;
    for (final player in [_music, _sea, _voice]) {
      unawaited(player.dispose().catchError((_) {}));
    }
    // The last effect rings on into the next screen.
    Timer(const Duration(seconds: 3), () {
      for (final player in _fx) {
        unawaited(player.dispose().catchError((_) {}));
      }
    });
  }
}
