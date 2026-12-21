import 'celebrate_teacher.dart';
import 'film_gfx.dart';

/// Full-body Teacher B used by the Perfect and moon films.
void paintFilmTeacher(
  FilmGfx g,
  double t,
  double x,
  double gy,
  double k, {
  required List<double> armL,
  required List<double> armR,
  List<double>? footL,
  List<double>? footR,
  String handL = 'mitt',
  String handR = 'mitt',
  String mood = 'idle',
  double age = 9,
  double crouch = 0,
  double hipX = 0,
  double bend = 0,
  double headTilt = 0,
  double nod = 0,
  List<double> look = const [0, 0],
  double blink = 0,
  double brows = .25,
  double mouth = 0,
}) {
  paintCelebrateTeacher(
    g,
    t,
    CelebrateTeacherPose(
      crouch: crouch,
      hipX: hipX,
      bend: bend,
      headTilt: headTilt,
      nod: nod,
      armL: armL,
      armR: armR,
      footL: footL,
      footR: footR,
      handL: handL,
      handR: handR,
      look: look,
      mouth: mouth,
      mood: mood,
      age: age,
      blink: blink,
      brows: brows,
      noShadow: true,
    ),
    x,
    gy,
    k,
    shorts: false,
  );
}
