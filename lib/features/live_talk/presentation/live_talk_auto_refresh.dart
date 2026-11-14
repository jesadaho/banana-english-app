import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/live_talk_repository.dart';

/// FCM topic the API pings (data-only) when a room is created or ends.
const liveTalkRoomsTopic = 'live_talk';
const _roomsChangedType = 'live_talk_rooms_changed';

bool _topicSubscribed = false;
bool _topicSubscribing = false;

/// Subscribes this device to the Live Talk topic once per app run.
/// Used by the room list and by the app-wide "room is live" banner.
///
/// iOS: FCM can't subscribe until APNs has handed over a device token, which
/// often lands a few seconds after launch — so wait for it and retry instead
/// of failing once and giving up for the whole session.
void ensureLiveTalkTopicSubscribed() {
  if (kIsWeb || Firebase.apps.isEmpty || _topicSubscribed || _topicSubscribing) {
    return;
  }
  _topicSubscribing = true;
  unawaited(_subscribeWithRetry());
}

Future<void> _subscribeWithRetry() async {
  final messaging = FirebaseMessaging.instance;
  const waits = [2, 3, 5, 10, 20, 30, 60];
  try {
    for (var attempt = 0; attempt <= waits.length; attempt++) {
      try {
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          final apns = await messaging.getAPNSToken();
          if (apns == null) throw StateError('APNs token not ready');
        }
        await messaging.subscribeToTopic(liveTalkRoomsTopic);
        _topicSubscribed = true;
        return;
      } catch (e) {
        debugPrint('Live Talk topic subscribe failed (try ${attempt + 1}): $e');
        if (attempt == waits.length) return;
        await Future<void>.delayed(Duration(seconds: waits[attempt]));
      }
    }
  } finally {
    _topicSubscribing = false;
  }
}

/// Topic for the visible "X is starting Live Talk!" push (production API,
/// Remote Config `live_talk_open_push` = all). Opt-out lives in Settings.
const liveTalkPushTopic = 'live_talk_push';

bool? _pushSubscribed;
bool _pushSyncing = false;

/// Subscribe to / leave [liveTalkPushTopic] to match the Settings toggle and
/// whether Live Talk is visible. Safe to call often (no-op when unchanged).
void syncLiveTalkPushTopic({required bool enabled}) {
  if (kIsWeb || Firebase.apps.isEmpty) return;
  if (_pushSubscribed == enabled || _pushSyncing) return;
  _pushSyncing = true;
  unawaited(() async {
    final messaging = FirebaseMessaging.instance;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          await messaging.getAPNSToken() == null) {
        return; // retried on the next resume / flag change
      }
      if (enabled) {
        await messaging.subscribeToTopic(liveTalkPushTopic);
      } else {
        await messaging.unsubscribeFromTopic(liveTalkPushTopic);
      }
      _pushSubscribed = enabled;
    } catch (e) {
      debugPrint('Live Talk push topic sync failed: $e');
    } finally {
      _pushSyncing = false;
    }
  }());
}

/// Keeps the Live Talk room list fresh while [child] is on screen:
/// - refetch when the app returns to the foreground,
/// - refetch on a silent FCM ping (`live_talk_rooms_changed`).
/// Pull-to-refresh and tab switches invalidate the provider elsewhere.
class LiveTalkAutoRefresh extends ConsumerStatefulWidget {
  const LiveTalkAutoRefresh({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LiveTalkAutoRefresh> createState() => _LiveTalkAutoRefreshState();
}

class _LiveTalkAutoRefreshState extends ConsumerState<LiveTalkAutoRefresh>
    with WidgetsBindingObserver {
  StreamSubscription<RemoteMessage>? _sub;
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenFcm();
  }

  void _listenFcm() {
    if (kIsWeb || Firebase.apps.isEmpty) return;
    try {
      ensureLiveTalkTopicSubscribed();
      _sub = FirebaseMessaging.onMessage.listen((message) {
        if (message.data['type'] == _roomsChangedType) _refresh();
      });
    } catch (e) {
      debugPrint('Live Talk FCM listen failed: $e');
    }
  }

  /// At most one refetch per 2s, however many triggers arrive.
  void _refresh() {
    final now = DateTime.now();
    if (now.difference(_last) < const Duration(seconds: 2)) return;
    _last = now;
    ref.invalidate(liveTalkRoomsProvider);
    ref.invalidate(liveTalkUpcomingSessionsProvider);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
