/// One Describe It pack shown on the Games hub.
class DescribeItTopic {
  const DescribeItTopic({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.emoji,
    required this.accentColor,
    required this.estimatedMinutes,
    required this.poolSize,
    required this.tagEn,
    this.locked = false,
    this.isNew = false,
  });

  final String id;
  final String titleEn;
  final String titleTh;
  final String emoji;
  final int accentColor;
  final int estimatedMinutes;
  final int poolSize;
  final String tagEn;
  final bool locked;
  final bool isNew;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  factory DescribeItTopic.fromJson(Map<String, dynamic> json) {
    return DescribeItTopic(
      id: json['id'] as String,
      titleEn: json['titleEn'] as String? ?? '',
      titleTh: json['titleTh'] as String? ?? '',
      emoji: json['emoji'] as String? ?? '🖼️',
      accentColor: (json['accentColor'] as num?)?.toInt() ?? 0xfff06292,
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 3,
      poolSize: (json['poolSize'] as num?)?.toInt() ?? 5,
      tagEn: json['tagEn'] as String? ?? 'NOW',
      locked: json['locked'] as bool? ?? false,
      isNew: json['isNew'] as bool? ?? false,
    );
  }
}

/// Static fallback catalog when the API list is unavailable.
abstract final class DescribeItTopics {
  static const all = <DescribeItTopic>[
    DescribeItTopic(
      id: 'fnd_v7_u03n05',
      titleEn: 'Look at Me',
      titleTh: 'ดูฉันสิ',
      emoji: '🪞',
      accentColor: 0xfff06292,
      estimatedMinutes: 3,
      poolSize: 6,
      tagEn: 'FEEL',
      isNew: true,
    ),
    DescribeItTopic(
      id: 'fnd_v7_u04n05',
      titleEn: 'A Family Photo',
      titleTh: 'รูปครอบครัว',
      emoji: '🖼️',
      accentColor: 0xfff06292,
      estimatedMinutes: 3,
      poolSize: 5,
      tagEn: 'PEOPLE',
      isNew: true,
    ),
    DescribeItTopic(
      id: 'fnd_v7_u05n05',
      titleEn: 'Inside the Bag',
      titleTh: 'ในกระเป๋า',
      emoji: '🎒',
      accentColor: 0xfff06292,
      estimatedMinutes: 3,
      poolSize: 5,
      tagEn: 'THINGS',
      isNew: true,
    ),
    DescribeItTopic(
      id: 'fnd_v7_u06n06',
      titleEn: 'Two Blue Bags',
      titleTh: 'กระเป๋าสีน้ำเงินสองใบ',
      emoji: '🎒',
      accentColor: 0xfff06292,
      estimatedMinutes: 3,
      poolSize: 8,
      tagEn: 'NEAR',
      isNew: true,
    ),
    DescribeItTopic(
      id: 'fnd_v7_u06n16',
      titleEn: 'Pick Two',
      titleTh: 'เลือกสองอย่าง',
      emoji: '🎒',
      accentColor: 0xfff06292,
      estimatedMinutes: 3,
      poolSize: 8,
      tagEn: 'PICK',
      isNew: true,
    ),
    DescribeItTopic(
      id: 'fnd_v7_u13n05',
      titleEn: "What's Happening Here?",
      titleTh: 'ที่นี่เกิดอะไรขึ้น?',
      emoji: '🖼️',
      accentColor: 0xfff06292,
      estimatedMinutes: 3,
      poolSize: 5,
      tagEn: 'NOW',
      isNew: true,
    ),
  ];

  static DescribeItTopic? byId(String id) {
    for (final topic in all) {
      if (topic.id == id) return topic;
    }
    return null;
  }
}
