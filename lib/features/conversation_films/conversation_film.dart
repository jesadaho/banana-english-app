import 'dart:math' as math;
import 'dart:ui' as ui;

import 'art/john_scene.dart' as john_;
import 'art/john_sky.dart' as john_sky;
import 'art/max_meet.dart' as max_;
import 'art/minnie_scene.dart' as minnie_;
import 'canvas2d.dart';

/// What the character does while the learner is in the chat room.
enum FilmPose { idle, speak, listen, think, happy, cheer }

/// The three conversations that open with a drawn scene: Max knocks on the
/// screen (1.5), a drink with Teacher Minnie (8.8), Teacher John on the roof
/// (16.13). The drawings are the art repo's demos, ported to art/.
enum ConversationFilm {
  max(ending: false),
  minnie(ending: true),
  john(ending: true);

  const ConversationFilm({required this.ending});

  /// Has a closing scene after the chat.
  final bool ending;

  static const width = 1080.0, height = 1920.0;

  static ConversationFilm? forSimulation(String? simulationId) =>
      simulationId == 'foundation_first_conversation' ? max : null;

  static ConversationFilm? forScenario(String? scenarioId) =>
      switch (scenarioId) {
        'final_interview_minnie' => minnie,
        'final_interview_john' => john,
        _ => null,
      };

  String sound(String name) =>
      'audio/conversation_films/${this.name}_$name.mp3';

  // ─── Timing, in seconds, from the scenes themselves ───────────────────

  /// The story stops here until the learner taps.
  double get wait => _num(switch (this) {
        max => max_.WAIT,
        minnie => minnie_.WAIT,
        john => john_.WAIT,
      });

  /// After the tap: when the character settles for the chat.
  double get chat => _num(switch (this) {
        max => max_.CHAT,
        minnie => minnie_.CHAT,
        john => john_.CHAT,
      });

  /// In the ending: when the last thing to do (or to read) is there.
  double get endingRest => this == minnie ? _num(minnie_.T_KEEP) : 3.2;

  /// Whether [p] (scene units) answers the scene: a high five, a toast, the
  /// last jigsaw piece, or the yellow label next to it.
  bool isTapTarget(ui.Offset p) {
    final at = switch (this) {
      max => _point(max_.HAND),
      minnie => _point(minnie_.CUP) - const ui.Offset(0, 180),
      john => _point(john_.PIECE),
    };
    if ((p - at).distance < 340) return true;
    return switch (this) {
      max => p.dx > 480 && p.dy > 1440 && p.dy < 1660,
      minnie => p.dx > 500 && p.dy > 1660,
      john => p.dy > 1670,
    };
  }

  /// Minnie's golden piece in the ending.
  static bool isKeepTarget(ui.Offset p) =>
      (p - const ui.Offset(540, 1270)).distance < 330 || p.dy > 1670;

  // ─── Drawing ──────────────────────────────────────────────────────────

  /// [t] story time, [tap] since the tap, [end] since the ending began,
  /// [kept] since the piece was kept; -1 = not yet.
  void paint(
    ui.Canvas canvas, {
    required double t,
    double tap = -1,
    double end = -1,
    double kept = -1,
  }) {
    _setUp();
    final g = FilmCanvas(canvas);
    switch (this) {
      case max:
        max_.render(g, t, tap);
      case minnie:
        minnie_.render(g, t, tap, end, kept);
      case john:
        john_.render(g, t, tap, end);
    }
  }

  void _setUp() => switch (this) {
        max => max_.setUp$(),
        minnie => minnie_.setUp$(),
        john => john_.setUp$(),
      };

  dynamic get _act => switch (this) {
        max => max_.ACT,
        minnie => minnie_.ACT,
        john => john_.ACT,
      };

  void resetPose() {
    _setUp();
    _act['reset']();
  }

  /// Moves the character towards the chat position and [pose].
  void step(double dt, double t, FilmPose pose, {double mouth = 0}) {
    final act = _act;
    if (act['on'] != 1) {
      act['on'] = 1;
      act['at'] = t;
    }
    act['lift'] += (1 - act['lift']) * (1 - math.exp(-dt * 7));
    act['mouth'] = mouth;
    act['quiet'] = pose == FilmPose.speak || pose == FilmPose.cheer ? 0 : 1;
    act['go'](pose.name, t);
    act['step'](dt, t);
  }

  /// Straight to the chat position, with no move on the way.
  void settle(double t) {
    _act['lift'] = 1;
    step(1 / 60, t, FilmPose.idle);
    _act['lift'] = 1;
  }

  // ─── Memory ───────────────────────────────────────────────────────────

  static int _users = 0;

  /// The closing scene is over the chat: the character there holds still.
  static bool endingShown = false;

  /// Keeps the painted backgrounds while a scene is, or will soon be, shown.
  static void retain() => _users++;

  static void release() {
    if (--_users > 0) return;
    max_.bg = null;
    minnie_.room = null;
    john_sky.A = john_sky.B = john_sky.N = null;
    releaseFilmCanvases();
  }

  /// Sharpness of the offscreen pictures: real pixels per scene unit.
  static void setSharpness(double pixelsPerUnit) {
    if (_users <= 1) filmRaster = pixelsPerUnit.clamp(.5, 1);
  }
}

double _num(dynamic v) => (v as num).toDouble();
ui.Offset _point(dynamic v) => ui.Offset(_num(v[0]), _num(v[1]));
