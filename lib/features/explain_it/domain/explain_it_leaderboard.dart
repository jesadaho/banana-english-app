import '../../../domain/entities/entities.dart'
    show SubscriptionStatus, SubscriptionTier;

class ExplainItLeaderboardEntry {
  const ExplainItLeaderboardEntry({
    required this.rank,
    required this.name,
    required this.score,
    this.avatarId,
    this.isYou = false,
    this.subscriptionTier = SubscriptionTier.free,
  });

  final int rank;
  final String name;
  final int score;
  final String? avatarId;
  final bool isYou;

  /// Owner's membership → Pro / Pro Max frame on the board.
  final SubscriptionTier subscriptionTier;

  factory ExplainItLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return ExplainItLeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString().trim().isNotEmpty == true
          ? json['name'].toString().trim()
          : 'Player',
      score: (json['score'] as num?)?.toInt() ?? 0,
      avatarId: json['avatarId'] as String?,
      isYou: json['isYou'] as bool? ?? false,
      subscriptionTier:
          SubscriptionStatus.fromJson({'tier': json['subscriptionTier']}).tier,
    );
  }
}

class ExplainItLeaderboard {
  const ExplainItLeaderboard({
    required this.topicId,
    required this.top,
    this.me,
  });

  final String topicId;
  final List<ExplainItLeaderboardEntry> top;
  final ExplainItLeaderboardEntry? me;

  factory ExplainItLeaderboard.fromJson(Map<String, dynamic> json) {
    final topRaw = json['top'];
    final top = topRaw is List
        ? topRaw
            .whereType<Map>()
            .map(
              (e) => ExplainItLeaderboardEntry.fromJson(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : const <ExplainItLeaderboardEntry>[];
    final meRaw = json['me'];
    return ExplainItLeaderboard(
      topicId: json['topicId'] as String? ?? '',
      top: top,
      me: meRaw is Map
          ? ExplainItLeaderboardEntry.fromJson(
              Map<String, dynamic>.from(meRaw),
            )
          : null,
    );
  }
}
