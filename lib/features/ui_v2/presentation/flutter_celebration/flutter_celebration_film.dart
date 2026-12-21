import 'dart:async';
import 'dart:math';
import 'dart:ui' show PictureRecorder;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../domain/ui_v2_lesson_stats.dart';
import 'celebration_sound.dart';
import 'film_gfx.dart';
import 'giant_scene.dart';
import 'judges_scene.dart';
import 'moon_scene.dart';
import 'nice_great_scene.dart';

/// The big films. Perfect plays one of the three at random; the chapter end
/// (when it is on) always plays the moon.
enum UiV2BigFilm { giant, moon, judges }

UiV2BigFilm? _lastPerfectFilm;

/// A random Perfect film, never the same one twice in a row.
UiV2BigFilm pickUiV2PerfectFilm([Random? random]) {
  final last = _lastPerfectFilm;
  final options = [
    for (final f in UiV2BigFilm.values)
      if (f != last) f,
  ];
  return _lastPerfectFilm =
      options[(random ?? Random()).nextInt(options.length)];
}

/// Celebration films drawn in Flutter: Nice, Great, Perfect, and the moon.
class FlutterCelebrationFilm extends StatefulWidget {
  const FlutterCelebrationFilm({
    super.key,
    required this.level,
    required this.castTurn,
    this.playSound = true,
    this.perfectFilm,
  });

  final UiV2CelebrationLevel level;
  final int castTurn;
  final bool playSound;

  /// Forces the Perfect film (previews); null picks one at random.
  final UiV2BigFilm? perfectFilm;

  @override
  State<FlutterCelebrationFilm> createState() => _FlutterCelebrationFilmState();
}

class _FlutterCelebrationFilmState extends State<FlutterCelebrationFilm>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  AudioPlayer? _player;
  Timer? _audioLeadTimer;
  Duration _elapsed = Duration.zero;
  late final UiV2BigFilm? _bigFilm = switch (widget.level) {
    UiV2CelebrationLevel.perfect => widget.perfectFilm ?? pickUiV2PerfectFilm(),
    UiV2CelebrationLevel.milestone => UiV2BigFilm.moon,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final end = switch (widget.level) {
        UiV2CelebrationLevel.normal || UiV2CelebrationLevel.great => null,
        UiV2CelebrationLevel.perfect ||
        UiV2CelebrationLevel.milestone =>
          switch (_bigFilm) {
            UiV2BigFilm.moon => const Duration(seconds: 9),
            UiV2BigFilm.judges => const Duration(milliseconds: 6700),
            _ => const Duration(milliseconds: 9800),
          },
      };
      if (end != null && elapsed >= end) {
        setState(() => _elapsed = end);
        _ticker.stop();
      } else {
        setState(() => _elapsed = elapsed);
      }
    });
    final player = _player = widget.playSound ? AudioPlayer() : null;
    if (player != null &&
        (widget.level == UiV2CelebrationLevel.perfect ||
            widget.level == UiV2CelebrationLevel.milestone)) {
      _audioLeadTimer = Timer(const Duration(seconds: 1), _startAfterAudio);
      // Each film keeps its own music.
      final sound = switch (_bigFilm) {
        UiV2BigFilm.moon => 'milestone',
        UiV2BigFilm.judges => 'judges',
        _ => 'perfect',
      };
      unawaited(playCelebrationSound(player, level: sound)
          .whenComplete(_startAfterAudio));
    } else {
      _ticker.start();
      if (player != null) {
        unawaited(playCelebrationSound(player, level: widget.level.name));
      }
    }
  }

  void _startAfterAudio() {
    final timer = _audioLeadTimer;
    if (timer == null) return;
    timer.cancel();
    _audioLeadTimer = null;
    _ticker.start();
  }

  @override
  void dispose() {
    _audioLeadTimer?.cancel();
    _audioLeadTimer = null;
    _ticker.dispose();
    final player = _player;
    if (player != null) unawaited(_disposeAudio(player));
    super.dispose();
  }

  Future<void> _disposeAudio(AudioPlayer player) async {
    try {
      await player.dispose();
    } on Exception {
      // Playback can fail before the platform creates an audio player.
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CelebrationPainter(
        level: widget.level,
        castTurn: widget.castTurn,
        bigFilm: _bigFilm,
        seconds: _elapsed.inMilliseconds / 1000,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  _CelebrationPainter({
    required this.level,
    required this.castTurn,
    required this.bigFilm,
    required this.seconds,
  });

  final UiV2CelebrationLevel level;
  final int castTurn;
  final UiV2BigFilm? bigFilm;
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const filmW = 1080.0;
    const fixedHeight = 1920.0;
    final scale = size.width / filmW;
    final viewportHeight = size.height / scale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);
    switch (level) {
      case UiV2CelebrationLevel.normal:
      case UiV2CelebrationLevel.great:
        NiceGreatScene(
          great: level == UiV2CelebrationLevel.great,
          turn: castTurn,
        ).paint(
            FilmGfx(canvas), seconds, filmW, viewportHeight.roundToDouble());
      case UiV2CelebrationLevel.perfect:
      case UiV2CelebrationLevel.milestone:
        final recorder = PictureRecorder();
        final frame = FilmGfx(Canvas(recorder));
        if (bigFilm == UiV2BigFilm.judges) {
          paintJudgesScene(
              frame, seconds.clamp(0, judgesDuration), filmW, fixedHeight);
        } else if (bigFilm != UiV2BigFilm.moon) {
          paintGiantScene(
              frame, seconds.clamp(0, giantDuration), filmW, fixedHeight);
        } else {
          paintMoonScene(
              frame, seconds.clamp(0, moonDuration), filmW, fixedHeight);
        }
        final picture = recorder.endRecording();
        final top = (viewportHeight - fixedHeight) / 2;
        // The web films center the original 9:16 artwork and extend its
        // outermost rows on taller phones. Keep character scale uniform.
        if (top > 0) {
          canvas.save();
          canvas.clipRect(Rect.fromLTWH(0, 0, filmW, top));
          canvas.scale(1, top);
          canvas.drawPicture(picture);
          canvas.restore();

          canvas.save();
          canvas.clipRect(Rect.fromLTWH(0, top + fixedHeight, filmW, top));
          canvas.translate(0, top + fixedHeight);
          canvas.scale(1, top);
          canvas.translate(0, 1 - fixedHeight);
          canvas.drawPicture(picture);
          canvas.restore();
        }
        canvas.translate(0, top);
        canvas.drawPicture(picture);
        picture.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) =>
      oldDelegate.seconds != seconds ||
      oldDelegate.level != level ||
      oldDelegate.castTurn != castTurn ||
      oldDelegate.bigFilm != bigFilm;
}
