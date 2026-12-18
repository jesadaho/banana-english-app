import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../domain/clip_models.dart';
import 'web_iframe_block_stub.dart'
    if (dart.library.js_interop) 'web_iframe_block_web.dart';

/// One player API for both sources (YouTube embed, or a direct mp4 such as
/// VOA): play one sentence and stop at its end, loop, speed, and a polled
/// position the transcript follows.
abstract class ClipPlayback extends ChangeNotifier {
  ClipPlayback() {
    _poll = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
    // App to the background (screen off, home, app switch): the OS pauses
    // the video but our `playing` stayed true, so ▶ still showed ⏸ on return.
    // Pause through the app instead — state, buttons and the sentence
    // deadline stay in step. On return the learner taps ▶ again.
    _life = AppLifecycleListener(
      onStateChange: (state) {
        if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
          if (playing && !_disposed) unawaited(pause());
        }
      },
    );
  }

  late final AppLifecycleListener _life;

  /// Voice clips: the scene picked in Transcript (null = whole clip). When
  /// it has played to its end the voice card offers [onReplayScene] /
  /// [onNextScene] (set by the player screen).
  ClipScene? focusScene;
  VoidCallback? onReplayScene;
  VoidCallback? onNextScene;

  /// Copy language for labels drawn by [buildView].
  bool english = false;

  factory ClipPlayback.forClip(
    ClipCard clip, {
    List<ClipStill> stills = const [],
    List<ClipScene> scenes = const [],
  }) {
    if (clip.isAudioOnly) {
      return _AudioFilePlayback(
        clip.videoUrl,
        durationSec: clip.durationSec,
        stills: stills,
        scenes: scenes,
      );
    }
    if (clip.isDirectVideo) {
      return _VideoFilePlayback(
        clip.videoUrl,
        // Banana Original opens on its cover until the first frame plays.
        posterUrl: clip.isBananaOriginal ? clip.thumbnailUrl : '',
      );
    }
    return _YoutubePlayback(clip.youtubeId);
  }

  /// Scrub the timeline (Watch / voice player). Clears any sentence stop.
  Future<void> seekToMs(int ms) async {
    _until = null;
    _deadline = null;
    _seekGen++;
    _reachedStart = true;
    _seekFromMs = positionMs;
    _seekTargetMs = ms.clamp(0, 1 << 31);
    positionMs = _seekTargetMs;
    notifyListeners();
    await _seek(_seekTargetMs / 1000);
  }

  Timer? _poll;

  int positionMs = 0;
  bool playing = false;
  double rate = 1.0;
  bool loop = false;

  /// Stop (or loop back) when the position passes this sentence's end.
  ClipSentence? _until;

  /// The sentence being played to its end (null = free play / stopped).
  ClipSentence? get playingSentence => playing ? _until : null;

  /// Bumps when a sentence finishes playing to its end.
  int finishedCount = 0;

  /// The player can take commands (YouTube embed loaded / video initialised).
  /// The Watch ▶ stays disabled until then. Notifies when it flips to true.
  bool get ready => true;

  bool _disposed = false;

  /// For async callbacks that can land after the screen closed.
  void _notifyIfAlive() {
    if (!_disposed) notifyListeners();
  }

  // ---- per source
  Widget buildView();
  Future<double> _currentSeconds();

  /// What the player itself says (true = playing / buffering, false =
  /// paused / ended), or null if unknown. Lets a pause done in the embedded
  /// player (YouTube's own tap target) reach the app — back button, ▶ icons.
  Future<bool?> _reportedPlaying() async => null;
  Future<void> _seek(double seconds);
  Future<void> _play();
  Future<void> _pause();
  Future<void> _setRate(double value);
  Future<void> _close();

  /// True once the player reports a position near the current sentence.
  /// Until then the end-of-sentence check is off: right after a seek the
  /// player can still report the OLD position (e.g. far past this line).
  bool _reachedStart = true;
  DateTime _seekAt = DateTime.now();

  /// Position when the latest seek was issued — used to ignore stale reads
  /// that are still sitting at the pre-seek spot (mid-line / end of previous).
  int _seekFromMs = 0;

  /// Target line start for the in-flight seek (free play or sentence play).
  int _seekTargetMs = 0;

  /// Seek / replay in flight — transcript must not treat a stale end-of-clip
  /// position as "past the last line" and pause us again.
  bool get seekPending => !_reachedStart;

  /// Wall-clock safety net: stop by this time even if the player's
  /// position reports are slow or stale. Only applies after [_reachedStart].
  DateTime? _deadline;
  bool _ticking = false;

  /// Bumped on every seek: a position read that started before the seek is
  /// stale (it's where the player WAS, e.g. the end of the line) and ignored.
  int _seekGen = 0;

  Future<void> _tick() async {
    if (_ticking) return; // a slow currentTime call must not overlap
    _ticking = true;
    try {
      final until = _until;
      final deadline = _deadline;
      // Don't time out before the seek has landed — otherwise auto-play of
      // the next dictation line dies silently while YouTube is still seeking.
      if (until != null &&
          playing &&
          _reachedStart &&
          deadline != null &&
          DateTime.now().isAfter(deadline)) {
        await _finish(until);
        return;
      }
      final gen = _seekGen;
      final ms = ((await _currentSeconds()
                  .timeout(const Duration(milliseconds: 800))) *
              1000)
          .round();
      if (gen != _seekGen) return; // read raced a seek
      if (!_reachedStart) {
        final targetMs = (_seekTargetMs - 120).clamp(0, 1 << 31);
        final stillAtOldSpot =
            (ms - _seekFromMs).abs() < 250 && (ms - targetMs).abs() > 900;
        final nearStart = !stillAtOldSpot &&
            ms >= targetMs - 500 &&
            ms <= targetMs + 1000 &&
            (until == null || ms < until.endMs);
        if (nearStart) {
          _reachedStart = true;
          if (ms != positionMs) {
            positionMs = ms;
            notifyListeners();
          }
        } else {
          // Keep the optimistic cursor; do not publish the stale end position
          // (that would flip transcript CC back and auto-pause a replay).
          if (DateTime.now().difference(_seekAt) >
              const Duration(milliseconds: 400)) {
            await _seek(targetMs / 1000);
            _seekAt = DateTime.now();
          }
          await _syncPlayingFromPlayer();
          return;
        }
      } else if (ms != positionMs) {
        positionMs = ms;
        notifyListeners();
      }
      await _syncPlayingFromPlayer();
      if (until == null || !playing || _until != until) return;
      if (gen != _seekGen) return;
      if (ms >= until.endMs) await _finish(until);
    } catch (_) {
      // Player not ready yet / slow reply.
    } finally {
      _ticking = false;
    }
  }

  Future<void> _finish(ClipSentence until) async {
    if (loop) {
      await _seekToStart(until);
      return;
    }
    _until = null;
    _deadline = null;
    await pause();
    finishedCount++;
    notifyListeners();
  }

  Future<void> _seekToStart(ClipSentence s, {bool resetDeadline = true}) async {
    _seekGen++;
    _reachedStart = false;
    _seekFromMs = positionMs;
    _seekTargetMs = s.startMs;
    _seekAt = DateTime.now();
    final setDeadline = resetDeadline || _deadline == null;
    // Small lead-in: timings are rarely frame-exact.
    await _seek(((s.startMs - 120).clamp(0, 1 << 31)) / 1000);
    // Start the clocks after the seek went out: on a first tap the seek
    // waits for the YouTube embed to load, which can take seconds.
    _seekAt = DateTime.now();
    if (setDeadline) {
      final lenMs = (s.endMs - s.startMs).clamp(0, 1 << 31);
      _deadline = _seekAt.add(Duration(
        milliseconds: (lenMs / (rate <= 0 ? 1 : rate)).round() + 2500,
      ));
    }
    // Optimistic cursor so transcript CC jumps before the player reports.
    if (positionMs != s.startMs) {
      positionMs = s.startMs;
      notifyListeners();
    }
  }

  Future<void> playSentence(ClipSentence s, {double? speed}) async {
    _until = s;
    _reachedStart = false; // before any await: the poller must not stop us
    if (speed != null) await setRate(speed);
    // Always pause first so replay / auto-next can't race an in-flight
    // pause from the previous line (YouTube otherwise resumes mid-spot).
    await pause();
    if (!identical(_until, s)) return;
    // Seek BEFORE and AFTER starting playback: on iOS a seek sent to a
    // paused (or just-ended) YouTube player is often dropped, and playVideo
    // then resumes from the old spot. A seek while playing always lands.
    await _seekToStart(s);
    await play();
    if (!identical(_until, s)) return; // something newer took over
    await _seekToStart(s);
  }

  /// Free play from [s] (transcript tab) without stopping at its end.
  Future<void> playFrom(ClipSentence s) async {
    _until = loop ? s : null;
    // Same pause → seek → play → seek path as [playSentence]: a seek on an
    // ended YouTube player is often dropped, and a stale end-of-clip read
    // must not overwrite the optimistic start cursor.
    await pause();
    await _seekToStart(s);
    if (!loop) _deadline = null;
    if (loop ? !identical(_until, s) : _until != null) return;
    await play();
    if (loop && !identical(_until, s)) return;
    if (!loop && _until != null) return;
    await _seekToStart(s, resetDeadline: false);
    if (!loop) _deadline = null;
  }

  /// Keep playing but stop at the end of [s] (Auto-play switched off
  /// mid-line). No seek, no wall-clock deadline.
  void stopAtEndOf(ClipSentence s) {
    if (loop) return;
    _until = s;
    _reachedStart = true;
    _deadline = null;
  }

  /// Bumped by every play()/pause() call. A pause that was started BEFORE a
  /// newer play (e.g. "pause, then play the next line" when changing lines)
  /// can finish after it; without this it would flip `playing` to false
  /// while the video runs, and the end-of-line stop would never fire.
  int _op = 0;

  /// Last time the app itself said play / pause: the player's own state lags
  /// a moment behind, so it isn't trusted right after.
  DateTime _lastOpAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> _syncPlayingFromPlayer() async {
    if (DateTime.now().difference(_lastOpAt) < const Duration(milliseconds: 1500)) {
      return;
    }
    bool? reported;
    try {
      reported = await _reportedPlaying().timeout(const Duration(milliseconds: 600));
    } catch (_) {
      return;
    }
    if (reported == null || reported == playing) {
      _pausedReports = 0;
      return;
    }
    // "Paused" must hold for two reads in a row: YouTube flickers through
    // paused / buffering right after a seek, and acting on one read stopped
    // a line that had just started.
    if (!reported && ++_pausedReports < 2) return;
    _pausedReports = 0;
    playing = reported;
    if (!reported) _deadline = null;
    notifyListeners();
  }

  int _pausedReports = 0;

  Future<void> play() async {
    _lastOpAt = DateTime.now();
    final my = ++_op;
    playing = true;
    notifyListeners();
    await _play();
    if (my != _op) return;
    // _play() may have waited for the player to load; the player's own
    // "paused" reports from before that must not flip us back off.
    _lastOpAt = DateTime.now();
  }

  Future<void> pause() async {
    _lastOpAt = DateTime.now();
    final my = ++_op;
    _deadline = null; // a resumed line relies on the position check only
    playing = false;
    notifyListeners();
    await _pause();
    if (my != _op) return;
  }

  Future<void> setRate(double value) async {
    rate = value;
    await _setRate(value);
    notifyListeners();
  }

  void setLoop(bool on, {ClipSentence? sentence}) {
    loop = on;
    _until = on ? sentence : null;
    _deadline = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _life.dispose();
    _poll?.cancel();
    unawaited(_close());
    super.dispose();
  }
}

class _YoutubePlayback extends ClipPlayback {
  _YoutubePlayback(String youtubeId)
      : controller = YoutubePlayerController.fromVideoId(
          videoId: youtubeId,
          autoPlay: false,
          params: const YoutubePlayerParams(
            // App buttons own play/seek — YouTube's chrome desyncs sentence
            // playback (dictation auto-next / replay) when tapped.
            showControls: false,
            // No info cards / annotations over the video either.
            showVideoAnnotations: false,
            showFullscreenButton: false,
            enableCaption: false,
            strictRelatedVideos: true,
            playsInline: true,
          ),
        ) {
    _ready = _waitUntilReady();
    // WebView default is white: show black while the player loads.
    if (!kIsWeb) {
      unawaited(
        controller.webViewController
            .setBackgroundColor(Colors.black)
            .catchError((_) {}),
      );
    }
  }

  final YoutubePlayerController controller;

  /// Completes once the embed can take commands. playVideo / seekTo sent
  /// before that are dropped by YouTube, so a ▶ tapped while the embed was
  /// still loading did nothing.
  late final Future<void> _ready;
  bool _isReady = false;

  @override
  bool get ready => _isReady;

  Future<void> _waitUntilReady() async {
    await _pollUntilReady();
    _notifyIfAlive(); // ▶ enabled
  }

  Future<void> _pollUntilReady() async {
    final deadline = DateTime.now().add(const Duration(seconds: 15));
    while (!_isReady && DateTime.now().isBefore(deadline)) {
      if (controller.value.playerState != PlayerState.unknown) {
        _isReady = true;
        break;
      }
      try {
        // getDuration answers > 0 once the cued video is loaded.
        final d = await controller.duration.timeout(const Duration(milliseconds: 800));
        if (d > 0) {
          _isReady = true;
          break;
        }
      } catch (_) {
        // Bridge not up yet.
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    _isReady = true; // give up waiting; commands go out as before
  }

  Future<void> _whenReady() =>
      _isReady ? Future<void>.value() : _ready;

  @override
  Widget buildView() {
    // Web: let taps over the video reach the app (see blockYoutubeIframePointer).
    // The iframe appears a moment after the first frame, so try a few times.
    // iOS / Android: same idea inside the WebView page. YouTube's own tap
    // (play / pause on the video) went around the app's state, so the app's
    // ▶ / ⏸ and the back button got out of step with the video.
    for (final ms in const [300, 1000, 2500]) {
      Future<void>.delayed(
        Duration(milliseconds: ms),
        kIsWeb ? blockYoutubeIframePointer : _blockNativeTaps,
      );
    }
    return YoutubePlayer(
      controller: controller,
      aspectRatio: 16 / 9,
      // Without this the widget paints the WebView in the theme's surface
      // colour (cream) after the first frame, over our black.
      backgroundColor: Colors.black,
    );
  }

  @override
  Future<double> _currentSeconds() => controller.currentTime;

  /// Native only: `pointer-events: none` on the YouTube iframe inside the
  /// WebView page, so taps on the video can't play / pause it behind the
  /// app's back. All play / pause goes through the app's buttons.
  Future<void> _blockNativeTaps() async {
    if (kIsWeb) return;
    try {
      await controller.webViewController.runJavaScript(
        "document.querySelectorAll('iframe').forEach(function(f){"
        "f.style.pointerEvents='none';});",
      );
    } catch (_) {
      // Page not loaded yet / disposed.
    }
  }

  @override
  Future<bool?> _reportedPlaying() async {
    switch (await controller.playerState) {
      case PlayerState.playing:
      case PlayerState.buffering:
        return true;
      case PlayerState.paused:
      case PlayerState.ended:
      case PlayerState.cued:
        return false;
      default:
        return null;
    }
  }

  @override
  Future<void> _seek(double seconds) async {
    await _whenReady();
    final t = seconds.toStringAsFixed(2);
    if (kIsWeb) {
      // youtube_player_iframe 6.0.2 on web runs commands through a parser
      // that JSON-decodes the argument list, so `seekTo(3.0, true)` (what
      // controller.seekTo sends) fails silently and the video never moves.
      // A single argument parses fine.
      await controller.currentTime; // waits until the player is ready
      await controller.webViewController.runJavaScript('player.seekTo($t);');
      return;
    }
    await controller.seekTo(seconds: double.parse(t), allowSeekAhead: true);
  }

  @override
  Future<void> _play() async {
    await _whenReady();
    await controller.playVideo();
    // The iframe exists for sure once playback starts.
    unawaited(_blockNativeTaps());
    // The captions module loads once playback starts (and on the user's
    // YouTube CC preference), so switch it off right after — and once more a
    // moment later. On-screen CC would give away the dictation answers.
    unawaited(_hideCaptions());
    unawaited(Future<void>.delayed(
      const Duration(milliseconds: 900),
      _hideCaptions,
    ));
  }

  Future<void> _hideCaptions() async {
    // One call per command, double quotes: the web bridge only accepts
    // `player.fn(<json>)` (no try/catch blocks, no multiple statements).
    const cmds = [
      'player.unloadModule("captions");',
      'player.unloadModule("cc");',
    ];
    for (final js in cmds) {
      try {
        await controller.webViewController.runJavaScript(js);
      } catch (_) {
        // Module not loaded / player disposed.
      }
    }
  }


  @override
  Future<void> _pause() => controller.pauseVideo();

  @override
  Future<void> _setRate(double value) => controller.setPlaybackRate(value);

  @override
  Future<void> _close() => controller.close();
}

class _VideoFilePlayback extends ClipPlayback {
  _VideoFilePlayback(String url, {this.posterUrl = ''})
      : controller = VideoPlayerController.networkUrl(Uri.parse(url)) {
    _ready = controller.initialize().whenComplete(() {
      _initDone = true;
      _notifyIfAlive();
    });
  }

  final VideoPlayerController controller;
  final String posterUrl;
  late final Future<void> _ready;
  bool _initDone = false;

  /// Cover stays up until playback actually starts, so the watch page
  /// doesn't open on a black decoder.
  bool _posterDismissed = false;

  void _dismissPoster() {
    if (_posterDismissed || posterUrl.isEmpty) return;
    _posterDismissed = true;
    _notifyIfAlive();
  }

  @override
  bool get ready => _initDone;

  @override
  Widget buildView() {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: Colors.black,
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final showPoster = posterUrl.isNotEmpty && !_posterDismissed;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (value.isInitialized)
                  Center(
                    child: AspectRatio(
                      aspectRatio: value.aspectRatio,
                      // Display-only — play/seek come from the phrase controls.
                      child: VideoPlayer(controller),
                    ),
                  ),
                if (showPoster)
                  CachedNetworkImage(
                    imageUrl: posterUrl,
                    fit: BoxFit.cover,
                    fadeInDuration: Duration.zero,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                if (!value.isInitialized && !showPoster)
                  const Center(child: CircularProgressIndicator()),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Future<double> _currentSeconds() async {
    // Keep `playing` honest when the video ends or is paused by the system.
    final v = controller.value;
    if (v.isInitialized && v.isPlaying) _dismissPoster();
    if (playing && v.isInitialized && !v.isPlaying && !v.isBuffering) {
      playing = false;
      notifyListeners();
    }
    return v.position.inMilliseconds / 1000;
  }

  @override
  Future<void> _seek(double seconds) async {
    await _ready;
    await controller.seekTo(Duration(milliseconds: (seconds * 1000).round()));
  }

  @override
  Future<void> _play() async {
    await _ready;
    await controller.play();
  }

  @override
  Future<void> _pause() => controller.pause();

  @override
  Future<void> _setRate(double value) async {
    await _ready;
    await controller.setPlaybackSpeed(value);
  }

  @override
  Future<void> _close() => controller.dispose();
}

/// MP3 (or other audio URL) — voice player; photograph stills when provided.
class _AudioFilePlayback extends _VideoFilePlayback {
  _AudioFilePlayback(
    super.url, {
    this.durationSec = 0,
    this.stills = const [],
    this.scenes = const [],
  });

  final int durationSec;
  final List<ClipStill> stills;

  /// Mini scenes: label + ticks on the timeline (voice clips without photos).
  final List<ClipScene> scenes;

  /// Scene change while playing → the card glows for a moment.
  int? _lastSceneIdx;
  DateTime _glowUntil = DateTime.fromMillisecondsSinceEpoch(0);

  void _noteScene(ClipScene? scene) {
    final idx = scene?.index;
    if (idx == _lastSceneIdx) return;
    final changed = _lastSceneIdx != null && playing;
    _lastSceneIdx = idx;
    if (!changed) return;
    _glowUntil = DateTime.now().add(const Duration(milliseconds: 700));
    Future<void>.delayed(const Duration(milliseconds: 750), _notifyIfAlive);
  }

  static const _card = Color(0xFF1A1A1A);
  static const _track = Color(0xFF3A3A3C);

  ClipStill? _stillAt(int posMs) {
    if (stills.isEmpty) return null;
    ClipStill? hit;
    for (final s in stills) {
      if (posMs >= s.startMs) hit = s;
    }
    return hit ?? stills.first;
  }

  @override
  Widget buildView() {
    // Fixed aspect box so the hidden VideoPlayer cannot blow up layout.
    // Every voice clip (photo or not): same 16:9 box as video clips, so the
    // transcript keeps its room.
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Decoder only — never participates in sizing.
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0,
                  child: ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      if (!value.isInitialized) {
                        return const SizedBox.shrink();
                      }
                      return VideoPlayer(controller);
                    },
                  ),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: this,
              builder: (context, _) {
                return ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: controller,
                  builder: (context, value, _) {
                    if (!value.isInitialized) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    }
                    final totalMs = value.duration.inMilliseconds > 0
                        ? value.duration.inMilliseconds
                        : (durationSec * 1000).clamp(0, 1 << 31);
                    final posMs = positionMs.clamp(0, totalMs);
                    final progress = totalMs <= 0
                        ? 0.0
                        : (posMs / totalMs).clamp(0.0, 1.0);
                    final still = _stillAt(posMs);
                    // Photo clips show the still only; the wave is for
                    // voice clips without a picture.
                    final wavePill = _VoiceWavePill(active: playing);
                    final scene =
                        still == null ? clipSceneAt(scenes, posMs) : null;
                    _noteScene(scene);
                    final glow = DateTime.now().isBefore(_glowUntil);
                    final focus = focusScene;
                    final sceneEnded = focus != null &&
                        scene?.index == focus.index &&
                        !playing &&
                        !seekPending &&
                        posMs >= focus.endMs - 250;

                    final media = still != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ColoredBox(
                              color: const Color(0xFF111111),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 450),
                                    switchInCurve: Curves.easeInOut,
                                    switchOutCurve: Curves.easeInOut,
                                    transitionBuilder: (child, anim) {
                                      return FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      );
                                    },
                                    child: Image.network(
                                      still.imageUrl,
                                      key: ValueKey(still.id),
                                      // Fit the height, never crop (side bars ok).
                                      fit: BoxFit.contain,
                                      width: double.infinity,
                                      height: double.infinity,
                                      gaplessPlayback: true,
                                      errorBuilder: (_, __, ___) =>
                                          const ColoredBox(
                                        color: Color(0xFF2C2C2E),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: scene == null
                                ? Center(child: wavePill)
                                : _VoiceSceneStage(
                                    scene: scene,
                                    english: english,
                                    ended: sceneEnded,
                                    wave: wavePill,
                                    onReplay: onReplayScene,
                                    onNext: onNextScene,
                                  ),
                          );

                    return Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        decoration: BoxDecoration(
                          color: _card,
                          borderRadius: BorderRadius.circular(18),
                          // New scene: a short yellow glow (no sound).
                          boxShadow: glow
                              ? const [
                                  BoxShadow(
                                    color: Color(0xFFFFD93D),
                                    spreadRadius: 2,
                                  ),
                                  BoxShadow(
                                    color: Color(0x59FFD93D),
                                    blurRadius: 24,
                                  ),
                                ]
                              : const [],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                          child: Column(
                            children: [
                              Expanded(child: media),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3,
                                  activeTrackColor: Colors.white70,
                                  inactiveTrackColor: _track,
                                  thumbColor: Colors.white,
                                  overlayColor:
                                      Colors.white.withValues(alpha: 0.12),
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 6,
                                  ),
                                  overlayShape:
                                      const RoundSliderOverlayShape(
                                    overlayRadius: 14,
                                  ),
                                ),
                                child: _SceneTicks(
                                  scenes: scenes,
                                  focus: focusScene,
                                  totalMs: totalMs,
                                  posMs: posMs,
                                  slider: Slider(
                                  value: progress,
                                  onChanged: totalMs <= 0
                                      ? null
                                      : (v) {
                                          positionMs =
                                              (v * totalMs).round();
                                          notifyListeners();
                                        },
                                  onChangeEnd: totalMs <= 0
                                      ? null
                                      : (v) {
                                          unawaited(
                                            seekToMs(
                                              (v * totalMs).round(),
                                            ),
                                          );
                                        },
                                  ),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(4, 0, 4, 4),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _fmtMs(posMs),
                                      style: const TextStyle(
                                        color: Color(0xFFAEAEB2),
                                        fontSize: 12,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    if (focus != null && still == null)
                                      Text(
                                        '${english ? 'Scene' : 'ฉาก'} '
                                        '${focus.index + 1}: '
                                        '${_fmtMs(focus.startMs)} – '
                                        '${_fmtMs(focus.endMs)}',
                                        style: const TextStyle(
                                          color: Color(0xFFFFD93D),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    Text(
                                      _fmtMs(totalMs),
                                      style: const TextStyle(
                                        color: Color(0xFFAEAEB2),
                                        fontSize: 12,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _fmtMs(int ms) {
    final totalSec = (ms / 1000).floor().clamp(0, 24 * 3600);
    final m = totalSec ~/ 60;
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// Full-width rounded pill with a voice-like equalizer while audio plays.
///
/// Each bar mixes two sines with its own speeds and phases (seeded, so the
/// pattern is stable), shaped by a centre-heavy envelope. Speeds are whole
/// cycles per [_loop] so the repeat has no seam. Play/pause eases the
/// amplitude in/out instead of snapping; the ticker stops when idle.
class _VoiceWavePill extends StatefulWidget {
  const _VoiceWavePill({required this.active});

  final bool active;

  @override
  State<_VoiceWavePill> createState() => _VoiceWavePillState();
}

class _VoiceWavePillState extends State<_VoiceWavePill>
    with TickerProviderStateMixin {
  static const _loop = Duration(seconds: 10);
  static const _maxBars = 40;

  late final AnimationController _clock =
      AnimationController(vsync: this, duration: _loop);
  late final AnimationController _amp = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: widget.active ? 1 : 0,
  );

  // Per bar: two speeds (cycles per loop) and two phases.
  late final List<(int, int, double, double)> _bars = () {
    final r = math.Random(7);
    return [
      for (var i = 0; i < _maxBars; i++)
        (
          11 + r.nextInt(14),
          23 + r.nextInt(19),
          r.nextDouble() * math.pi * 2,
          r.nextDouble() * math.pi * 2,
        ),
    ];
  }();

  @override
  void initState() {
    super.initState();
    if (widget.active) _clock.repeat();
    _amp.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) _clock.stop();
    });
  }

  @override
  void didUpdateWidget(_VoiceWavePill old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    if (widget.active) {
      if (!_clock.isAnimating) _clock.repeat();
      _amp.forward();
    } else {
      _amp.reverse();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _amp.dispose();
    super.dispose();
  }

  double _barHeight(int i, int count, double t, double amp) {
    const minH = 4.0;
    const maxH = 22.0;
    // Resting shape: gentle hills, like a paused voice memo.
    final rest = 0.25 + 0.2 * math.sin(i * 0.9).abs();
    // Centre bars move more than the edges.
    final x = count <= 1 ? 0.5 : i / (count - 1);
    final envelope = 0.45 + 0.55 * math.sin(math.pi * x);
    final (f1, f2, p1, p2) = _bars[i % _maxBars];
    final a = 0.5 + 0.5 * math.sin(t * f1 + p1);
    final b = 0.5 + 0.5 * math.sin(t * f2 + p2);
    final live = (0.15 + 0.85 * a * (0.55 + 0.45 * b)) * envelope;
    final level = rest + (live - rest) * amp;
    return minH + (maxH - minH) * level.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xE61C1C1E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: SizedBox(
        height: 22,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const barW = 3.0;
            final count =
                (constraints.maxWidth / 7).floor().clamp(16, _maxBars);
            return AnimatedBuilder(
              animation: Listenable.merge([_clock, _amp]),
              builder: (context, _) {
                final t = _clock.value * math.pi * 2;
                final amp = Curves.easeOut.transform(_amp.value);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: Center(
                          child: Container(
                            width: barW,
                            height: _barHeight(i, count, t, amp),
                            decoration: BoxDecoration(
                              color: Color.lerp(
                                const Color(0x99FFD93D),
                                const Color(0xFFFFD93D),
                                amp,
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Timeline marks where each scene starts (passed = yellow), plus the
/// picked scene's span. Drawn under the slider, same 14 px inset as its track.
class _SceneTicks extends StatelessWidget {
  const _SceneTicks({
    required this.scenes,
    required this.focus,
    required this.totalMs,
    required this.posMs,
    required this.slider,
  });

  final List<ClipScene> scenes;
  final ClipScene? focus;
  final int totalMs;
  final int posMs;
  final Widget slider;

  static const _inset = 14.0;

  @override
  Widget build(BuildContext context) {
    if (scenes.isEmpty || totalMs <= 0) return slider;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = (constraints.maxWidth - _inset * 2).clamp(0.0, double.infinity);
        double x(int ms) => _inset + w * (ms / totalMs).clamp(0.0, 1.0);
        final f = focus;
        return Stack(
          alignment: Alignment.center,
          children: [
            if (f != null)
              Positioned(
                left: x(f.startMs),
                width: (x(f.endMs) - x(f.startMs)).clamp(0.0, double.infinity),
                child: IgnorePointer(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: const Color(0x99FFD93D),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            slider,
            for (final s in scenes.skip(1))
              Positioned(
                left: x(s.startMs) - 1,
                child: IgnorePointer(
                  child: Container(
                    width: 2,
                    height: 10,
                    decoration: BoxDecoration(
                      color: posMs >= s.startMs
                          ? const Color(0xFFFFD93D)
                          : const Color(0xFF8E8E93),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Voice clip without photos: "ฉาก 2 / 4 · title" over the wave; at the end
/// of a picked scene: ฟังซ้ำ / ฉากถัดไป instead of the wave.
class _VoiceSceneStage extends StatelessWidget {
  const _VoiceSceneStage({
    required this.scene,
    required this.english,
    required this.ended,
    required this.wave,
    this.onReplay,
    this.onNext,
  });

  final ClipScene scene;
  final bool english;
  final bool ended;
  final Widget wave;
  final VoidCallback? onReplay;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final n = '${scene.index + 1} / ${scene.count}';
    final kicker = ended
        ? (english ? 'End of scene $n' : 'จบฉาก $n')
        : (english ? 'Scene $n' : 'ฉาก $n');
    final label = AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.25), end: Offset.zero)
              .animate(anim),
          child: child,
        ),
      ),
      child: Column(
        key: ValueKey('${scene.index}-$ended'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            kicker,
            style: TextStyle(
              color: ended ? const Color(0xFFAEAEB2) : const Color(0xFFFFD93D),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            scene.chapter.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
    final next = scene.isLast
        ? (english ? 'Play all' : 'ฟังทั้งหมด')
        : (english ? 'Next scene' : 'ฉากถัดไป');
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            label,
            const SizedBox(height: 12),
            if (ended)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    onPressed: onReplay,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: const Color(0xFF2C2C2E),
                      side: const BorderSide(color: Color(0xFF48484A)),
                      minimumSize: const Size(0, 44),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: Text(english ? 'Replay' : 'ฟังซ้ำ'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD93D),
                      foregroundColor: const Color(0xFF3B2A20),
                      minimumSize: const Size(0, 44),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: Text(next),
                  ),
                ],
              )
            else
              SizedBox(width: 280, child: wave),
          ],
        ),
      ),
    );
  }
}
