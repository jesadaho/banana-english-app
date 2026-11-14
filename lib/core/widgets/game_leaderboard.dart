import 'package:flutter/material.dart';

import 'package:banana_english/core/widgets/catalog_avatar.dart';
import '../../domain/entities/entities.dart' show SubscriptionTier;
import '../theme/app_colors.dart';

/// Text style builder shared by game leaderboards (`AppTheme.thai` / `latin`).
typedef GameLeaderboardTextStyle = TextStyle Function({
  double? fontSize,
  FontWeight? fontWeight,
  Color? color,
  double? height,
});

/// Leaderboard pieces shared by Emoji Speak Endless and Word Cards Endless:
/// coin medals, catalog avatars and rows. [GameLeaderboardRow.accent] is the
/// game colour (Emoji Speak purple, Word Cards green).

class GameLeaderboardAvatar extends StatelessWidget {
  const GameLeaderboardAvatar({
    super.key,
    required this.avatarId,
    required this.size,
    this.membership = SubscriptionTier.free,
  });

  final String avatarId;
  final double size;

  /// Pro / Pro Max frame — boards are where other learners see you.
  final SubscriptionTier membership;

  @override
  Widget build(BuildContext context) {
    return CatalogAvatar(avatarId: avatarId, size: size, membership: membership);
  }
}

class GameLeaderboardRow extends StatelessWidget {
  const GameLeaderboardRow({
    super.key,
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
  final GameLeaderboardTextStyle textStyle;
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
            GameRankMedal(rank: rank, textStyle: textStyle),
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

/// Soft 3D coin medal for top-3 ranks (~9% larger than the old 28px badge).
class GameRankMedal extends StatelessWidget {
  const GameRankMedal({super.key, required this.rank, required this.textStyle});

  final int rank;
  final GameLeaderboardTextStyle textStyle;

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
          // Coin body + outer rim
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
          // Soft top highlight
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
          // Thin inner rim highlight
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
