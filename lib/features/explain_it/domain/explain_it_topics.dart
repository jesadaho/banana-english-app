/// Static topic catalog for the Explain It hub.
abstract final class ExplainItTopics {
  static const bananaCost = 1;
  static const challengeId = 'challenge';
  static const challengeDealCount = 10;
  static const practiceDealCount = 7;
  static const gameIconAsset = 'assets/images/explain_it/game_icon.webp';
  static const headerBannerAsset = 'assets/images/explain_it/header_banner.webp';

  static const everyday_objects = ExplainItTopic(
    id: 'everyday_objects',
    titleEn: 'Everyday Objects',
    titleTh: 'สิ่งของในชีวิตประจำวัน',
    subtitleEn: 'Explain everyday objects',
    subtitleTh: 'อธิบายสิ่งของรอบตัว',
    emoji: '🧳',
    accentColor: 0xFF26A69A,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'EASY',
    tier: 1,
    isNew: true,
  );

  static const places = ExplainItTopic(
    id: 'places',
    titleEn: 'Places',
    titleTh: 'สถานที่',
    subtitleEn: 'Explain places',
    subtitleTh: 'อธิบายสถานที่',
    emoji: '📍',
    accentColor: 0xFF42A5F5,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'EASY',
    tier: 1,
    isNew: true,
  );

  static const daily_actions = ExplainItTopic(
    id: 'daily_actions',
    titleEn: 'Daily Actions',
    titleTh: 'กิจกรรมประจำวัน',
    subtitleEn: 'Explain daily actions',
    subtitleTh: 'อธิบายกิจกรรมประจำวัน',
    emoji: '🗓️',
    accentColor: 0xFF66BB6A,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'EASY',
    tier: 1,
    isNew: true,
  );

  static const jobs = ExplainItTopic(
    id: 'jobs',
    titleEn: 'Jobs',
    titleTh: 'อาชีพ',
    subtitleEn: 'Explain jobs',
    subtitleTh: 'อธิบายอาชีพ',
    emoji: '💼',
    accentColor: 0xFFFFA726,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'MEDIUM',
    tier: 2,
    isNew: true,
  );

  static const food_drink = ExplainItTopic(
    id: 'food_drink',
    titleEn: 'Food & Drink',
    titleTh: 'อาหารและเครื่องดื่ม',
    subtitleEn: 'Explain food and drink',
    subtitleTh: 'อธิบายอาหารและเครื่องดื่ม',
    emoji: '🍽️',
    accentColor: 0xFFEF5350,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'MEDIUM',
    tier: 2,
    isNew: true,
  );

  static const weather = ExplainItTopic(
    id: 'weather',
    titleEn: 'Weather',
    titleTh: 'อากาศ',
    subtitleEn: 'Explain weather',
    subtitleTh: 'อธิบายอากาศ',
    emoji: '🌤️',
    accentColor: 0xFF29B6F6,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'MEDIUM',
    tier: 2,
    isNew: true,
  );

  static const animals = ExplainItTopic(
    id: 'animals',
    titleEn: 'Animals',
    titleTh: 'สัตว์',
    subtitleEn: 'Explain animals',
    subtitleTh: 'อธิบายสัตว์',
    emoji: '🐾',
    accentColor: 0xFFAB47BC,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'MEDIUM',
    tier: 2,
    isNew: true,
  );

  static const feelings = ExplainItTopic(
    id: 'feelings',
    titleEn: 'Feelings',
    titleTh: 'ความรู้สึก',
    subtitleEn: 'Explain feelings',
    subtitleTh: 'อธิบายความรู้สึก',
    emoji: '💭',
    accentColor: 0xFFEC407A,
    estimatedMinutes: 4,
    poolSize: 20,
    tagEn: 'HARD',
    tier: 3,
    isNew: true,
  );

  static const all = <ExplainItTopic>[
    everyday_objects,
    places,
    daily_actions,
    jobs,
    food_drink,
    weather,
    animals,
    feelings,
  ];

  static const challenge = ExplainItTopic(
    id: challengeId,
    titleEn: 'Challenge',
    titleTh: 'Challenge',
    subtitleEn: '10 mixed questions',
    subtitleTh: '10 คำถามผสม',
    emoji: '⚡',
    accentColor: 0xFF5A2DAE,
    estimatedMinutes: 5,
    poolSize: challengeDealCount,
    tagEn: 'CHALLENGE',
    tier: 0,
    bananaCost: bananaCost,
  );

  static bool isChallenge(String id) => id == challengeId;

  static ExplainItTopic? byId(String id) {
    if (isChallenge(id)) return challenge;
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }

  static List<ExplainItTopic> topicsForTier(int tier) =>
      all.where((t) => t.tier == tier).toList(growable: false);

  static String difficultyLabel(int tier, {required bool english}) {
    switch (tier) {
      case 1:
        return english ? 'Easy' : 'ง่าย';
      case 2:
        return english ? 'Medium' : 'ปานกลาง';
      case 3:
        return english ? 'Hard' : 'ยาก';
      default:
        return english ? 'Challenge' : 'Challenge';
    }
  }

  /// ARGB colors for Easy / Medium / Hard pills.
  static int difficultyColorValue(int tier) {
    switch (tier) {
      case 1:
        return 0xFF2ECC71;
      case 2:
        return 0xFFD4A574;
      case 3:
        return 0xFFE91E8C;
      default:
        return 0xFF5A2DAE;
    }
  }

  /// Prefer bundled emoji/accent for known topics (API may lag deploy).
  static ExplainItTopic withLocalCatalogOverrides(ExplainItTopic topic) {
    final local = byId(topic.id);
    if (local == null) return topic;
    return ExplainItTopic(
      id: topic.id,
      titleEn: topic.titleEn,
      titleTh: topic.titleTh,
      subtitleEn: topic.subtitleEn,
      subtitleTh: topic.subtitleTh,
      emoji: local.emoji,
      accentColor: local.accentColor,
      estimatedMinutes: topic.estimatedMinutes,
      poolSize: topic.poolSize,
      locked: topic.locked,
      isNew: topic.isNew,
      tagEn: topic.tagEn ?? local.tagEn,
      tier: topic.tier != 0 ? topic.tier : local.tier,
      unlocked: topic.unlocked || local.unlocked,
      bananaCost: topic.bananaCost,
    );
  }
}

/// One Explain It topic (Games hub).
class ExplainItTopic {
  const ExplainItTopic({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.subtitleEn,
    required this.subtitleTh,
    required this.emoji,
    required this.accentColor,
    this.estimatedMinutes = 4,
    this.poolSize = 20,
    this.locked = false,
    this.isNew = false,
    this.tagEn,
    this.tier = 1,
    this.unlocked = false,
    this.bananaCost = 1,
  });

  final String id;
  final String titleEn;
  final String titleTh;
  final String subtitleEn;
  final String subtitleTh;
  final String emoji;
  final int accentColor;
  final int estimatedMinutes;
  final int poolSize;
  final bool locked;
  final bool isNew;
  final String? tagEn;
  final int tier;
  final bool unlocked;
  final int bananaCost;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  String subtitleFor({required bool english}) =>
      english ? subtitleEn : subtitleTh;

  factory ExplainItTopic.fromJson(Map<String, dynamic> json) {
    return ExplainItTopic(
      id: json['id'] as String,
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? '',
      subtitleEn: json['subtitleEn'] as String? ?? '',
      subtitleTh: json['subtitleTh'] as String? ?? '',
      emoji: json['emoji'] as String? ?? '🎯',
      accentColor: (json['accentColor'] as num?)?.toInt() ?? 0xFF26A69A,
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 4,
      poolSize: (json['poolSize'] as num?)?.toInt() ?? 20,
      locked: json['locked'] as bool? ?? false,
      isNew: json['isNew'] as bool? ?? false,
      tagEn: json['tagEn'] as String?,
      tier: (json['tier'] as num?)?.toInt() ?? 1,
      unlocked: json['unlocked'] as bool? ?? false,
      bananaCost: (json['bananaCost'] as num?)?.toInt() ?? 1,
    );
  }
}
