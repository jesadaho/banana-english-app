import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../conversation_films/conversation_film.dart';
import '../../conversation_films/conversation_film_screen.dart';
import '../conversation_cutscene.dart';
import '../../learn/domain/foundation_path.dart';
import '../mission_start.dart';

/// Full-screen Bunny clip shown after warmup, or after the intro when there is none.
class ConversationCutsceneScreen extends ConsumerStatefulWidget {
  const ConversationCutsceneScreen({
    super.key,
    required this.simulationId,
    this.isDailyMission = false,
  });

  final String simulationId;
  final bool isDailyMission;

  @override
  ConsumerState<ConversationCutsceneScreen> createState() =>
      _ConversationCutsceneScreenState();
}

class _ConversationCutsceneScreenState
    extends ConsumerState<ConversationCutsceneScreen> {
  /// A drawn scene takes the place of the clip.
  late final _film = ConversationFilm.forSimulation(widget.simulationId);
  VideoPlayerController? _controller;
  var _left = false;
  var _started = false;

  @override
  void initState() {
    super.initState();
    if (_film != null) return;
    final fromPath = activeLearnPathFor(widget.simulationId)
        ?.nodeByContentId(widget.simulationId)
        ?.cutsceneUrl
        ?.trim();
    final url = (fromPath != null && fromPath.isNotEmpty)
        ? fromPath
        : publishedCutsceneUrls[widget.simulationId];
    if (url == null || url.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _continue());
      return;
    }
    unawaited(_play(url));
  }

  Future<void> _play(String url) async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _controller = controller;
    controller.addListener(_onTick);
    try {
      await controller.initialize().timeout(const Duration(seconds: 12));
      if (!mounted || _left) return;
      setState(() {});
      _started = true;
      await controller.play();
    } catch (_) {
      _continue();
    }
  }

  void _onTick() {
    final value = _controller?.value;
    if (value == null || !_started || _left) return;
    if (value.hasError) {
      _continue();
      return;
    }
    if (!value.isInitialized || value.duration == Duration.zero) return;
    final finished = !value.isPlaying &&
        value.position + const Duration(milliseconds: 200) >= value.duration;
    if (finished) _continue();
  }

  void _continue() {
    if (_left || !mounted) return;
    _left = true;
    _controller?.removeListener(_onTick);
    unawaited(_leave());
  }

  Future<void> _leave() async {
    try {
      await enterSimulationMission(
        context: context,
        ref: ref,
        simulationId: widget.simulationId,
        isDailyMission: widget.isDailyMission,
      );
    } catch (_) {
      if (mounted && context.canPop()) context.pop();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final film = _film;
    if (film != null) {
      return ConversationFilmScreen(film: film, onDone: _continue);
    }
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio == 0
                    ? 9 / 16
                    : controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _CutsceneProgressBar(controller: ready ? controller : null),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _continue,
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.white),
                        child: const Text('ข้าม'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin white line at the top, filling left to right like a Reel.
class _CutsceneProgressBar extends StatelessWidget {
  const _CutsceneProgressBar({required this.controller});

  final VideoPlayerController? controller;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return const _CutsceneProgressTrack(progress: 0);
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final total = value.duration.inMilliseconds;
        final progress = !value.isInitialized || total <= 0
            ? 0.0
            : (value.position.inMilliseconds / total).clamp(0.0, 1.0);
        return _CutsceneProgressTrack(progress: progress);
      },
    );
  }
}

class _CutsceneProgressTrack extends StatelessWidget {
  const _CutsceneProgressTrack({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 3,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0x55FFFFFF)),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: const ColoredBox(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
