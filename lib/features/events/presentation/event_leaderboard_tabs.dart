import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/catalog_avatar.dart';
import '../../../core/widgets/game_leaderboard.dart';
import '../../../core/widgets/user_avatar.dart';
import '../data/events_repository.dart';
import '../domain/event_models.dart';

class EventLeaderboardTabs extends StatelessWidget {
  const EventLeaderboardTabs({
    super.key,
    required this.eventTab,
    required this.classicTab,
    required this.classicLabel,
    required this.eventLabel,
    required this.english,
    this.initialEvent = false,
  });

  final Widget eventTab;
  final Widget classicTab;
  final String classicLabel;
  final String eventLabel;
  final bool english;
  final bool initialEvent;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialEvent ? 0 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabBar(
            labelColor: AppColors.headingBrown,
            unselectedLabelColor: AppColors.mutedGray,
            indicatorColor: AppColors.bananaYellow,
            labelStyle: (english ? AppTheme.latin : AppTheme.thai)(
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
            tabs: [
              Tab(text: eventLabel),
              Tab(text: classicLabel),
            ],
          ),
          const SizedBox(height: 10),
          eventTab,
          // TabBarView needs a bounded height; we swap instead.
        ],
      ),
    );
  }
}

class EventOrClassicBoard extends StatefulWidget {
  const EventOrClassicBoard({
    super.key,
    required this.eventTab,
    required this.classicTab,
    required this.classicLabel,
    required this.eventLabel,
    required this.english,
    this.initialEvent = false,
    this.expand = false,
    this.rewardGameKey,
  });

  /// Event game whose reward shows top-right (defaults to [eventTab]'s game).
  final String? rewardGameKey;

  final Widget eventTab;
  final Widget classicTab;
  final String classicLabel;
  final String eventLabel;
  final bool english;
  final bool initialEvent;
  final bool expand;

  @override
  State<EventOrClassicBoard> createState() => _EventOrClassicBoardState();
}

class _EventOrClassicBoardState extends State<EventOrClassicBoard> {
  late bool _event = widget.initialEvent;

  String? get _rewardGameKey {
    if (widget.rewardGameKey != null) return widget.rewardGameKey;
    final tab = widget.eventTab;
    return tab is EventBoardList ? tab.gameKey : null;
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = widget.english ? AppTheme.latin : AppTheme.thai;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _BoardChip(
              label: widget.eventLabel,
              selected: _event,
              textStyle: textStyle,
              onTap: () => setState(() => _event = true),
            ),
            const SizedBox(width: 8),
            _BoardChip(
              label: widget.classicLabel,
              selected: !_event,
              textStyle: textStyle,
              onTap: () => setState(() => _event = false),
            ),
            const Spacer(),
            if (_event && _rewardGameKey != null)
              EventRewardBadge(gameKey: _rewardGameKey!, english: widget.english),
          ],
        ),
        const SizedBox(height: 10),
        if (widget.expand)
          Expanded(child: _event ? widget.eventTab : widget.classicTab)
        else
          _event ? widget.eventTab : widget.classicTab,
      ],
    );
  }
}

class _BoardChip extends StatelessWidget {
  const _BoardChip({
    required this.label,
    required this.selected,
    required this.textStyle,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final TextStyle Function({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.bananaYellow : AppColors.creamBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.bananaYellow : AppColors.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: textStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.headingBrown,
          ),
        ),
      ),
    );
  }
}

class EventBoardList extends ConsumerWidget {
  const EventBoardList({
    super.key,
    required this.gameKey,
    required this.english,
    required this.accent,
    required this.textStyle,
  });

  final String gameKey;
  final bool english;
  final Color accent;
  final GameLeaderboardTextStyle textStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(eventForGameProvider(gameKey));
    if (event == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          english ? 'No event this month' : 'เดือนนี้ยังไม่มีอีเวนต์',
          textAlign: TextAlign.center,
          style: textStyle(fontSize: 13, color: AppColors.mutedGray),
        ),
      );
    }
    final boardAsync = ref.watch(eventLeaderboardProvider(event.id));
    final board = boardAsync.asData?.value;
    if (boardAsync.isLoading && board == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (boardAsync.hasError && board == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          english ? 'Couldn\'t load event board' : 'โหลดกระดานอีเวนต์ไม่สำเร็จ',
          textAlign: TextAlign.center,
          style: textStyle(fontSize: 13, color: AppColors.mutedGray),
        ),
      );
    }
    final top = board?.top ?? const <EventLeaderboardEntry>[];
    if (top.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          english
              ? 'Competition starts ${_shortDate(event.startsAt)}'
              : 'แข่งขันเริ่ม ${_shortDate(event.startsAt)}',
          textAlign: TextAlign.center,
          style: textStyle(fontSize: 13, color: AppColors.mutedGray),
        ),
      );
    }
    // Show every rewarded rank (Top 30 event → 30 rows), at least 10.
    final rewardCutoff = event.rewardTiers.fold<int>(
      0,
      (max, tier) => tier.rankTo > max ? tier.rankTo : max,
    );
    final visible = top.take(rewardCutoff.clamp(10, 100)).toList();
    final me = board?.me ??
        top.where((row) => row.isYou).firstOrNull;
    final youInTop = visible.any((row) => row.isYou);
    // The board is full up to the last rewarded rank: draw the reward line
    // and tell an outside player how far the cutoff is.
    final cutoffRow = rewardCutoff > 0 && top.length >= rewardCutoff
        ? top[rewardCutoff - 1]
        : null;
    final pointsToCutoff = cutoffRow != null && me != null && !youInTop
        ? cutoffRow.score - me.score + 1
        : null;
    return Column(
      children: [
        for (final row in visible)
          GameLeaderboardRow(
            name: row.name,
            score: '${row.score}',
            rank: row.rank,
            avatar: row.isYou
                ? const UserAvatar(
                    size: 40,
                    borderWidth: 0,
                    showShadow: false,
                    showMembershipFrame: true,
                  )
                : GameLeaderboardAvatar(
                    avatarId: row.avatarId ?? 'bogy',
                    size: 40,
                    membership: row.subscriptionTier,
                  ),
            textStyle: textStyle,
            highlight: row.isYou,
            accent: accent,
            youLabel: row.isYou,
          ),
        if (cutoffRow != null)
          _RewardCutoffLine(
            label: english
                ? 'Top $rewardCutoff win the reward'
                : 'Top $rewardCutoff ได้รับรางวัล',
            accent: accent,
            textStyle: textStyle,
          ),
        if (!youInTop && me != null)
          GameLeaderboardRow(
            name: me.name,
            score: '${me.score}',
            rank: me.rank,
            avatar: const UserAvatar(
              size: 40,
              borderWidth: 0,
              showShadow: false,
              showMembershipFrame: true,
            ),
            textStyle: textStyle,
            highlight: true,
            accent: accent,
            youLabel: true,
          ),
        if (pointsToCutoff != null && pointsToCutoff > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              english
                  ? '${_formatScore(pointsToCutoff)} more points to reach Top $rewardCutoff'
                  : 'อีก ${_formatScore(pointsToCutoff)} คะแนนถึง Top $rewardCutoff',
              textAlign: TextAlign.center,
              style: textStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
      ],
    );
  }
}

String _formatScore(int value) {
  final digits = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// Dashed-feel divider under the last rewarded rank.
class _RewardCutoffLine extends StatelessWidget {
  const _RewardCutoffLine({
    required this.label,
    required this.accent,
    required this.textStyle,
  });

  final String label;
  final Color accent;
  final GameLeaderboardTextStyle textStyle;

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(height: 1.5, color: accent.withValues(alpha: 0.35)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '🏆 $label',
              style: textStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
          line,
        ],
      ),
    );
  }
}

String _shortDate(DateTime date) {
  final d = date.toLocal();
  return '${d.day}/${d.month}';
}

/// Top-right of the event board: the limited-edition reward avatar, its name
/// and who wins it. Tap → bigger preview with every reward tier.
class EventRewardBadge extends ConsumerWidget {
  const EventRewardBadge({super.key, required this.gameKey, required this.english});

  final String gameKey;
  final bool english;

  static const _gold = Color(0xFFB8860B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(eventForGameProvider(gameKey));
    final tiers = [...?event?.rewardTiers]..sort((a, b) => a.rankFrom.compareTo(b.rankFrom));
    if (tiers.isEmpty) return const SizedBox.shrink();
    final best = tiers.first;
    final topN = tiers.fold<int>(0, (max, t) => t.rankTo > max ? t.rankTo : max);
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    return Semantics(
      button: true,
      label: '${best.nameFor(english: english)}, limited edition reward',
      child: InkWell(
        onTap: () => _showRewards(context, tiers),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF2D27A)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CatalogAvatar(
                avatarId: best.avatarId,
                size: 36,
                imageUrl: best.avatarImageUrl,
                imageBgColor: best.avatarBgColor,
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'LIMITED EDITION',
                      style: AppTheme.latin(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: _gold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      best.nameFor(english: english),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.headingBrown,
                      ),
                    ),
                    Text(
                      english ? 'Top $topN win' : 'Top $topN ได้รับ',
                      style: textStyle(fontSize: 10.5, color: AppColors.mutedGray),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRewards(BuildContext context, List<EventRewardTier> tiers) {
    final textStyle = english ? AppTheme.latin : AppTheme.thai;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'LIMITED EDITION',
                style: AppTheme.latin(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: _gold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                english ? 'Event avatar' : 'Avatar จากอีเวนต์',
                style: textStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.headingBrown),
              ),
              const SizedBox(height: 16),
              for (final tier in tiers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      CatalogAvatar(
                        avatarId: tier.avatarId,
                        size: 72,
                        imageUrl: tier.avatarImageUrl,
                        imageBgColor: tier.avatarBgColor,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tier.nameFor(english: english),
                              style: textStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.headingBrown),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              english
                                  ? '${tier.rankLabel(english: true)} at the end of the event'
                                  : '${tier.rankLabel(english: false)} เมื่อจบอีเวนต์',
                              style: textStyle(fontSize: 13, color: AppColors.mutedGray),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                english
                    ? 'Only during this event — it won\'t come back.'
                    : 'มีเฉพาะอีเวนต์นี้เท่านั้น',
                textAlign: TextAlign.center,
                style: textStyle(fontSize: 12, color: AppColors.mutedGray),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
