import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../conversation_films/art/beach_stage.dart' as art;
import '../conversation_films/canvas2d.dart';
import '../conversation_films/conversation_film.dart';
import 'beach_coconut.dart';

/// Teacher Bee on the beach, on the boat's deck and out at sea: one picture
/// that goes on from the onboarding's screens into the level test's chat and
/// back, so there is only one of it.
class BeachStage extends ChangeNotifier {
  BeachStage._() {
    art.setUp$();
    art.reset(0);
  }

  static final instance = BeachStage._();

  double _t = 0, _dt = 0;

  /// How open the mouth is, 0 to 1.
  double mouth = 0;

  /// The person asked for less motion: no camera moves and no wipes.
  bool still = false;

  /// Only the closed wipe's yellow is drawn: light work while pages change.
  bool covered = false;

  /// Set when a drawing failed: the buttons go on without it.
  bool broken = false;

  bool get onDeck => art.G['set'] == 'deck';
  bool get chat => art.G['chat'] == true;

  /// 0 = the whole deck, 1 = the camera is down for the chat.
  double get chatLook => ((art.G['camY'] ?? 0) as num).toDouble();

  void step(double dt) {
    _t += dt;
    _dt += dt;
    art.A['mouth'] = mouth;
    notifyListeners();
  }

  void paint(Canvas canvas) {
    final dt = math.min(_dt, .1);
    _dt = 0;
    if (covered) {
      canvas.drawPaint(Paint()..color = const Color(0xFFFFDA3D));
      return;
    }
    art.render(FilmCanvas(canvas), _t, dt);
  }

  // ─── What happens ─────────────────────────────────────────────────────

  void start() {
    broken = covered = false;
    mouth = 0;
    art.reset(_t);
  }

  String get currentPose => art.A['pose'] as String;
  void pose(String name, [String? face]) => art.pose(name, face, _t);
  void hop(int times, double height) => art.hop(times, height, _t);
  void gullOff() => art.gullOff(_t);
  void stepUp() => art.stepUp(_t);
  void toot() => art.toot(_t);

  /// Close up: the sea in the glasses.
  void lookCool() => art.G['cool'] = _t;
  void lookCoolEnd() => art.G['coolEnd'] = _t;

  void deck() => art.deck();

  /// The picture of the chat, the camera already down.
  void chatScene() {
    start();
    deck();
    art.G['calm'] = true;
    art.G['gull'] = 'off';
    art.G['gullAt'] = _t - 9;
    art.G['set'] = 'beach';
    art.G['chat'] = true;
    art.G['camY'] = 1;
  }

  /// Teacher Bee a little way off, behind a closed wipe.
  void greetScene() {
    start();
    art.G['calm'] = true;
    art.G['iris'] = art.G['irisTo'] = 1;
  }

  /// He runs up to the learner.
  void comeCloser() => art.G['move'] = <String, dynamic>{
        't': _t,
        'k': <dynamic>[art.A['k'], 1.42],
        'gy': <dynamic>[art.A['gy'], 1590],
        'x': <dynamic>[art.A['x'], 540],
      };

  /// Steps back to the left for a question's picture, or to the front again.
  void aside(bool on) => art.G['move'] = <String, dynamic>{
        // Already over when the person asked for less motion.
        't': still ? _t - 9 : _t,
        'k': <dynamic>[art.A['k'], on ? 1.08 : 1.42],
        'gy': <dynamic>[art.A['gy'], on ? 1400 : 1590],
        'x': <dynamic>[art.A['x'], on ? 355 : 540],
      };

  /// Right answers in a row, for the word beside him.
  void combo(int count) {
    art.G['combo'] = count;
    pose('combo');
  }

  void setChat(bool on) => art.G['chat'] = on;
  void offerFive(bool on) => art.G['fiveOn'] = on;

  /// Teacher Bee's right hand, in the scene.
  Offset get hand => switch (art.G['handR']) {
        [final num x, final num y, ...] => Offset(x * 1.0, y * 1.0),
        _ => const Offset(760, 900),
      };

  void slap() => art.G['slap'] = _t;

  void dropHat() => art.G['hatDrop'] = _t;
  void catchHat() {
    art.catchHat();
    art.duck();
  }

  void sail() => art.setSail(_t);
  void atSea() => art.atSea(_t);

  /// The yellow wipe: 1 closes, 0 opens.
  void iris(double to) {
    art.G['irisTo'] = to;
    if (still) art.G['iris'] = to;
  }
}

/// How the scene sits on the screen. A phone cuts its sides, a tablet some of
/// the sky and the floor.
@immutable
class BeachFit {
  const BeachFit(this.size, this.look);

  final Size size;

  /// See [BeachStage.chatLook].
  final double look;

  /// The deck sways: this much of the picture stays above the screen's edge.
  static const _sway = 20.0;

  double get scale => math.max(size.width / ConversationFilm.width,
      size.height / (ConversationFilm.height - _sway * 2));

  Offset get offset {
    final spare = (ConversationFilm.height - _sway * 2) * scale - size.height;
    // In the chat the head is at the top of the scene.
    return Offset((size.width - ConversationFilm.width * scale) / 2,
        -_sway * scale - spare * .6 * (1 - look));
  }

  Rect toScreen(Rect scene) => Rect.fromLTWH(offset.dx + scene.left * scale,
      offset.dy + scene.top * scale, scene.width * scale, scene.height * scale);
}

/// The whole screen on phones and upright tablets. On a wide one the scene is a
/// column in the middle, and what is inside sees that as the screen.
class BeachFrame extends StatelessWidget {
  const BeachFrame(
      {super.key, required WidgetBuilder builder, this.drain = true})
      : _inside = builder;

  final WidgetBuilder _inside;

  /// See [BeachCoconut.drain].
  final bool drain;

  Widget builder(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [_inside(context), BeachCoconut(drain: drain)],
      );

  static const _widest = .77;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.aspectRatio <= _widest) return Builder(builder: builder);
    final size = Size(
        media.size.height * ConversationFilm.width / ConversationFilm.height,
        media.size.height);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: Colors.black,
        child: Center(
          child: MediaQuery(
            data: media.copyWith(size: size),
            child: SizedBox.fromSize(
              size: size,
              child: ClipRect(child: Builder(builder: builder)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the greeting once, unseen behind [child]: its first drawing is the
/// heavy one, and would otherwise hold the screen as the beach opens.
class BeachWarmUp extends StatefulWidget {
  const BeachWarmUp({super.key, required this.enabled, required this.child});

  final bool enabled;

  /// A page that covers the whole screen.
  final Widget child;

  @override
  State<BeachWarmUp> createState() => _BeachWarmUpState();
}

class _BeachWarmUpState extends State<BeachWarmUp> {
  Timer? _timer;
  bool _drawn = false;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    // Once the page has come in and is only being read.
    _timer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      BeachStage.instance.greetScene();
      setState(() => _drawn = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          if (_drawn)
            ExcludeSemantics(
              child: TickerMode(
                enabled: false,
                child: BeachFrame(builder: (_) => const BeachView()),
              ),
            ),
          KeyedSubtree(key: const ValueKey('page'), child: widget.child),
        ],
      );
}

/// Draws [BeachStage] and keeps it moving.
class BeachView extends StatefulWidget {
  const BeachView({super.key, this.screen, this.slow = false, this.onFrame});

  /// The whole screen when this shows only the top of it.
  final Size? screen;

  /// Half the frames, for the chat, where it is looked at for minutes.
  final bool slow;

  /// Before each frame, with the seconds since the last.
  final ValueChanged<double>? onFrame;

  @override
  State<BeachView> createState() => _BeachViewState();
}

class _BeachViewState extends State<BeachView>
    with SingleTickerProviderStateMixin {
  final _stage = BeachStage.instance;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _due = 0;

  @override
  void initState() {
    super.initState();
    ConversationFilm.retain();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration now) {
    _due += (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (widget.slow && _due < 1 / 30 - .004) return;
    final dt = math.min(_due, .1);
    _due = 0;
    widget.onFrame?.call(dt);
    _stage.step(dt);
  }

  @override
  void dispose() {
    _ticker.dispose();
    ConversationFilm.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final size = widget.screen ?? box.biggest;
      ConversationFilm.setSharpness(
          BeachFit(size, 0).scale * MediaQuery.devicePixelRatioOf(context));
      return RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BeachPainter(_stage, size),
        ),
      );
    });
  }
}

class _BeachPainter extends CustomPainter {
  _BeachPainter(this.stage, this.screen) : super(repaint: stage);

  final BeachStage stage;
  final Size screen;

  @override
  void paint(Canvas canvas, Size size) {
    if (stage.broken) return;
    final fit = BeachFit(screen, stage.chatLook);
    final depth = canvas.getSaveCount();
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(fit.offset.dx, fit.offset.dy)
      ..scale(fit.scale);
    try {
      stage.paint(canvas);
    } catch (e, st) {
      stage.broken = true;
      FlutterError.reportError(FlutterErrorDetails(
          exception: e, stack: st, library: 'onboarding beach'));
    }
    canvas.restoreToCount(depth);
  }

  @override
  bool shouldRepaint(_BeachPainter old) => old.screen != screen;
}
