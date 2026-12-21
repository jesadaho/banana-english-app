import 'dart:ui';

import 'package:banana_english/features/ui_v2/presentation/flutter_celebration/film_gfx.dart';
import 'package:banana_english/features/ui_v2/presentation/flutter_celebration/giant_scene.dart';
import 'package:banana_english/features/ui_v2/presentation/flutter_celebration/moon_scene.dart';
import 'package:banana_english/features/ui_v2/presentation/flutter_celebration/nice_great_scene.dart';
import 'package:flutter_test/flutter_test.dart';

void _paint(void Function(FilmGfx g) draw) {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  draw(FilmGfx(canvas));
  recorder.endRecording();
}

void main() {
  test('nice and great scenes paint', () {
    _paint(
        (g) => NiceGreatScene(great: false, turn: 0).paint(g, .8, 1080, 1920));
    _paint(
        (g) => NiceGreatScene(great: true, turn: 2).paint(g, 1.6, 1080, 1920));
  });

  test('perfect and moon scenes paint', () {
    for (final time in [.3, 1.3, 4.2]) {
      _paint((g) => paintGiantScene(g, time, 1080, 1920));
    }
    for (final time in [1.2, 1.62, 3.95, 4.56, 5.2, 5.51, 5.73, 6.3]) {
      _paint((g) => paintMoonScene(g, time, 1080, 1920));
    }
  });
}
