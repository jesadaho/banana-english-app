import 'dart:async';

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
  }

  factory ClipPlayback.forClip(ClipCard clip) => clip.isDirectVideo
      ? _VideoFilePlayback(clip.videoUrl)
      : _YoutubePlayback(clip.youtubeId);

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

  Future<void> _waitUntilReady() async {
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
  _VideoFilePlayback(String url)
      : controller = VideoPlayerController.networkUrl(Uri.parse(url)) {
    _ready = controller.initialize().then((_) => notifyListeners());
  }

  final VideoPlayerController controller;
  late final Future<void> _ready;

  @override
  Widget buildView() {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: Colors.black,
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            if (!value.isInitialized) {
              return const Center(child: CircularProgressIndicator());
            }
            // Display-only — play/seek come from the phrase controls above.
            return Center(
              child: AspectRatio(
                aspectRatio: value.aspectRatio,
                child: VideoPlayer(controller),
              ),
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
