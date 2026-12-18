import '../../../domain/entities/entities.dart';

/// Live Talk host level (badge). Ordered: none < trainee < host < official.
enum LiveTalkHostLevel {
  none,
  trainee,
  host,
  official;

  static LiveTalkHostLevel parse(Object? raw) => switch (raw) {
        'trainee' => trainee,
        'host' => host,
        'official' => official,
        _ => none,
      };
}

/// Pending in-room invite for me: become a Host Trainee, or co-host.
class LiveTalkInvite {
  const LiveTalkInvite({
    required this.id,
    required this.kind,
    required this.roomId,
    required this.inviterName,
    this.inviterAvatarId,
    this.expiresAt,
  });

  final String id;

  /// trainee | cohost
  final String kind;
  final String roomId;
  final String inviterName;
  final String? inviterAvatarId;
  final DateTime? expiresAt;

  bool get isTrainee => kind == 'trainee';

  static LiveTalkInvite? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final inviter = json['inviter'] is Map
        ? Map<String, dynamic>.from(json['inviter'] as Map)
        : const <String, dynamic>{};
    final id = json['id'] as String? ?? '';
    if (id.isEmpty) return null;
    return LiveTalkInvite(
      id: id,
      kind: json['kind'] as String? ?? 'trainee',
      roomId: json['roomId'] as String? ?? '',
      inviterName: inviter['displayName'] as String? ?? 'Host',
      inviterAvatarId: inviter['avatarId'] as String?,
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
    );
  }
}

class LiveTalkPerson {
  const LiveTalkPerson({
    required this.userId,
    required this.displayName,
    this.avatarId,
    this.isHost = false,
    this.mutedByHost = false,
    this.subscriptionTier = SubscriptionTier.free,
    this.role = 'listener',
    this.hostLevel = LiveTalkHostLevel.none,
    this.listenBy,
  });

  final String userId;
  final String displayName;
  final String? avatarId;
  final bool isHost;
  final bool mutedByHost;
  final SubscriptionTier subscriptionTier;

  /// Role in this room: host | cohost | speaker | listener.
  final String role;

  /// Host level badge (Trainee / Host / Official), separate from [role].
  final LiveTalkHostLevel hostLevel;

  /// When a quiet speaker seat moves to listen. Null until the last 30 seconds.
  final DateTime? listenBy;

  bool get isCohost => role == 'cohost';

  factory LiveTalkPerson.fromJson(Map<String, dynamic> json) => LiveTalkPerson(
        userId: json['userId'] as String? ?? '',
        displayName: json['displayName'] as String? ?? 'เพื่อน',
        avatarId: json['avatarId'] as String?,
        isHost: json['isHost'] as bool? ?? false,
        mutedByHost: json['mutedByHost'] as bool? ?? false,
        subscriptionTier:
            SubscriptionStatus.fromJson({'tier': json['subscriptionTier']})
                .tier,
        role: json['role'] as String? ??
            ((json['isHost'] as bool? ?? false) ? 'host' : 'listener'),
        hostLevel: LiveTalkHostLevel.parse(json['hostLevel']),
        listenBy: DateTime.tryParse(json['listenBy'] as String? ?? ''),
      );

  String get initial {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCodes(trimmed.runes.take(1)).toUpperCase();
  }
}

class LiveTalkRoom {
  const LiveTalkRoom({
    required this.id,
    required this.title,
    required this.description,
    required this.minSpeakLevel,
    required this.status,
    required this.speakerCap,
    required this.speakerCount,
    required this.listenerCap,
    required this.listenerCount,
    required this.host,
    this.waitingUntil,
    this.speakers = const [],
    this.listeners = const [],
  });

  final String id;
  final String title;
  final String description;
  final String minSpeakLevel;
  final String status;
  final int speakerCap;
  final int speakerCount;
  final int listenerCap;
  final int listenerCount;
  final LiveTalkPerson host;
  final DateTime? waitingUntil;
  final List<LiveTalkPerson> speakers;
  final List<LiveTalkPerson> listeners;

  bool get isFull => speakerCount >= speakerCap;

  bool get isListenerFull => listenerCount >= listenerCap;

  bool get isLive => status == 'live';

  bool get isWaiting => isLive && waitingUntil != null;

  LiveTalkRoom withoutUser(String userId) {
    if (userId.isEmpty) return this;
    final speakers = this.speakers.where((p) => p.userId != userId).toList();
    final listeners = this.listeners.where((p) => p.userId != userId).toList();
    return LiveTalkRoom(
      id: id,
      title: title,
      description: description,
      minSpeakLevel: minSpeakLevel,
      status: status,
      waitingUntil: waitingUntil,
      speakerCap: speakerCap,
      speakerCount: speakers.length,
      listenerCap: listenerCap,
      listenerCount: listeners.length,
      host: host,
      speakers: speakers,
      listeners: listeners,
    );
  }

  factory LiveTalkRoom.fromJson(Map<String, dynamic> json) {
    List<LiveTalkPerson> people(String key) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => LiveTalkPerson.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    }

    return LiveTalkRoom(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      minSpeakLevel: json['minSpeakLevel'] as String? ?? 'a1',
      status: json['status'] as String? ?? 'live',
      waitingUntil: DateTime.tryParse(json['waitingUntil'] as String? ?? ''),
      speakerCap: (json['speakerCap'] as num?)?.toInt() ?? 8,
      speakerCount: (json['speakerCount'] as num?)?.toInt() ?? 0,
      listenerCap: (json['listenerCap'] as num?)?.toInt() ?? 50,
      listenerCount: (json['listenerCount'] as num?)?.toInt() ?? 0,
      host: json['host'] is Map
          ? LiveTalkPerson.fromJson(
              Map<String, dynamic>.from(json['host'] as Map),
            )
          : const LiveTalkPerson(userId: '', displayName: ''),
      speakers: people('speakers'),
      listeners: people('listeners'),
    );
  }
}

class LiveTalkJoinResult {
  const LiveTalkJoinResult({
    required this.room,
    required this.role,
    required this.livekitUrl,
    required this.token,
    this.officialSpeakTrialUsed = false,
  });

  final LiveTalkRoom room;
  final String role;
  final String livekitUrl;
  final String token;

  /// The one free Official speak is spent, including this join.
  final bool officialSpeakTrialUsed;

  factory LiveTalkJoinResult.fromJson(Map<String, dynamic> json) =>
      LiveTalkJoinResult(
        room: LiveTalkRoom.fromJson(
          Map<String, dynamic>.from(json['room'] as Map? ?? const {}),
        ),
        role: json['role'] as String? ?? 'listener',
        livekitUrl: json['livekitUrl'] as String? ?? '',
        token: json['token'] as String? ?? '',
        officialSpeakTrialUsed: json['officialSpeakTrialUsed'] == true,
      );
}

/// A Live Talk time an Official Host booked on the host web (/host).
class LiveTalkScheduledSession {
  const LiveTalkScheduledSession({
    required this.id,
    required this.title,
    required this.description,
    required this.startsAt,
    required this.endsAt,
    required this.host,
    this.interest = LiveTalkSessionInterest.none,
  });

  final String id;
  final String title;
  final String description;
  final DateTime startsAt;
  final DateTime endsAt;
  final LiveTalkPerson host;

  /// "สนใจ": who tapped it (older API: none).
  final LiveTalkSessionInterest interest;

  bool startedAt(DateTime now) => !startsAt.isAfter(now) && endsAt.isAfter(now);

  static LiveTalkScheduledSession? tryParse(Map<String, dynamic> json) {
    final startsAt = DateTime.tryParse(json['startsAt'] as String? ?? '');
    final endsAt = DateTime.tryParse(json['endsAt'] as String? ?? '');
    final id = json['id'] as String?;
    if (id == null || startsAt == null || endsAt == null) return null;
    final host = json['host'];
    return LiveTalkScheduledSession(
      id: id,
      title: json['title'] as String? ?? 'Live Talk',
      description: json['description'] as String? ?? '',
      startsAt: startsAt.toLocal(),
      endsAt: endsAt.toLocal(),
      host: LiveTalkPerson.fromJson(
        host is Map ? Map<String, dynamic>.from(host) : const {},
      ),
      interest: LiveTalkSessionInterest.fromJson(json['interest']),
    );
  }
}

/// "สนใจ" on an upcoming session: total, whether I tapped it, and up to 4
/// avatar ids (mine first when [mine]).
class LiveTalkSessionInterest {
  const LiveTalkSessionInterest({
    required this.count,
    required this.mine,
    this.avatarIds = const [],
  });

  static const none = LiveTalkSessionInterest(count: 0, mine: false);

  final int count;
  final bool mine;
  final List<String?> avatarIds;

  static LiveTalkSessionInterest fromJson(Object? raw) {
    if (raw is! Map) return none;
    final avatars = raw['avatars'];
    return LiveTalkSessionInterest(
      count: (raw['count'] as num?)?.toInt() ?? 0,
      mine: raw['mine'] == true,
      avatarIds: [
        if (avatars is List)
          for (final a in avatars)
            if (a is Map) a['avatarId'] as String?,
      ],
    );
  }
}

/// CC "💡 ideas": one short answer to the host's question.
class LiveTalkAnswerIdea {
  const LiveTalkAnswerIdea({
    required this.label,
    required this.sentenceEn,
    this.pronunciation,
  });

  /// Thai intent, e.g. "ตอบสั้น ๆ".
  final String label;
  final String sentenceEn;

  /// Thai phonetic reading.
  final String? pronunciation;

  factory LiveTalkAnswerIdea.fromJson(Map<String, dynamic> json) =>
      LiveTalkAnswerIdea(
        label: json['label'] as String? ?? '',
        sentenceEn: json['sentenceEn'] as String? ?? '',
        pronunciation: json['pronunciation'] as String?,
      );
}
