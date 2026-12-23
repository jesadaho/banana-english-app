import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../ui_v2/presentation/ui_v2_chrome.dart';
import 'conversation_film.dart';
import 'film_stage.dart';

/// The scene before the chat. It stops until the learner taps (a high five, a
/// toast, the last jigsaw piece), then [onDone] opens the chat, where the
/// same character is waiting.
class ConversationFilmScreen extends StatefulWidget {
  const ConversationFilmScreen({
    super.key,
    required this.film,
    required this.onDone,
    this.playing = true,
    this.onReady,
  }) : _ending = false;

  /// The scene after the chat (Minnie and John).
  const ConversationFilmScreen._ending({
    required this.film,
    required this.onDone,
  })  : playing = true,
        onReady = null,
        _ending = true;

  final ConversationFilm film;
  final VoidCallback onDone;

  /// False behind the loading page: the scene waits at its first picture.
  final bool playing;

  /// Picture and sound are there; the scene can play.
  final VoidCallback? onReady;

  final bool _ending;

  @override
  State<ConversationFilmScreen> createState() => _ConversationFilmScreenState();
}

/// Plays the closing scene over the chat room; completes when it is left.
Future<void> showConversationFilmEnding(
  BuildContext context,
  ConversationFilm film,
) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 260),
    transitionBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, __) => PopScope(
      canPop: false,
      child: ConversationFilmScreen._ending(
        film: film,
        onDone: () => Navigator.of(context).pop(),
      ),
    ),
  );
}

class _ConversationFilmScreenState extends State<ConversationFilmScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _frame = FilmFrame();
  final _story = AudioPlayer();
  final _tapSound = AudioPlayer();
  late final Ticker _ticker;

  Duration _last = Duration.zero;
  bool _running = false;
  bool _still = false;
  bool _prepared = false;
  bool _left = false;
  bool _canGoOn = false;
  late bool _holding = !widget.playing;
  late final Future<void> _sound = _loadSound();

  ConversationFilm get _film => widget.film;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ConversationFilm.retain();
    _ticker = createTicker(_tick);
    if (widget._ending) {
      // The chat is over: the character is in the chat position already.
      _frame
        ..t = _film.wait + 10
        ..tap = 10
        ..end = 0;
      ConversationFilm.endingShown = true;
    }
    _film.resetPose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_prepared) return;
    _prepared = true;
    unawaited(_begin());
  }

  @override
  void didUpdateWidget(ConversationFilmScreen old) {
    super.didUpdateWidget(old);
    if (_holding && widget.playing) unawaited(_play());
  }

  Future<void> _begin() async {
    if (!_holding) return _play();
    await _sound;
    if (mounted) widget.onReady?.call();
  }

  Future<void> _loadSound() async {
    final story = _film.sound(widget._ending ? 'ending' : 'intro');
    final tap = widget._ending
        ? (_film == ConversationFilm.minnie ? 'keep' : null)
        : 'tap';
    // Sound first, so picture and voice start together; never wait long.
    try {
      await Future.wait([
        _story.setSource(AssetSource(story)),
        if (tap != null) _tapSound.setSource(AssetSource(_film.sound(tap))),
      ]).timeout(const Duration(seconds: 2));
    } catch (e) {
      debugPrint('Conversation film sound failed: $e');
    }
  }

  Future<void> _play() async {
    await _sound;
    if (!mounted || _left) return;
    if (_holding) setState(() => _holding = false);
    if (_still && !widget._ending) {
      _frame.t = _film.wait;
    } else {
      try {
        await _story.resume().timeout(const Duration(seconds: 1));
      } catch (e) {
        debugPrint('Conversation film sound failed: $e');
      }
      if (!mounted || _left) return;
    }
    _running = true;
    unawaited(_ticker.start());
  }

  void _tick(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (!_running) return;
    if (_frame.broken) return _leave();
    _frame.t += dt;
    if (_frame.tap >= 0) _frame.tap += dt;
    if (_frame.end >= 0) _frame.end += dt;
    if (_frame.kept >= 0) _frame.kept += dt;
    if (widget._ending) {
      final done = _film == ConversationFilm.minnie
          ? _frame.kept > 1.6
          : _frame.end > _film.endingRest;
      if (done && !_canGoOn) setState(() => _canGoOn = true);
    } else if (_frame.tap > _film.chat - .45) {
      _film.step(dt, _frame.t, FilmPose.idle);
      if (_frame.tap > _film.chat + .35) _leave();
    }
    _frame.show();
  }

  void _onTap(Offset p) {
    if (_holding) return;
    if (widget._ending) {
      if (_film != ConversationFilm.minnie ||
          _frame.kept >= 0 ||
          _frame.end < _film.endingRest - .1 ||
          !ConversationFilm.isKeepTarget(p)) {
        return;
      }
      _frame.kept = 0;
    } else {
      if (_frame.tap >= 0 ||
          _frame.t < _film.wait - .2 ||
          !_film.isTapTarget(p)) {
        return;
      }
      _frame.tap = 0;
    }
    unawaited(HapticFeedback.mediumImpact());
    unawaited(_tapSound.resume().catchError((Object e) {
      debugPrint('Conversation film sound failed: $e');
    }));
  }

  void _leave() {
    if (_left) return;
    _left = true;
    if (!widget._ending) _film.settle(_frame.t);
    unawaited(_story.stop().catchError((_) {}));
    widget.onDone();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_ticker.isActive || _left) return;
    final active = state == AppLifecycleState.resumed;
    if (active == _running) return;
    _running = active;
    for (final player in [_story, _tapSound]) {
      if (!active && player.state == PlayerState.playing) {
        unawaited(player.pause());
      } else if (active && player.state == PlayerState.paused) {
        unawaited(player.resume());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _frame.dispose();
    unawaited(_story.dispose());
    unawaited(_tapSound.dispose());
    if (widget._ending) ConversationFilm.endingShown = false;
    ConversationFilm.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF3DF),
      body: FilmPhoneFrame(
          builder: (context) => Stack(
                fit: StackFit.expand,
                children: [
                  FilmScreenStage(film: _film, frame: _frame, onTap: _onTap),
                  if (_holding)
                    const SizedBox.shrink()
                  else if (!_canGoOn)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                          child: _SkipButton(onPressed: _leave),
                        ),
                      ),
                    )
                  else
                    SafeArea(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: UiV2PrimaryButton(
                                label: 'ต่อไป', onPressed: _leave),
                          ),
                        ),
                      ),
                    ),
                ],
              )),
    );
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: const Color(0xCCFFFDF6),
        foregroundColor: const Color(0xFF3A241B),
        minimumSize: const Size(56, 44),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: const StadiumBorder(),
      ),
      child: Text('ข้าม',
          style: AppTheme.thai(fontSize: 15, fontWeight: FontWeight.w600)),
    );
  }
}
