import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/content_locale.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../data/live_talk_repository.dart';
import '../domain/live_talk_room.dart';
import '../live_talk_access.dart';
import '../live_talk_routes.dart';
import 'live_talk_auto_refresh.dart';
import 'live_talk_cards.dart';
import 'live_talk_join_sheet.dart';

/// Live rooms right now (empty while loading, on error, or with the flag off).
final liveTalkLiveRoomsProvider = Provider<List<LiveTalkRoom>>((ref) {
  final flags = ref.watch(featureFlagsProvider).valueOrNull;
  if (!liveTalkVisible(flags)) return const [];
  final rooms = ref.watch(liveTalkRoomsProvider).valueOrNull ?? const [];
  return rooms.where((room) => room.isLive).toList(growable: false);
});

/// Path-header pill, X Spaces style: shows while any Live Talk room is live
/// and disappears when the last one ends. Same purple as the Live Talk cards.
class LiveTalkPathPill extends ConsumerWidget {
  const LiveTalkPathPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rooms = ref.watch(liveTalkLiveRoomsProvider);
    final english =
        ContentLocaleResolver.isEnglish(ref.watch(contentLocaleProvider));
    // Keep the list fresh (FCM ping + app resume) while the path is open.
    return LiveTalkAutoRefresh(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child: rooms.isEmpty
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Center(
                  child: _Pill(rooms: rooms, english: english),
                ),
              ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.rooms, required this.english});

  final List<LiveTalkRoom> rooms;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final single = rooms.length == 1;
    final people = rooms.fold<int>(
      0,
      (sum, room) => sum + room.speakerCount + room.listenerCount,
    );
    final label = single
        ? (english
            ? 'Live Talk · $people listening'
            : 'Live Talk · $people กำลังฟัง')
        : (english
            ? '${rooms.length} rooms live'
            : '${rooms.length} ห้องกำลัง Live');
    final avatars = <String?>[
      for (final room in rooms) room.host.avatarId,
      for (final room in rooms)
        for (final p in [...room.speakers, ...room.listeners])
          if (!p.isHost) p.avatarId,
    ].take(3).toList(growable: false);

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: () {
            if (single) {
              showLiveTalkJoinSheet(context, room: rooms.first);
            } else {
              context.push(LiveTalkRoutes.list);
            }
          },
          child: Ink(
            padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
            decoration: BoxDecoration(
              gradient: LiveTalkColors.cardGradient,
              borderRadius: BorderRadius.circular(99),
              boxShadow: [
                BoxShadow(
                  color: LiveTalkColors.cardEnd.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _AvatarStack(avatarIds: avatars),
                const SizedBox(width: 8),
                const _LiveBars(),
                const SizedBox(width: 6),
                Text(
                  '$label ›',
                  style: (english ? AppTheme.latin : AppTheme.thai)(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.white,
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

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.avatarIds});

  final List<String?> avatarIds;

  static const _size = 26.0;
  static const _overlap = 17.0;

  @override
  Widget build(BuildContext context) {
    if (avatarIds.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      width: _size + 4 + (avatarIds.length - 1) * _overlap,
      height: _size + 4,
      child: Stack(
        children: [
          for (var i = 0; i < avatarIds.length; i++)
            Positioned(
              left: i * _overlap,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: LiveTalkColors.cardStart, width: 2),
                ),
                child: CatalogAvatar(avatarId: avatarIds[i], size: _size),
              ),
            ),
        ],
      ),
    );
  }
}

/// Three small bouncing bars: "audio is live".
class _LiveBars extends StatefulWidget {
  const _LiveBars();

  @override
  State<_LiveBars> createState() => _LiveBarsState();
}

class _LiveBarsState extends State<_LiveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect "reduce motion": static bars.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      width: 13,
      height: 12,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 3,
                  height: still ? 8 : 4 + 8 * _wave(_c.value, i),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  double _wave(double t, int i) {
    final phase = (t + i * 0.28) % 1.0;
    return phase < 0.5 ? phase * 2 : (1 - phase) * 2;
  }
}
