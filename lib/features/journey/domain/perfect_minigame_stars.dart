import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../describe_it/domain/describe_it_progress.dart';
import '../../emoji_speak/domain/emoji_speak_progress.dart';
import '../../explain_it/domain/explain_it_progress.dart';
import '../../listen_answer/domain/listen_up_progress.dart';
import '../../say_it_in_english/domain/say_it_progress.dart';
import '../../speak_challenge/domain/speak_challenge_progress.dart';
import '../../story_builder/domain/story_builder_progress.dart';
import '../../whats_happen/domain/whats_happen_progress.dart';
import '../../word_choice/domain/word_choice_progress.dart';

/// Perfect Stars recorded on this device, as `game:poolId` keys.
/// Game prefixes must match the API's `PERFECT_STAR_GAMES`.
final localPerfectStarKeysProvider = Provider<Set<String>>((ref) {
  Iterable<String> tagged(String game, Set<String> ids) =>
      ids.map((id) => '$game:$id');
  return {
    ...tagged('emoji_speak', ref.watch(emojiSpeakPerfectProvider)),
    ...tagged('word_choice', ref.watch(wordChoicePerfectProvider)),
    ...tagged('speak_challenge', ref.watch(speakChallengePerfectProvider)),
    ...tagged('story_builder', ref.watch(storyBuilderPerfectProvider)),
    ...tagged('whats_happen', ref.watch(whatsHappenPerfectProvider)),
    ...tagged('say_it', ref.watch(sayItPerfectProvider)),
    ...tagged('describe_it', ref.watch(describeItPerfectProvider)),
    ...tagged('explain_it', ref.watch(explainItPerfectProvider)),
    ...tagged('listen_up', ref.watch(listenUpPerfectProvider)),
  };
});

/// Perfect Stars stored on the server. Uploads any local star the server
/// lacks, so stars from before sync and from offline play reach the DB.
final serverPerfectStarsProvider =
    NotifierProvider<ServerPerfectStarsNotifier, Set<String>>(
  ServerPerfectStarsNotifier.new,
);

class ServerPerfectStarsNotifier extends Notifier<Set<String>> {
  Future<void>? _inFlight;
  bool _loaded = false;

  @override
  Set<String> build() {
    ref.watch(anonymousUserIdProvider);
    _loaded = false;
    ref.listen(localPerfectStarKeysProvider, (_, __) => unawaited(syncNow()));
    Future.microtask(syncNow);
    return const {};
  }

  /// Completes once every local star is on the server (or the request failed).
  Future<void> syncNow() =>
      _inFlight ??= _sync().whenComplete(() => _inFlight = null);

  Future<void> _sync() async {
    final repo = ref.read(userRepositoryProvider);
    try {
      if (!_loaded) {
        state = await repo.getPerfectStars();
        _loaded = true;
      }
      while (true) {
        final missing =
            ref.read(localPerfectStarKeysProvider).difference(state);
        if (missing.isEmpty) return;
        final stored = await repo.addPerfectStars(missing);
        if (stored.containsAll(state) && stored.length == state.length) {
          return;
        }
        state = stored;
      }
    } catch (e) {
      debugPrint('Perfect Star sync failed: $e');
    }
  }
}

/// Total Perfect Stars from minigames. One star per perfectly cleared pool/topic.
final perfectMinigameStarsProvider = Provider<int>((ref) {
  final local = ref.watch(localPerfectStarKeysProvider);
  final server = ref.watch(serverPerfectStarsProvider);
  return {...local, ...server}.length;
});
