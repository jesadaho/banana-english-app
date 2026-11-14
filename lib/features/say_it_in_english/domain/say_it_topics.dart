import '../../learn/domain/foundation_path.dart';

/// Static topic catalog for the Say It hub.
abstract final class SayItTopics {
  static const bananaCost = 1;

  static bool isFoundationTopic(String topicId) =>
      topicId.startsWith('fnd_v2_') ||
      topicId.startsWith('fnd_v6_') ||
      topicId.startsWith('fnd_v7_') ||
      topicId.startsWith('a2_');

  static const headerBannerAsset =
      'assets/images/say_it_in_english/header_banner.webp';

  static const timeExpressions = SayItTopic(
    id: 'time_expressions',
    titleEn: 'Time Expressions',
    titleTh: 'Time Expressions',
    subtitleEn: 'Talk about time',
    subtitleTh: 'คำพูดเกี่ยวกับเวลา',
    emoji: '⏰',
    accentColor: 0xFFFFC107,
    estimatedMinutes: 3,
    poolSize: 20,
    tagEn: 'TIME',
  );

  static const directions = SayItTopic(
    id: 'directions',
    titleEn: 'Directions',
    titleTh: 'Directions',
    subtitleEn: 'Go straight, turn left, U-turn…',
    subtitleTh: 'บอกทาง ตรงไป เลี้ยวซ้าย ยูเทิร์น…',
    emoji: '🧭',
    accentColor: 0xFF26C6DA,
    estimatedMinutes: 3,
    poolSize: 20,
    tagEn: 'DIRECTIONS',
    isNew: true,
  );

  static const where = SayItTopic(
    id: 'where',
    titleEn: 'Where',
    titleTh: 'Where',
    subtitleEn: 'Ask and talk about places',
    subtitleTh: 'ถามและพูดเรื่องสถานที่',
    emoji: '📍',
    accentColor: 0xFF42A5F5,
    estimatedMinutes: 3,
    poolSize: 20,
    tagEn: 'WHERE',
    isNew: true,
  );

  static const everyAny = SayItTopic(
    id: 'every_any',
    titleEn: 'Every & Any',
    titleTh: 'Every & Any',
    subtitleEn: 'Everyone, anything, anywhere…',
    subtitleTh: 'ทุกคน ทุกอย่าง ทุกที่…',
    emoji: '🌎',
    accentColor: 0xFF26A69A,
    estimatedMinutes: 3,
    poolSize: 20,
    tagEn: 'EVERY & ANY',
    isNew: true,
  );

  static const reactionsExpressions = SayItTopic(
    id: 'reactions_expressions',
    titleEn: 'Reactions & Expressions',
    titleTh: 'Reactions & Expressions',
    subtitleEn: 'Real reactions in English',
    subtitleTh: 'ปฏิกิริยาและสำนวนพูดจริงๆ',
    emoji: '😱',
    accentColor: 0xFFFF7043,
    estimatedMinutes: 3,
    poolSize: 20,
    tagEn: 'REACTIONS',
    isNew: true,
  );

  static const thats = SayItTopic(
    id: 'thats',
    titleEn: "That's",
    titleTh: "That's",
    subtitleEn: 'Common “that’s…” phrases',
    subtitleTh: 'สำนวน That’s… ที่ใช้บ่อย',
    emoji: '👉',
    accentColor: 0xFF5C6BC0,
    estimatedMinutes: 3,
    poolSize: 20,
    tagEn: "THAT'S",
    isNew: true,
  );

  static const firstConversation = SayItTopic(
    id: 'fnd_v2_first_conversation',
    titleEn: 'First Conversation',
    titleTh: 'เปิดบทสนทนา',
    subtitleEn: 'Greet + introduce yourself',
    subtitleTh: 'ทักทายและแนะนำตัว',
    emoji: '👋',
    accentColor: 0xFFFFC107,
    estimatedMinutes: 3,
    poolSize: 14,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const bePolite = SayItTopic(
    id: 'fnd_v2_be_polite',
    titleEn: 'Be Polite',
    titleTh: 'ฝึกคำสุภาพ',
    subtitleEn: 'Polite phrases TH→EN',
    subtitleTh: 'คำสุภาพ ไทย→อังกฤษ',
    emoji: '🙏',
    accentColor: 0xFFEC407A,
    estimatedMinutes: 3,
    poolSize: 14,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const survival = SayItTopic(
    id: 'fnd_v2_survival',
    titleEn: 'Survival English',
    titleTh: 'ภาษาเอาตัวรอด',
    subtitleEn: 'Ask when you don’t understand',
    subtitleTh: 'ถามเมื่อไม่เข้าใจ',
    emoji: '🛟',
    accentColor: 0xFF29B6F6,
    estimatedMinutes: 3,
    poolSize: 14,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const dailyTime = SayItTopic(
    id: 'fnd_v2_daily_time',
    titleEn: 'My Daily Time',
    titleTh: 'เวลากิจวัตรของฉัน',
    subtitleEn: 'Tell the time and routines',
    subtitleTh: 'บอกเวลาและกิจวัตร',
    emoji: '🕐',
    accentColor: 0xFFFFA726,
    estimatedMinutes: 3,
    poolSize: 14,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const peopleFamily = SayItTopic(
    id: 'fnd_v2_people_family',
    titleEn: 'People & Family',
    titleTh: 'คนและครอบครัว',
    subtitleEn: 'Talk about people and family',
    subtitleTh: 'พูดเรื่องคนและครอบครัว',
    emoji: '👥',
    accentColor: 0xFF66BB6A,
    estimatedMinutes: 3,
    poolSize: 14,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const numbersShopping = SayItTopic(
    id: 'fnd_v2_numbers_shopping',
    titleEn: 'Numbers & Shopping',
    titleTh: 'ตัวเลขและการซื้อของ',
    subtitleEn: 'Prices and shopping phrases',
    subtitleTh: 'ราคาและคำซื้อของ',
    emoji: '🛒',
    accentColor: 0xFFAB47BC,
    estimatedMinutes: 3,
    poolSize: 13,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const aboutMe = SayItTopic(
    id: 'fnd_v2_about_me',
    titleEn: 'About Me',
    titleTh: 'เกี่ยวกับฉัน',
    subtitleEn: 'Likes, wants, and abilities',
    subtitleTh: 'ชอบ ต้องการ และความสามารถ',
    emoji: '💬',
    accentColor: 0xFF26A69A,
    estimatedMinutes: 3,
    poolSize: 14,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const askMe = SayItTopic(
    id: 'fnd_v2_ask_me',
    titleEn: 'Ask Me',
    titleTh: 'ถามฉันสิ',
    subtitleEn: 'Practice question phrases',
    subtitleTh: 'ฝึกประโยคคำถาม',
    emoji: '❓',
    accentColor: 0xFF5C6BC0,
    estimatedMinutes: 3,
    poolSize: 14,
    tagEn: 'FOUNDATION',
    isNew: true,
  );

  static const all = <SayItTopic>[
    directions,
    timeExpressions,
    where,
    everyAny,
    reactionsExpressions,
    thats,
  ];

  /// Includes Foundation path topics (opened from Basics, not Games hub).
  static const allIncludingFoundation = <SayItTopic>[
    ...all,
    firstConversation,
    bePolite,
    survival,
    dailyTime,
    peopleFamily,
    numbersShopping,
    aboutMe,
    askMe,
  ];

  static SayItTopic? byId(String id) {
    for (final t in allIncludingFoundation) {
      if (t.id == id) return t;
    }
    return fromFoundationPath(id);
  }

  /// V7 (and other path-only) topics are not in the Games hub catalog.
  static SayItTopic? fromFoundationPath(String topicId) {
    final node = activeLearnPathFor(topicId)?.nodeByContentId(topicId);
    if (node == null || node.type != FoundationNodeType.sayIt) return null;
    final titleEn = node.titleEn.trim();
    if (titleEn.isEmpty) return null;
    final titleTh = node.titleTh.trim();
    return SayItTopic(
      id: topicId,
      titleEn: titleEn,
      titleTh: titleTh.isEmpty ? titleEn : titleTh,
      subtitleEn: 'Read Thai, then say it in English',
      subtitleTh: 'อ่านภาษาไทย แล้วพูดเป็นภาษาอังกฤษ',
      emoji: '🗣️',
      accentColor: 0xFFFFC107,
      estimatedMinutes: node.estimatedMinutes ?? 2,
      poolSize: 5,
      tagEn: 'FOUNDATION',
      isNew: true,
    );
  }

  static int get totalPoolSize => all.fold(0, (sum, t) => sum + t.poolSize);
}

/// One Say It In English topic (Games hub).
class SayItTopic {
  const SayItTopic({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.subtitleEn,
    required this.subtitleTh,
    required this.emoji,
    required this.accentColor,
    this.estimatedMinutes = 3,
    this.poolSize = 20,
    this.locked = false,
    this.isNew = false,
    this.tagEn,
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

  /// Short chip label on the play screen (e.g. `TIME`).
  final String? tagEn;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  String subtitleFor({required bool english}) =>
      english ? subtitleEn : subtitleTh;

  factory SayItTopic.fromJson(Map<String, dynamic> json) {
    return SayItTopic(
      id: json['id'] as String,
      titleEn: json['titleEn'] as String,
      titleTh: json['titleTh'] as String,
      subtitleEn: json['subtitleEn'] as String,
      subtitleTh: json['subtitleTh'] as String,
      emoji: json['emoji'] as String,
      accentColor: json['accentColor'] as int,
      estimatedMinutes: json['estimatedMinutes'] as int? ?? 3,
      poolSize: json['poolSize'] as int? ?? 20,
      locked: json['locked'] as bool? ?? false,
      isNew: json['isNew'] as bool? ?? false,
      tagEn: json['tagEn'] as String?,
    );
  }
}
