import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../chat_room/presentation/mic_permission_screen.dart';

/// Whether the learner has watched this conversation's opening on this phone.
/// Later visits go straight to the chat, with a link to watch it again.
String _seenKey(String id) => 'conversation_opening_seen_$id';

bool conversationOpeningSeen(WidgetRef ref, String id) =>
    ref.read(sharedPreferencesProvider).getBool(_seenKey(id)) ?? false;

void markConversationOpeningSeen(WidgetRef ref, String id) =>
    unawaited(ref.read(sharedPreferencesProvider).setBool(_seenKey(id), true));

/// Asks for the microphone before the scene starts, so nothing comes between
/// the scene and the chat. False when the learner came back without it.
Future<bool> ensureMicBeforeOpening(BuildContext context, WidgetRef ref) async {
  if (await ref.read(audioRecordingServiceProvider).hasPermission()) {
    return true;
  }
  if (!context.mounted) return false;
  final granted = await context
      .push<bool>('/mic-permission?next=${MicPermissionScreen.returnToCaller}');
  return granted ?? false;
}

/// Chat sessions started on the loading page, waiting for their chat. Starting
/// one costs bananas: someone who leaves the scene and comes back soon gets the
/// same one.
class ConversationPrefetch {
  final _pending = <String, ({Future<Object> result, DateTime at})>{};
  final _ready = <String>{};

  /// The session is here, not still on its way.
  bool isReady(String id) => _ready.contains(id) && _fresh(id) != null;

  Future<Object> start(String id, Future<Object> Function() session) {
    if (_fresh(id) case final result?) return result;
    final result = session();
    _pending[id] = (result: result, at: DateTime.now());
    // After a failure the chat asks again itself, and shows what went wrong.
    _ready.remove(id);
    result.then((_) {
      if (_pending[id]?.result == result) _ready.add(id);
    }, onError: (Object _) {
      if (_pending[id]?.result == result) _pending.remove(id);
    });
    return result;
  }

  Future<T>? take<T extends Object>(String id) {
    final result = _fresh(id);
    _pending.remove(id);
    _ready.remove(id);
    return result?.then((value) => value as T);
  }

  Future<Object>? _fresh(String id) {
    final found = _pending[id];
    if (found == null ||
        DateTime.now().difference(found.at) > const Duration(minutes: 10)) {
      return null;
    }
    return found.result;
  }
}

final conversationPrefetchProvider =
    Provider<ConversationPrefetch>((_) => ConversationPrefetch());
