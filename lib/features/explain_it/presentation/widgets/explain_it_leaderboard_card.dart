import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/content_locale.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/user_avatar.dart';
import 'package:banana_english/core/widgets/catalog_avatar.dart';
import '../../../../domain/entities/entities.dart' show SubscriptionTier;
import '../../../events/presentation/event_leaderboard_tabs.dart';
import '../../domain/explain_it_leaderboard.dart';
import '../../domain/explain_it_progress.dart';

typedef ExplainItHubTextStyle = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

class ExplainItLeaderboardCard extends ConsumerWidget {
  const ExplainItLeaderboardCard({
    super.key,
    required this.locale,
    required this.english,
    required this.textStyle,
    required this.accent,
    this.initialEvent = false,
  });

  final ContentLocale locale;
  final bool english;
  final ExplainItHubTextStyle textStyle;
  final Color accent;
  final bool initialEvent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(homeProfileProvider);
    final localHigh = ref.watch(explainItChallengeHighScoreProvider);
    final boardAsync = ref.watch(explainItChallengeLeaderboardProvider);

    final board = boardAsync.asData?.value;
    final top = board?.top ?? const <ExplainItLeaderboardEntry>[];
    final me = board?.me;
    final youScore = me?.score ?? localHigh;
    final youRank = me?.rank;
    final youInTop = top.any((row) => row.isYou);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  ContentLocaleResolver.explainItLeaderboard(locale),
                  style: textStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.headingBrown,
                  ),
                ),
              ),
              Text(
                ContentLocaleResolver.explainItLeaderboardDemo(locale),
                style: textStyle(fontSize: 11, color: AppColors.mutedGray),
              ),
            ],
          ),
          const SizedBox(height: 10),
          EventOrClassicBoard(
            initialEvent: initialEvent,
            english: english,
            eventLabel: english ? 'Event' : 'อีเวนต์',
            classicLabel: english ? 'All-time' : 'ตลอดกาล',
            eventTab: EventBoardList(
              gameKey: 'explain_it_challenge',
              english: english,
              accent: accent,
              textStyle: textStyle,
            ),
            classicTab: Column(
              children: [
          if (boardAsync.isLoading && board == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (boardAsync.hasError && board == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Text(
                    english
                        ? 'Couldn\'t load leaderboard'
                        : 'โหลดกระดานไม่สำเร็จ',
                    style: textStyle(fontSize: 13, color: AppColors.mutedGray),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(explainItChallengeLeaderboardProvider),
                    child: Text(
                      english ? 'Retry' : 'ลองอีกครั้ง',
                      style: textStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (top.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                english
                    ? 'Be the first on the board!'
                    : 'เป็นคนแรกบนกระดานเลย!',
                style: textStyle(fontSize: 13, color: AppColors.mutedGray),
              ),
            )
          else
            for (final row in top)
              _LeaderboardRow(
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
                    : _CatalogAvatar(
                        avatarId: row.avatarId ?? 'bogy',
                        size: 40,
                        membership: row.subscriptionTier,
                      ),
                textStyle: textStyle,
                highlight: row.isYou,
                accent: accent,
                youLabel: row.isYou,
              ),
          if (!youInTop)
            _LeaderboardRow(
              name: profile.userName.isEmpty
                  ? ContentLocaleResolver.explainItYou(locale)
                  : profile.userName,
              score: '$youScore',
              rank: youRank ?? 0,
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
              hideRank: youRank == null || youRank <= 0,
            ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogAvatar extends StatelessWidget {
  const _CatalogAvatar({
    required this.avatarId,
    required this.size,
    required this.membership,
  });

  final String avatarId;
  final double size;
  final SubscriptionTier membership;

  @override
  Widget build(BuildContext context) {
    return CatalogAvatar(avatarId: avatarId, size: size, membership: membership);
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.name,
    required this.score,
    required this.rank,
    required this.avatar,
    required this.textStyle,
    required this.highlight,
    required this.accent,
    this.youLabel = false,
    this.hideRank = false,
  });

  final String name;
  final String score;
  final int rank;
  final Widget avatar;
  final ExplainItHubTextStyle textStyle;
  final bool highlight;
  final Color accent;
  final bool youLabel;
  final bool hideRank;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: highlight
            ? AppColors.bananaYellow.withValues(alpha: 0.22)
            : AppColors.creamBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          if (hideRank)
            SizedBox(
              width: 31,
              child: Text(
                '—',
                textAlign: TextAlign.center,
                style: textStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.mutedGray,
                ),
              ),
            )
          else
            _RankMedal(rank: rank, textStyle: textStyle),
          const SizedBox(width: 10),
          avatar,
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                if (youLabel) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'YOU',
                      style: textStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.headingBrown,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            score,
            style: textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.headingBrown,
            ),
          ),
        ],
      ),
    );
  }
}

class _RankMedal extends StatelessWidget {
  const _RankMedal({required this.rank, required this.textStyle});

  final int rank;
  final ExplainItHubTextStyle textStyle;

  static const double _size = 31;

  @override
  Widget build(BuildContext context) {
    if (rank > 3) {
      return Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.mutedGray.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Text(
          '$rank',
          style: textStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.mutedGray,
          ),
        ),
      );
    }

    final (:top, :bottom, :rim, :digit) = switch (rank) {
      1 => (
          top: const Color(0xFFFFD83D),
          bottom: const Color(0xFFFFB800),
          rim: const Color(0xFFE0A000),
          digit: const Color(0xFF5C3A00),
        ),
      2 => (
          top: const Color(0xFFE5EDF1),
          bottom: const Color(0xFFAEBCC4),
          rim: const Color(0xFF8FA0AA),
          digit: const Color(0xFF3A454C),
        ),
      _ => (
          top: const Color(0xFFF0A24B),
          bottom: const Color(0xFFC96B20),
          rim: const Color(0xFFA85A18),
          digit: const Color(0xFF4A2A0A),
        ),
    };

    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: rim.withValues(alpha: 0.35),
            blurRadius: 3,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [top, bottom],
              ),
              border: Border.all(color: rim, width: 1.4),
            ),
          ),
          Positioned(
            top: 3,
            left: 5,
            right: 5,
            height: 9,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.55),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.all(2.2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.28),
                width: 0.8,
              ),
            ),
          ),
          Text(
            '$rank',
            style: textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: digit,
            ),
          ),
        ],
      ),
    );
  }
}
