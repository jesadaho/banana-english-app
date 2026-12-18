import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/notification_permission_dialog.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/open_app_settings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../data/live_talk_repository.dart';
import '../domain/live_talk_room.dart';
import '../live_talk_access.dart';
import '../live_talk_routes.dart';
import 'live_talk_auto_refresh.dart';
import 'live_talk_cards.dart';
import 'live_talk_create_sheet.dart';
import 'live_talk_host_badge.dart';
import 'live_talk_join_sheet.dart';

/// Conversation-tab Live Talk block. Hidden when the RC flag is off.
class LiveTalkSection extends ConsumerWidget {
  const LiveTalkSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    if (!liveTalkVisible(flags)) return const SizedBox.shrink();

    final locale = ref.watch(contentLocaleProvider);
    final canCreate = liveTalkCanCreate(
      ref.watch(userProfileProvider).valueOrNull,
      environment: ref.watch(apiEnvironmentProvider),
    );
    final roomsAsync = ref.watch(liveTalkRoomsProvider);
    final rooms = roomsAsync.valueOrNull ?? const [];
    final preview = rooms.take(3).toList();
    // Empty only once the list has loaded (no flash while loading).
    final empty = roomsAsync.hasValue && rooms.isEmpty;
    final english = ContentLocaleResolver.isEnglish(locale);
    final upcoming =
        ref.watch(liveTalkUpcomingSessionsProvider).valueOrNull ?? const [];
    final next = upcoming.isEmpty ? null : upcoming.first;

    return LiveTalkAutoRefresh(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              ContentLocaleResolver.liveTalkSectionTitle(locale),
              style: AppTheme.latin(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: LiveTalkColors.purple,
              ),
            ),
            const Spacer(),
            if (canCreate)
              _HeaderLink(
                label: empty
                    ? (english ? '+ Create room' : '＋ สร้างห้อง')
                    : ContentLocaleResolver.liveTalkCreate(locale),
                onTap: () => showLiveTalkCreateSheet(context),
              ),
            if (canCreate && !empty) const SizedBox(width: 14),
            if (!empty)
              _HeaderLink(
                label: ContentLocaleResolver.liveTalkViewAll(locale),
                chevron: true,
                onTap: () => context.push(LiveTalkRoutes.list),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (empty)
          _LiveTalkEmptyCard(english: english, next: next)
        else
          for (var i = 0; i < preview.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            LiveTalkMiniCard(
              room: preview[i],
              locale: locale,
              onTap: () => showLiveTalkJoinSheet(context, room: preview[i]),
            ),
          ],
        const SizedBox(height: AppSpacing.lg),
      ],
      ),
    );
  }
}

class _HeaderLink extends StatelessWidget {
  const _HeaderLink({
    required this.label,
    required this.onTap,
    this.chevron = false,
  });

  final String label;
  final VoidCallback onTap;

  /// "See all" navigates to another page → trailing chevron.
  /// "Create" opens a popup → no chevron.
  final bool chevron;


  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTheme.latin(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                // Same purple as the "Live Talk" title (overview: #6845C7 links).
                color: LiveTalkColors.purple,
              ),
            ),
            if (chevron)
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: LiveTalkColors.purple,
              ),
          ],
        ),
      ),
    );
  }
}

/// Conversation tab · no room is live (overview panel 01B). Shows the next
/// booked session (host web /host) when there is one.
class _LiveTalkEmptyCard extends StatefulWidget {
  const _LiveTalkEmptyCard({required this.english, this.next});

  final bool english;
  final LiveTalkScheduledSession? next;

  @override
  State<_LiveTalkEmptyCard> createState() => _LiveTalkEmptyCardState();
}

/// Last 3 hours before the next session: the card turns into a countdown
/// (design 04 · purple band) — "2 ชม. 15 น." (per minute) until the last
/// hour, then m:ss (per second). Last 5 minutes: hot band + pulse (05).
const _countdownWindow = Duration(hours: 3);
const _secondsWindow = Duration(hours: 1);
const _hotWindow = Duration(minutes: 5);

class _LiveTalkEmptyCardState extends State<_LiveTalkEmptyCard> {
  Timer? _timer;

  bool get english => widget.english;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(_LiveTalkEmptyCard old) {
    super.didUpdateWidget(old);
    if (old.next?.id != widget.next?.id ||
        old.next?.startsAt != widget.next?.startsAt) {
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Tick every second in the last hour, every 15 s in the 3 h – 1 h stretch
  /// (minutes only), and before that one timer that wakes the card when the
  /// countdown starts. Only this card rebuilds.
  void _schedule() {
    _timer?.cancel();
    _timer = null;
    final session = widget.next;
    if (session == null) return;
    final left = session.startsAt.difference(DateTime.now());
    if (left <= Duration.zero) return;
    if (left <= _countdownWindow) {
      // Ticks every second for the whole countdown (design shows seconds).
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (!session.startsAt.isAfter(DateTime.now())) {
          _timer?.cancel();
          _timer = null;
        }
      });
    } else {
      _timer = Timer(left - _countdownWindow + const Duration(milliseconds: 50), () {
        if (mounted) setState(_schedule);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final session = widget.next;
    final now = DateTime.now();
    final starting = session != null && session.startedAt(now);
    if (session != null && !starting) {
      final left = session.startsAt.difference(now);
      if (left > Duration.zero && left <= _countdownWindow) {
        return _LiveTalkCountdownCard(
          session: session,
          left: left,
          english: english,
        );
      }
    }
    final headline = session == null
        ? (english ? 'No Live rooms right now' : 'ตอนนี้ยังไม่มีห้อง Live')
        : starting
            ? (english
                ? 'Starting soon · ${liveTalkClock(session.startsAt)}'
                : 'กำลังจะเริ่ม · ${liveTalkClock(session.startsAt)}')
            : (english
                ? 'Next room · ${liveTalkWhen(session.startsAt, now: now, english: true)}'
                : 'ห้องถัดไป · ${liveTalkWhen(session.startsAt, now: now, english: false)}');

    return Semantics(
      container: true,
      label: session == null
          ? headline
          : '$headline. ${session.title}. ${session.host.displayName}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F5FC),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFEEE7F7)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
        Row(
          crossAxisAlignment: session == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF3EDFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                session == null
                    ? Icons.headphones_outlined
                    : Icons.event_available_rounded,
                size: 24,
                color: LiveTalkColors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    headline,
                    style: style(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: session == null
                          ? const Color(0xFF51445F)
                          : LiveTalkColors.purple,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (session == null)
                    Text(
                      english ? 'Check back again soon' : 'แวะมาดูใหม่ได้อีกนะ',
                      style: style(
                        fontSize: 12,
                        color: const Color(0xFF82798B),
                        height: 1.6,
                      ),
                    )
                  else ...[
                    Text(
                      session.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.latin(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2E2440),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        CatalogAvatar(
                          avatarId: session.host.avatarId,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            session.host.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF6A5F79),
                            ),
                          ),
                        ),
                        if (session.host.hostLevel !=
                            LiveTalkHostLevel.none) ...[
                          const SizedBox(width: 5),
                          HostLevelDot(level: session.host.hostLevel),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
            if (session != null && !starting)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: LiveTalkInterestRow(session: session, english: english),
              ),
          ],
        ),
      ),
    );
  }
}

/// Design 04/05: purple band with a big countdown, yellow progress line
/// filling over the last hour, then the room title + host below.
class _LiveTalkCountdownCard extends StatelessWidget {
  const _LiveTalkCountdownCard({
    required this.session,
    required this.left,
    required this.english,
  });

  final LiveTalkScheduledSession session;
  final Duration left;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final style = english ? AppTheme.latin : AppTheme.thai;
    final hot = left <= _hotWindow;
    final secs = (left.inMilliseconds / 1000).ceil();
    final long = left > _secondsWindow;
    // > 1 h: "2 ชม. 15 น." (minutes rounded up); last hour: "42:15".
    final totalMin = (secs / 60).ceil();
    String two(int v) => v.toString().padLeft(2, '0');
    // Always ticks in seconds (design 04): 1:49:23 over an hour, 9:09 under.
    final digits = long
        ? '${secs ~/ 3600}:${two(secs % 3600 ~/ 60)}:${two(secs % 60)}'
        : '${secs ~/ 60}:${two(secs % 60)}';
    final progress =
        (1 - left.inMilliseconds / _countdownWindow.inMilliseconds)
            .clamp(0.0, 1.0);
    final startsIn = english ? 'Starts in' : 'เริ่มในอีก';
    final big = AppTheme.latin(
      fontSize: 30,
      fontWeight: FontWeight.w700,
      color: Colors.white,
      height: 1,
    ).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      letterSpacing: -0.5,
    );
    final clock = liveTalkClock(session.startsAt);

    return Semantics(
      container: true,
      liveRegion: false,
      label: english
          ? 'Starts in ${long ? '${totalMin ~/ 60} hours ${totalMin % 60} minutes' : '${secs ~/ 60} minutes'}, at $clock. ${session.title}. '
              '${session.host.displayName}'
          : 'เริ่มในอีก ${long ? '${totalMin ~/ 60} ชั่วโมง ${totalMin % 60} นาที' : '${secs ~/ 60} นาที'} เวลา $clock. ${session.title}. '
              '${session.host.displayName}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F5FC),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: const Color(0xFFEEE7F7)),
          ),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: hot
                          ? const [Color(0xFF5530B8), Color(0xFFE0598B)]
                          : const [
                              LiveTalkColors.cardStart,
                              LiveTalkColors.cardEnd,
                            ],
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 20,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        startsIn,
                        style: style(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const Spacer(),
                      _Pulse(
                        on: hot,
                        child: Text(digits, style: big),
                      ),
                      const SizedBox(width: 6),
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          '· $clock',
                          style: AppTheme.latin(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Yellow line fills as the start gets closer.
                SizedBox(
                  height: 4,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0x40FFFFFF)),
                      ),
                      FractionallySizedBox(
                        widthFactor: progress,
                        heightFactor: 1,
                        child: const ColoredBox(color: Color(0xFFFFD93D)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.latin(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2E2440),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          CatalogAvatar(
                            avatarId: session.host.avatarId,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              session.host.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: style(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF6A5F79),
                              ),
                            ),
                          ),
                          if (session.host.hostLevel !=
                              LiveTalkHostLevel.none) ...[
                            const SizedBox(width: 5),
                            HostLevelDot(level: session.host.hostLevel),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      LiveTalkInterestRow(
                        session: session,
                        english: english,
                        divider: false,
                      ),
                    ],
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

/// Soft opacity pulse for the last 5 minutes (off when reduce-motion is on).
class _Pulse extends StatefulWidget {
  const _Pulse({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate =
        widget.on && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animate && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!animate && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 1.0, end: 0.55).animate(
          CurvedAnimation(parent: _c, curve: Curves.easeInOut),
        ),
        child: widget.child,
      );
}

String liveTalkClock(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// "วันนี้ 20:00" · "พรุ่งนี้ 20:00" · "ศ. 14 พ.ย. 20:00".
String liveTalkWhen(DateTime t, {required DateTime now, required bool english}) {
  final day = DateTime(t.year, t.month, t.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = day.difference(today).inDays;
  final clock = liveTalkClock(t);
  if (diff == 0) return english ? 'Today $clock' : 'วันนี้ $clock';
  if (diff == 1) return english ? 'Tomorrow $clock' : 'พรุ่งนี้ $clock';
  const thDays = ['จ.', 'อ.', 'พ.', 'พฤ.', 'ศ.', 'ส.', 'อา.'];
  const thMonths = ['ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.', 'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.'];
  const enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const enMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final wd = t.weekday - 1;
  final m = t.month - 1;
  return english
      ? '${enDays[wd]} ${t.day} ${enMonths[m]} $clock'
      : '${thDays[wd]} ${t.day} ${thMonths[m]} $clock';
}

/// "ห้องถัดไป" footer: avatars of who's interested + the สนใจ toggle.
/// Left side is avatars only (no "คุณสนใจแล้ว"); reminder is a snackbar.
/// Optimistic: the button flips at once, the server's numbers follow.
class LiveTalkInterestRow extends ConsumerStatefulWidget {
  const LiveTalkInterestRow({
    super.key,
    required this.session,
    required this.english,
    this.divider = true,
  });

  final LiveTalkScheduledSession session;
  final bool english;
  final bool divider;

  @override
  ConsumerState<LiveTalkInterestRow> createState() => _LiveTalkInterestRowState();
}

class _LiveTalkInterestRowState extends ConsumerState<LiveTalkInterestRow>
    with WidgetsBindingObserver {
  static const _purple = Color(0xFF5B34C7);

  /// Local copy while a toggle is in flight / until the list refreshes.
  LiveTalkSessionInterest? _local;
  bool _busy = false;

  /// User opened Settings from the off-notification popup. Save interest
  /// when they come back with notifications on.
  bool _saveInterestOnResume = false;

  LiveTalkSessionInterest get _interest => _local ?? widget.session.interest;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_saveInterestOnResume) return;
    _saveInterestOnResume = false;
    unawaited(_saveInterestIfNotificationsOn());
  }

  @override
  void didUpdateWidget(LiveTalkInterestRow old) {
    super.didUpdateWidget(old);
    if (old.session.id != widget.session.id) _local = null;
  }

  Future<void> _syncNotifToken(String? token) async {
    if (token == null) return;
    try {
      await ref.read(userRepositoryProvider).syncProfile(
            fcmToken: token,
            platform: defaultTargetPlatform.name,
          );
    } catch (e) {
      debugPrint('Live Talk interest FCM sync failed: $e');
    }
  }

  /// True when we can promise the 10-minute reminder. If notifications are
  /// off, a popup offers Settings and this returns false.
  Future<bool> _notificationsReady() async {
    if (kIsWeb) return true;
    final service = ref.read(notificationServiceProvider);
    var result = await service.checkPermission();
    if (result.isGranted) return true;
    if (result.outcome == NotificationPermissionOutcome.error) return true;
    if (result.outcome == NotificationPermissionOutcome.notDetermined) {
      result = await service.requestPermission();
      if (result.isGranted) {
        await _syncNotifToken(result.fcmToken);
        return true;
      }
    }
    if (!mounted) return false;
    final locale = ref.read(contentLocaleProvider);
    final open = await showNotificationOffDialog(
      context: context,
      locale: locale,
      body: ContentLocaleResolver.notificationOffInterestBody(locale),
    );
    if (!open || !mounted) return false;
    _saveInterestOnResume = true;
    await openAppSettings();
    return false;
  }

  Future<void> _saveInterestIfNotificationsOn() async {
    if (_interest.mine || _busy) return;
    final result =
        await ref.read(notificationServiceProvider).checkPermission();
    if (!mounted || !result.isGranted) return;
    await _syncNotifToken(result.fcmToken);
    if (!mounted) return;
    await _saveInterest(true);
  }

  Future<void> _toggle() async {
    if (_busy) return;
    final on = !_interest.mine;
    if (on) {
      final ready = await _notificationsReady();
      if (!ready || !mounted) return;
    }
    await _saveInterest(on);
  }

  Future<void> _saveInterest(bool on) async {
    if (_busy) return;
    final before = _interest;
    final myAvatar = ref.read(avatarIdProvider);
    setState(() {
      _busy = true;
      _local = LiveTalkSessionInterest(
        count: on
            ? before.count + 1
            : (before.count > 0 ? before.count - 1 : 0),
        mine: on,
        avatarIds: on
            ? [myAvatar, ...before.avatarIds].take(4).toList()
            : before.avatarIds.skip(before.mine ? 1 : 0).toList(),
      );
    });
    unawaited(ref.read(analyticsServiceProvider).log('live_talk_interest', {
      'session_id': widget.session.id,
      'on': on ? 'true' : 'false',
    }));
    try {
      final fresh = await ref
          .read(liveTalkRepositoryProvider)
          .setSessionInterest(widget.session.id, on: on);
      if (!mounted) return;
      setState(() => _local = fresh);
      ref.invalidate(liveTalkUpcomingSessionsProvider);
      final english = widget.english;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            on
                ? (english
                    ? 'We’ll notify you 10 minutes before it starts'
                    : 'จะแจ้งเตือนก่อนเริ่ม 10 นาที')
                : (english
                    ? 'Reminder cancelled'
                    : 'ยกเลิกการแจ้งเตือนแล้ว'),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _local = before);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.english
              ? 'Couldn’t save. Please try again.'
              : 'บันทึกไม่สำเร็จ ลองอีกครั้งนะ'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final english = widget.english;
    final style = english ? AppTheme.latin : AppTheme.thai;
    final it = _interest;
    final showAvatars = it.avatarIds.isNotEmpty;
    final others = it.count - it.avatarIds.length;

    final row = Row(
      children: [
        if (showAvatars) ...[
          SizedBox(
            width: 22.0 + (it.avatarIds.length - 1) * 14,
            height: 22,
            child: Stack(
              children: [
                for (var i = it.avatarIds.length - 1; i >= 0; i--)
                  Positioned(
                    left: i * 14.0,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: it.mine && i == 0
                              ? _purple
                              : const Color(0xFFF8F5FC),
                          width: 2,
                        ),
                      ),
                      child: CatalogAvatar(avatarId: it.avatarIds[i], size: 18),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            others > 0
                ? (english ? '+$others interested' : '+$others สนใจ')
                : (english
                    ? '${it.count} interested'
                    : '${it.count} คนสนใจ'),
            style: style(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF5E5470),
            ),
          ),
          const Spacer(),
        ] else
          Expanded(
            child: Text(
              english ? 'Be one of the first' : 'เป็นคนแรกๆ ที่จองที่ไว้',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF5E5470),
              ),
            ),
          ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          toggled: it.mine,
          label: english ? 'Interested' : 'สนใจ',
          excludeSemantics: true,
          child: Material(
            color: it.mine ? const Color(0xFFEFE8FF) : Colors.white,
            shape: StadiumBorder(
              side: BorderSide(
                color: it.mine ? const Color(0xFFE4DAF8) : _purple,
                width: 1.5,
              ),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: _busy ? null : _toggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36, minWidth: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        it.mine
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        size: 16,
                        color: _purple,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        it.mine
                            ? (english ? 'Interested' : 'สนใจแล้ว')
                            : (english ? 'Interested?' : 'สนใจ'),
                        style: style(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _purple,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.divider)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFEEE7F7)),
          ),
        row,
      ],
    );
  }
}
