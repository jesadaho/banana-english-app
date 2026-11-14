import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/feedback/app_haptics.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/feature_flags_remote_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../data/live_talk_repository.dart';
import '../domain/live_talk_room.dart';
import '../live_talk_access.dart';
import '../live_talk_routes.dart';
import 'live_talk_auto_refresh.dart';
import 'live_talk_join_sheet.dart';

/// FCM data `type` the API sends when a host opens a room.
const _roomOpenedType = 'live_talk_room_opened';

/// Per-device opt-out (default on). Settings can flip this key.
const liveTalkRoomAlertsEnabledKey = 'live_talk_room_alerts_enabled';
const _lastShownKey = 'live_talk_room_alert_last_shown_ms';

/// Only the main tabs: never over a lesson, game, mic, or a Live Talk room.
const _alertTabs = {'/train', '/missions', '/games', '/journey', '/settings'};

/// The path shows a persistent Live Talk pill, so no pop-down banner there.
const _pillTab = '/train';

const _showFor = Duration(seconds: 6);
const _mergeWindow = Duration(milliseconds: 1500);
const _minGap = Duration(minutes: 30);
const _pendingTtl = Duration(minutes: 10);

/// App-wide "someone opened a Live Talk room" banner for foreground users.
///
/// - Rooms that arrive within 1.5s merge into one banner.
/// - Busy screens (lesson / game / mic / room) hold the alert until the user
///   is back on a main tab, if the room is still live (up to 10 minutes).
/// - At most one banner per 30 minutes; never for the device's own room.
class LiveTalkRoomAlertHost extends ConsumerStatefulWidget {
  const LiveTalkRoomAlertHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LiveTalkRoomAlertHost> createState() =>
      _LiveTalkRoomAlertHostState();
}

class _LiveTalkRoomAlertHostState extends ConsumerState<LiveTalkRoomAlertHost>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  StreamSubscription<RemoteMessage>? _sub;
  Timer? _mergeTimer;

  /// Fallback for missed FCM (iOS throttles silent pushes): poll the room
  /// list while the app is open on an alert tab and treat rooms we haven't
  /// seen before as "just opened".
  static const _pollEvery = Duration(seconds: 45);
  Timer? _poll;
  Set<String>? _knownLiveIds;
  ProviderSubscription<AsyncValue<List<LiveTalkRoom>>>? _roomsSub;
  ProviderSubscription<AsyncValue<FeatureFlags>>? _flagsSub;

  /// Visible "room opened" push: on only when Live Talk is visible and the
  /// Settings toggle allows it.
  void _syncPush() {
    final flags = ref.read(featureFlagsProvider).valueOrNull;
    if (flags == null) return;
    final prefs = ref.read(sharedPreferencesProvider);
    syncLiveTalkPushTopic(
      enabled: liveTalkVisible(flags) &&
          prefs.getBool(liveTalkRoomAlertsEnabledKey) != false,
    );
  }
  GoRouter? _router;
  bool _resumed = true;
  bool _checking = false;

  final Map<String, DateTime> _pending = {};
  List<LiveTalkRoom> _showing = const [];

  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: _showFor,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) _hide();
    });

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listen();
    _flagsSub = ref.listenManual(featureFlagsProvider, (previous, next) => _syncPush(),
        fireImmediately: true);
    _roomsSub = ref.listenManual(liveTalkRoomsProvider, (_, next) {
      final rooms = next.valueOrNull;
      if (rooms != null) _onRooms(rooms);
    });
    _poll = Timer.periodic(_pollEvery, (_) {
      if (!mounted || !_resumed || !_onAlertTab()) return;
      ref.invalidate(liveTalkRoomsProvider);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _router = ref.read(appRouterProvider);
      _router?.routerDelegate.addListener(_onRouteChanged);
    });
  }

  void _listen() {
    if (kIsWeb || Firebase.apps.isEmpty) return;
    try {
      ensureLiveTalkTopicSubscribed();
      _sub = FirebaseMessaging.onMessage.listen(_onMessage);
    } catch (e) {
      debugPrint('Live Talk alert listen failed: $e');
    }
  }

  void _onMessage(RemoteMessage message) {
    if (message.data['type'] != _roomOpenedType) return;
    final roomId = message.data['roomId'] ?? '';
    if (roomId.isEmpty || liveTalkOwnRoomIds.contains(roomId)) return;
    _pending[roomId] = DateTime.now();
    _mergeTimer?.cancel();
    _mergeTimer = Timer(_mergeWindow, _tryShow);
  }

  void _onRooms(List<LiveTalkRoom> rooms) {
    final live = {
      for (final room in rooms)
        if (room.isLive) room.id,
    };
    final known = _knownLiveIds;
    _knownLiveIds = {...?known, ...live};
    if (known == null) return; // first snapshot: nothing is "new"
    final fresh = live.difference(known)
      ..removeWhere(liveTalkOwnRoomIds.contains);
    if (fresh.isEmpty) return;
    final now = DateTime.now();
    for (final id in fresh) {
      _pending.putIfAbsent(id, () => now);
    }
    _mergeTimer?.cancel();
    _mergeTimer = Timer(_mergeWindow, _tryShow);
  }

  void _onRouteChanged() {
    if (_showing.isNotEmpty && !_onAlertTab()) {
      _hide();
      return;
    }
    if (_pending.isEmpty) return;
    _mergeTimer?.cancel();
    // Let the new screen settle before sliding a banner over it.
    _mergeTimer = Timer(const Duration(milliseconds: 800), _tryShow);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (_resumed) {
      ensureLiveTalkTopicSubscribed(); // retry if launch was too early
      _syncPush();
    }
    if (_resumed && _pending.isNotEmpty) {
      _mergeTimer?.cancel();
      _mergeTimer = Timer(const Duration(milliseconds: 800), _tryShow);
    }
  }

  String? _path() {
    try {
      return _router?.routerDelegate.currentConfiguration.uri.path;
    } catch (_) {
      return null;
    }
  }

  bool _onAlertTab() => _alertTabs.contains(_path());

  Future<void> _tryShow() async {
    if (!mounted || _checking || _pending.isEmpty || _showing.isNotEmpty) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final flags = ref.read(featureFlagsProvider).valueOrNull;
    if (prefs.getBool(liveTalkRoomAlertsEnabledKey) == false ||
        !liveTalkVisible(flags) ||
        // Already seen as the path pill: don't announce it again elsewhere.
        _path() == _pillTab) {
      _pending.clear();
      return;
    }
    final now = DateTime.now();
    _pending.removeWhere((_, at) => now.difference(at) > _pendingTtl);
    if (_pending.isEmpty || !_resumed || !_onAlertTab()) return;

    final last = prefs.getInt(_lastShownKey) ?? 0;
    if (now.millisecondsSinceEpoch - last < _minGap.inMilliseconds) {
      _pending.clear();
      return;
    }

    _checking = true;
    List<LiveTalkRoom> rooms;
    try {
      rooms = await ref.refresh(liveTalkRoomsProvider.future);
    } catch (_) {
      _checking = false;
      return;
    }
    _checking = false;
    if (!mounted) return;

    final wanted = Set<String>.of(_pending.keys);
    _pending.clear();
    final live = rooms
        .where((room) =>
            wanted.contains(room.id) &&
            room.isLive &&
            !liveTalkOwnRoomIds.contains(room.id))
        .toList(growable: false);
    if (live.isEmpty || !_resumed || !_onAlertTab()) return;

    unawaited(prefs.setInt(_lastShownKey, now.millisecondsSinceEpoch));
    setState(() => _showing = live);
    AppHaptics.light();
    unawaited(_slide.forward(from: 0));
    unawaited(_countdown.forward(from: 0));
  }

  Future<void> _hide() async {
    if (_showing.isEmpty) return;
    _countdown.stop();
    await _slide.reverse();
    if (mounted) setState(() => _showing = const []);
  }

  void _open() {
    final rooms = _showing;
    final router = _router;
    unawaited(_hide());
    if (rooms.isEmpty || router == null) return;
    if (rooms.length == 1) {
      final navContext = router.routerDelegate.navigatorKey.currentContext;
      if (navContext != null) {
        unawaited(showLiveTalkJoinSheet(navContext, room: rooms.first));
      }
    } else {
      router.push(LiveTalkRoutes.list);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.routerDelegate.removeListener(_onRouteChanged);
    unawaited(_sub?.cancel());
    _mergeTimer?.cancel();
    _poll?.cancel();
    _roomsSub?.close();
    _flagsSub?.close();
    _slide.dispose();
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final english =
        ContentLocaleResolver.isEnglish(ref.watch(contentLocaleProvider));
    return Stack(
      children: [
        widget.child,
        if (_showing.isNotEmpty)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -1.4),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: _slide, curve: Curves.easeOutBack),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                  child: _LiveTalkAlertCard(
                    rooms: _showing,
                    english: english,
                    countdown: _countdown,
                    onTap: _open,
                    onDismiss: _hide,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LiveTalkAlertCard extends StatelessWidget {
  const _LiveTalkAlertCard({
    required this.rooms,
    required this.english,
    required this.countdown,
    required this.onTap,
    required this.onDismiss,
  });

  final List<LiveTalkRoom> rooms;
  final bool english;
  final Animation<double> countdown;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  static const _live = Color(0xFFFF4D4F);
  static const _pill = Color(0xFFFFD84D);
  static const _ink = Color(0xFF1E2550);

  @override
  Widget build(BuildContext context) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    final single = rooms.length == 1;
    final room = rooms.first;
    final host = room.host.displayName.trim().isEmpty
        ? (english ? 'Someone' : 'มีคน')
        : room.host.displayName.trim();
    final people = room.speakerCount + room.listenerCount;

    final title = single
        ? (english ? '$host started a Live Talk' : '$host เปิดห้อง Live Talk')
        : (english
            ? '${rooms.length} Live Talk rooms are live'
            : '${rooms.length} ห้อง Live Talk กำลังคุยอยู่');
    final subtitle = single
        ? '${room.title} · 🎧 ${english ? '$people in room' : '$people คนในห้อง'}'
        : rooms
            .map((r) => r.host.displayName.trim())
            .where((name) => name.isNotEmpty)
            .take(3)
            .join(', ');
    final cta = single
        ? (english ? 'Join' : 'เข้าฟัง')
        : (english ? 'See rooms' : 'ดูห้อง');

    return Semantics(
      liveRegion: true,
      button: true,
      label: '$title. $subtitle',
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: onTap,
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) < -80) onDismiss();
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF1ECE6)),
              boxShadow: [
                BoxShadow(
                  color: _ink.withValues(alpha: 0.18),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Row(
                  children: [
                    single
                        ? _HostAvatar(avatarId: room.host.avatarId)
                        : _AvatarStack(rooms: rooms),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.headingBrown,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle(
                              fontSize: 12,
                              color: AppColors.mutedGray,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _pill,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        cta,
                        style: textStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                    ),
                  ],
                ),
                // Time left before the banner slides away.
                Positioned(
                  left: 4,
                  right: 4,
                  bottom: -8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: AnimatedBuilder(
                      animation: countdown,
                      builder: (context, _) => LinearProgressIndicator(
                        value: 1 - countdown.value,
                        minHeight: 3,
                        backgroundColor: const Color(0xFFFFE9A8),
                        color: const Color(0xFFFFC107),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HostAvatar extends StatelessWidget {
  const _HostAvatar({required this.avatarId});

  final String? avatarId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 52,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _LiveTalkAlertCard._live, width: 2),
            ),
            child: CatalogAvatar(avatarId: avatarId, size: 40),
          ),
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: _LiveTalkAlertCard._live,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.white, width: 1.5),
              ),
              child: Text(
                'LIVE',
                style: AppTheme.latin(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.rooms});

  final List<LiveTalkRoom> rooms;

  @override
  Widget build(BuildContext context) {
    final shown = rooms.take(2).toList(growable: false);
    return SizedBox(
      width: 34.0 + (shown.length - 1) * 22,
      height: 36,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * 22.0,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                ),
                child: CatalogAvatar(avatarId: shown[i].host.avatarId, size: 32),
              ),
            ),
        ],
      ),
    );
  }
}
