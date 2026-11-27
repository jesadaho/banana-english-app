import '../../../domain/entities/entities.dart' show SubscriptionStatus, SubscriptionTier;

class EventRewardTier {
  const EventRewardTier({
    required this.id,
    required this.rankFrom,
    required this.rankTo,
    required this.avatarId,
    required this.nameTh,
    required this.nameEn,
    this.avatarImageUrl,
    this.avatarBgColor,
  });

  final String id;
  final int rankFrom;
  final int rankTo;
  final String avatarId;
  final String nameTh;
  final String nameEn;
  final String? avatarImageUrl;
  final String? avatarBgColor;

  factory EventRewardTier.fromJson(Map<String, dynamic> json) {
    return EventRewardTier(
      id: json['id'] as String? ?? '',
      rankFrom: (json['rankFrom'] as num?)?.toInt() ?? 1,
      rankTo: (json['rankTo'] as num?)?.toInt() ?? 1,
      avatarId: json['avatarId'] as String? ?? '',
      nameTh: json['nameTh'] as String? ?? '',
      nameEn: json['nameEn'] as String? ?? '',
      avatarImageUrl: json['avatarImageUrl'] as String?,
      avatarBgColor: json['avatarBgColor'] as String?,
    );
  }

  String nameFor({required bool english}) => english ? nameEn : nameTh;

  String rankLabel({required bool english}) {
    if (rankFrom == rankTo) {
      return english ? '#$rankFrom' : 'อันดับ $rankFrom';
    }
    return english ? '#$rankFrom–$rankTo' : 'อันดับ $rankFrom–$rankTo';
  }
}

class EventAvatar {
  const EventAvatar({
    required this.id,
    required this.imageUrl,
    required this.nameTh,
    required this.nameEn,
  });

  final String id;
  final String imageUrl;
  final String nameTh;
  final String nameEn;

  factory EventAvatar.fromJson(Map<String, dynamic> json) {
    return EventAvatar(
      id: json['id'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      nameTh: json['nameTh'] as String? ?? '',
      nameEn: json['nameEn'] as String? ?? '',
    );
  }

  String nameFor({required bool english}) => english ? nameEn : nameTh;
}

class ActiveEvent {
  const ActiveEvent({
    required this.id,
    required this.gameKey,
    required this.name,
    required this.status,
    required this.startsAt,
    required this.endsAt,
    required this.rewardTiers,
    this.topicId,
    this.headlineTh,
    this.headlineEn,
    this.bannerImageUrl,
    this.themeColor,
    this.accentColor,
    this.ctaRoute,
  });

  final String id;
  final String gameKey;
  final String? topicId;
  final String name;
  final String status;
  final DateTime startsAt;
  final DateTime endsAt;
  final String? headlineTh;
  final String? headlineEn;
  final String? bannerImageUrl;

  /// Admin theme (#RRGGBB): banner shade / strip background. Null = navy.
  final String? themeColor;

  /// Admin accent (#RRGGBB): event name, headline highlight, Play pill.
  final String? accentColor;
  final String? ctaRoute;
  final List<EventRewardTier> rewardTiers;

  factory ActiveEvent.fromJson(Map<String, dynamic> json) {
    final tiersRaw = json['rewardTiers'];
    return ActiveEvent(
      id: json['id'] as String? ?? '',
      gameKey: json['gameKey'] as String? ?? '',
      topicId: json['topicId'] as String?,
      name: json['name'] as String? ?? '',
      status: json['status'] as String? ?? '',
      startsAt: DateTime.tryParse(json['startsAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      endsAt: DateTime.tryParse(json['endsAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      headlineTh: json['headlineTh'] as String?,
      headlineEn: json['headlineEn'] as String?,
      bannerImageUrl: json['bannerImageUrl'] as String?,
      themeColor: json['themeColor'] as String?,
      accentColor: json['accentColor'] as String?,
      ctaRoute: json['ctaRoute'] as String?,
      rewardTiers: tiersRaw is List
          ? tiersRaw
              .whereType<Map>()
              .map(
                (row) => EventRewardTier.fromJson(
                  Map<String, dynamic>.from(row),
                ),
              )
              .toList()
          : const [],
    );
  }

  String headlineFor({required bool english}) {
    final value = english ? headlineEn : headlineTh;
    if (value != null && value.trim().isNotEmpty) return value.trim();
    return name;
  }

  bool get isActive => status == 'ACTIVE';
}

class EventLeaderboardEntry {
  const EventLeaderboardEntry({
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
  final SubscriptionTier subscriptionTier;

  factory EventLeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return EventLeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString().trim().isNotEmpty == true
          ? json['name'].toString().trim()
          : 'Player',
      score: (json['score'] as num?)?.toInt() ?? 0,
      avatarId: json['avatarId'] as String?,
      isYou: json['isYou'] as bool? ?? false,
      subscriptionTier: SubscriptionStatus.fromJson({'tier': json['subscriptionTier']}).tier,
    );
  }
}

class EventLeaderboard {
  const EventLeaderboard({
    required this.eventId,
    required this.status,
    required this.name,
    required this.startsAt,
    required this.endsAt,
    required this.top,
    required this.rewardTiers,
    this.me,
    this.snapshot = false,
  });

  final String eventId;
  final String status;
  final String name;
  final DateTime startsAt;
  final DateTime endsAt;
  final List<EventLeaderboardEntry> top;
  final EventLeaderboardEntry? me;
  final List<EventRewardTier> rewardTiers;
  final bool snapshot;

  factory EventLeaderboard.fromJson(Map<String, dynamic> json) {
    final topRaw = json['top'];
    final meRaw = json['me'];
    final tiersRaw = json['rewardTiers'];
    return EventLeaderboard(
      eventId: json['eventId'] as String? ?? '',
      status: json['status'] as String? ?? '',
      name: json['name'] as String? ?? '',
      startsAt:
          DateTime.tryParse(json['startsAt'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
      endsAt: DateTime.tryParse(json['endsAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      top: topRaw is List
          ? topRaw
              .whereType<Map>()
              .map(
                (row) => EventLeaderboardEntry.fromJson(
                  Map<String, dynamic>.from(row),
                ),
              )
              .toList()
          : const [],
      me: meRaw is Map
          ? EventLeaderboardEntry.fromJson(Map<String, dynamic>.from(meRaw))
          : null,
      rewardTiers: tiersRaw is List
          ? tiersRaw
              .whereType<Map>()
              .map(
                (row) => EventRewardTier.fromJson(
                  Map<String, dynamic>.from(row),
                ),
              )
              .toList()
          : const [],
      snapshot: json['snapshot'] as bool? ?? false,
    );
  }
}

class EventUnseenReward {
  const EventUnseenReward({
    required this.id,
    required this.eventId,
    required this.eventName,
    required this.avatarId,
    required this.nameTh,
    required this.nameEn,
    required this.rank,
    this.avatarImageUrl,
    this.avatarBgColor,
    this.gameKey,
  });

  final String id;
  final String eventId;
  final String eventName;
  final String? gameKey;
  final String avatarId;
  final String? avatarImageUrl;
  final String? avatarBgColor;
  final String nameTh;
  final String nameEn;
  final int rank;

  factory EventUnseenReward.fromJson(Map<String, dynamic> json) {
    return EventUnseenReward(
      id: json['id'] as String? ?? '',
      eventId: json['eventId'] as String? ?? '',
      eventName: json['eventName'] as String? ?? '',
      gameKey: json['gameKey'] as String?,
      avatarId: json['avatarId'] as String? ?? '',
      avatarImageUrl: json['avatarImageUrl'] as String?,
      avatarBgColor: json['avatarBgColor'] as String?,
      nameTh: json['nameTh'] as String? ?? '',
      nameEn: json['nameEn'] as String? ?? '',
      rank: (json['rank'] as num?)?.toInt() ?? 0,
    );
  }

  String nameFor({required bool english}) => english ? nameEn : nameTh;
}

String? catalogIdForEventGame(String gameKey) {
  switch (gameKey) {
    case 'emoji_speak_endless':
      return 'emoji_speak';
    case 'word_cards_endless':
      return 'speak_card';
    case 'explain_it_challenge':
      return 'explain_it';
    default:
      return null;
  }
}
