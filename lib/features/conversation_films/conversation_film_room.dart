import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_theme.dart';
import '../chat_room/domain/chat_character_state.dart';
import '../chat_room/domain/mouth_shape.dart';
import '../chat_room/domain/tutor_turn_category.dart';
import 'conversation_film.dart';
import 'film_stage.dart';

/// The film's character above the real chat: talks when the app talks, leans
/// in to listen, thinks until the reply is heard, and is pleased with an answer.
class ConversationFilmRoom extends StatefulWidget {
  const ConversationFilmRoom({
    super.key,
    required this.film,
    required this.characterState,
    this.mouth = MouthShape.closed,
    this.replyText = '',
    this.finished = false,
    this.screen,
  });

  final ConversationFilm film;
  final ChatCharacterState characterState;
  final MouthShape mouth;

  /// The character's current line: "Almost!" and the like cheer the learner
  /// on instead of celebrating.
  final String replyText;
  final bool finished;

  /// The whole screen when this shows only the top of it, so the picture stays
  /// where it was.
  final Size? screen;

  @override
  State<ConversationFilmRoom> createState() => _ConversationFilmRoomState();
}

class _ConversationFilmRoomState extends State<ConversationFilmRoom>
    with SingleTickerProviderStateMixin {
  /// The learner looks at this for minutes: half the frames, half the battery.
  static const _frameTime = 1 / 30;

  final _frame = FilmFrame();
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _due = 0;
  double _mouth = 0;
  double _happyUntil = -1;
  bool _answered = false;

  @override
  void initState() {
    super.initState();
    ConversationFilm.retain();
    _frame
      ..t = widget.film.wait + 8
      ..tap = 8;
    widget.film.settle(_frame.t);
    _ticker = createTicker(_tick)..start();
  }

  @override
  void didUpdateWidget(ConversationFilmRoom old) {
    super.didUpdateWidget(old);
    final was = old.characterState, now = widget.characterState;
    if (was == now) return;
    if (now == ChatCharacterState.thinking) _answered = true;
    // No reply came, or its voice never did.
    if (now == ChatCharacterState.idle) _answered = false;
    if (_answered && now == ChatCharacterState.speaking) {
      _answered = false;
      // Short: the face it makes does not move with the voice.
      if (!_again) _happyUntil = _frame.t + .5;
    }
  }

  bool get _again {
    final text = widget.replyText;
    return text.startsWith('Almost!') ||
        text.startsWith('Hmm') ||
        TutorTurnClassifier.looksLikeRetry(text);
  }

  FilmPose get _pose {
    if (widget.finished || _frame.t < _happyUntil) return FilmPose.happy;
    return switch (widget.characterState) {
      ChatCharacterState.speaking => _again ? FilmPose.cheer : FilmPose.speak,
      ChatCharacterState.preparingMic ||
      ChatCharacterState.listening =>
        FilmPose.listen,
      ChatCharacterState.thinking => FilmPose.think,
      // The reply is here but not its voice: still thinking, until it speaks.
      ChatCharacterState.preparingSpeech =>
        _answered ? FilmPose.think : FilmPose.idle,
      ChatCharacterState.idle => FilmPose.idle,
    };
  }

  void _tick(Duration now) {
    _due += (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (ConversationFilm.endingShown) return;
    if (_due < _frameTime - .004) return;
    final dt = math.min(_due, .1);
    _due = 0;
    final open = switch (widget.mouth) {
      MouthShape.closed => 0.0,
      MouthShape.small => .35,
      MouthShape.open => .7,
      MouthShape.wide => 1.0,
    };
    _mouth += (open - _mouth) * (1 - math.exp(-dt * 26));
    if (!MediaQuery.disableAnimationsOf(context)) _frame.t += dt;
    widget.film.step(dt, _frame.t, _pose, mouth: _mouth < .04 ? 0 : _mouth);
    _frame.show();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    ConversationFilm.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final fit = FilmFit.screen(widget.screen ?? box.biggest);
        ConversationFilm.setSharpness(
            fit.scale * MediaQuery.devicePixelRatioOf(context));
        return RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: FilmPainter(widget.film, _frame, fit),
          ),
        );
      },
    );
  }
}

/// While the chat room gets ready: the last picture of the film, still alive.
class ConversationFilmLoading extends StatelessWidget {
  const ConversationFilmLoading({super.key, required this.film});

  final ConversationFilm film;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3DF),
      body: FilmPhoneFrame(
          builder: (context) => Stack(
                fit: StackFit.expand,
                children: [
                  ConversationFilmRoom(
                    film: film,
                    characterState: ChatCharacterState.idle,
                  ),
                  const ConversationLoadingPill(),
                ],
              )),
    );
  }
}

class ConversationLoadingPill extends StatelessWidget {
  const ConversationLoadingPill({super.key});

  @override
  Widget build(BuildContext context) {
    // The chat is ready before its scene; this is only for one that got lost.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 3000),
      curve: const Interval(.9, 1),
      builder: (_, v, child) => Opacity(opacity: v, child: child),
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.only(bottom: 28),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: const ShapeDecoration(
              color: Color(0xF5FFFDF6),
              shape: StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Color(0xFFC98A00)),
                ),
                const SizedBox(width: 10),
                Text(
                  'กำลังเตรียมห้องสนทนา...',
                  style: AppTheme.thai(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF3A241B)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
