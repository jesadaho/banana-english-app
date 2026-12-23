import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/banana_bounce_loading.dart';
import '../conversation_films/conversation_film.dart';
import '../conversation_films/conversation_film_screen.dart';
import '../mission_intro/mission_start.dart';
import 'conversation_opening.dart';

/// After the start popup: a loading page while the scene gets ready, the
/// scene, then the chat. Someone who has seen the scene goes from the loading
/// page to the chat.
class ConversationPlayScreen extends ConsumerStatefulWidget {
  const ConversationPlayScreen({
    super.key,
    required this.id,
    required this.film,
    this.isScenario = false,
    this.isDailyMission = false,
    this.watch = false,
  });

  final String id;
  final ConversationFilm film;
  final bool isScenario;
  final bool isDailyMission;

  /// Play the scene again.
  final bool watch;

  /// Never just a flash.
  static const shortest = Duration(milliseconds: 1400);
  static const longest = Duration(seconds: 8);

  /// The scene waits for its chat, so nothing loads between the two. This is
  /// only for a server that never answers.
  static const longestSession = Duration(seconds: 45);

  @override
  ConsumerState<ConversationPlayScreen> createState() =>
      _ConversationPlayScreenState();
}

class _ConversationPlayScreenState
    extends ConsumerState<ConversationPlayScreen> {
  late final bool _withFilm =
      widget.watch || !conversationOpeningSeen(ref, widget.id);
  final _filmReady = Completer<void>();
  bool _mounting = false;
  bool _playing = false;
  bool _covered = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    if (!_withFilm) return;
    // The first picture of a scene is heavy to draw: let this page appear first.
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _mounting = true);
    });
  }

  /// Chat and scene both get ready here, so nothing waits after the scene.
  Future<void> _load() async {
    var failed = false;
    await Future.wait([
      Future<void>.delayed(ConversationPlayScreen.shortest),
      _startSession()
          .then<void>((_) {}, onError: (Object _) => failed = true)
          .timeout(
            ConversationPlayScreen.longestSession,
            onTimeout: () => failed = true,
          ),
      if (_withFilm)
        _filmReady.future
            .timeout(ConversationPlayScreen.longest, onTimeout: () {}),
    ]);
    if (!mounted) return;
    // The chat says what went wrong.
    if (_withFilm && !failed) {
      setState(() => _playing = true);
    } else {
      await _openChat();
    }
  }

  Future<Object> _startSession() {
    final sessions = ref.read(sessionRepositoryProvider);
    return ref.read(conversationPrefetchProvider).start(
          widget.id,
          () => widget.isScenario
              ? sessions.startInteractiveScenario(widget.id)
              : sessions.startSimulation(
                  widget.id,
                  isDailyMission: widget.isDailyMission,
                ),
        );
  }

  Future<void> _openChat() async {
    if (widget.isScenario) {
      final t = DateTime.now().millisecondsSinceEpoch;
      context.pushReplacement('/chat/scenario/${widget.id}?t=$t');
      return;
    }
    try {
      await enterSimulationMission(
        context: context,
        ref: ref,
        simulationId: widget.id,
        isDailyMission: widget.isDailyMission,
      );
    } catch (_) {
      // It has shown its own error; go back to where the popup was.
      if (mounted && context.canPop()) context.pop();
    }
  }

  void _onFilmDone() {
    markConversationOpeningSeen(ref, widget.id);
    unawaited(_openChat());
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_mounting)
          ConversationFilmScreen(
            film: widget.film,
            playing: _playing,
            onReady: () {
              if (!_filmReady.isCompleted) _filmReady.complete();
            },
            onDone: _onFilmDone,
          ),
        if (_covered)
          IgnorePointer(
            key: const ValueKey('loading'),
            ignoring: _playing,
            child: AnimatedOpacity(
              opacity: _playing ? 0 : 1,
              duration: const Duration(milliseconds: 320),
              onEnd: () => setState(() => _covered = false),
              child: const ConversationLoadingPage(),
            ),
          ),
      ],
    );
  }
}

/// The same as the chat room's own loading page.
class ConversationLoadingPage extends StatelessWidget {
  const ConversationLoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const BananaBounceLoading(size: 120),
              const SizedBox(height: AppSpacing.lg),
              const Text('กำลังเตรียมห้องสนทนา...'),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'อาจใช้เวลาสักครู่',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
