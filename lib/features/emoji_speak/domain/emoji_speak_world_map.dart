/// Normalized (0–1) node on the panoramic Emoji Speak world map.
class EmojiSpeakMapNode {
  const EmojiSpeakMapNode({
    required this.id,
    required this.x,
    required this.y,
    required this.poolId,
    required this.titleEn,
    required this.titleTh,
    this.isBoss = false,
  });

  final int id;
  final double x;
  final double y;
  final String poolId;
  final String titleEn;
  final String titleTh;
  final bool isBoss;

  String titleFor({required bool english}) => english ? titleEn : titleTh;
}

/// One Emoji Speak stage in Journey lesson order (Basics → Everyday English).
class EmojiSpeakMapStage {
  const EmojiSpeakMapStage({
    required this.poolId,
    required this.titleEn,
    required this.titleTh,
  });

  final String poolId;
  final String titleEn;
  final String titleTh;
}

/// Single continuous world map (horizontal scroll, no paging).
abstract final class EmojiSpeakWorldMap {
  static const bgAsset = 'assets/images/emoji_speak/world_map_bg.jpg';

  /// Intrinsic pixel size of cropped [bgAsset] (hi-res path-focused art).
  static const bgWidthPx = 1024.0;
  static const bgHeightPx = 182.0;
  static const bgAspect = bgWidthPx / bgHeightPx;

  /// Lesson order: Basics chapters → Everyday English path.
  static const stages = <EmojiSpeakMapStage>[
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_first_contact',
      titleEn: 'First Contact',
      titleTh: 'First Contact',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_people_around_you',
      titleEn: 'People Around You',
      titleTh: 'คนรอบตัว',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_numbers_daily_utility',
      titleEn: 'Numbers',
      titleTh: 'ตัวเลข',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_expressing_yourself',
      titleEn: 'Express Yourself',
      titleTh: 'แสดงความรู้สึก',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_about_me_daily_routine',
      titleEn: 'Daily Routine',
      titleTh: 'กิจวัตรประจำวัน',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_about_me_food',
      titleEn: 'Food & Drinks',
      titleTh: 'อาหารและเครื่องดื่ม',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_about_me_home',
      titleEn: 'Home',
      titleTh: 'บ้าน',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_about_me_jobs',
      titleEn: 'Jobs',
      titleTh: 'อาชีพ',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_about_me_activities',
      titleEn: 'Activities',
      titleTh: 'กิจกรรม',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_about_me_animals',
      titleEn: 'Animals',
      titleTh: 'สัตว์',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_about_me_personality',
      titleEn: 'Personality',
      titleTh: 'บุคลิกภาพ',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_everyday_life_clothes',
      titleEn: 'Clothes',
      titleTh: 'เสื้อผ้า',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_everyday_life_menu',
      titleEn: 'Menu',
      titleTh: 'เมนู',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_everyday_life_coffee',
      titleEn: 'Coffee',
      titleTh: 'กาแฟ',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_everyday_life_places',
      titleEn: 'Places',
      titleTh: 'สถานที่',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_everyday_life_vehicles',
      titleEn: 'Vehicles',
      titleTh: 'ยานพาหนะ',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_everyday_life_countries',
      titleEn: 'Countries',
      titleTh: 'ประเทศ',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_stories_1',
      titleEn: 'Story 1',
      titleTh: 'เรื่องที่ 1',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_stories_2',
      titleEn: 'Story 2',
      titleTh: 'เรื่องที่ 2',
    ),
    EmojiSpeakMapStage(
      poolId: 'emoji_speak_ee_stories_3',
      titleEn: 'Story 3',
      titleTh: 'เรื่องที่ 3',
    ),
  ];

  /// Path pads spanning cottage → airport.
  static const _pathPads = <(double, double)>[
    // Two early pads stay locked (too cramped for playable stages).
    (0.032, 0.530),
    (0.062, 0.610),
    (0.098, 0.720),
    (0.147, 0.646),
    (0.175, 0.492),
    (0.215, 0.376),
    (0.262, 0.486),
    (0.302, 0.673),
    (0.341, 0.618),
    (0.373, 0.492),
    (0.417, 0.448),
    (0.445, 0.596),
    // Nodes 13–14: snapped to BG pad centers (were drifting off-path).
    (0.477, 0.662),
    (0.516, 0.578),
    (0.551, 0.429),
    (0.586, 0.455),
    (0.610, 0.591),
    (0.642, 0.667),
    (0.673, 0.591),
    (0.690, 0.465),
    (0.716, 0.398),
    (0.755, 0.497),
    (0.788, 0.618),
    (0.824, 0.547),
    (0.863, 0.464),
    (0.905, 0.552),
    (0.936, 0.668),
    (0.972, 0.755),
  ];

  /// Skip the first awkward pad; stages start on node 2.
  static const stagePadOffset = 1;

  static List<EmojiSpeakMapNode> get nodes {
    // Cover every baked pad. Pad [0, stagePadOffset) stays permanently locked.
    // Stages map from node 2; remaining pads stay locked as upcoming.
    return [
      for (var i = 0; i < _pathPads.length; i++)
        if (i < stagePadOffset)
          EmojiSpeakMapNode(
            id: i + 1,
            x: _pathPads[i].$1,
            y: _pathPads[i].$2,
            poolId: '',
            titleEn: '',
            titleTh: '',
            isBoss: false,
          )
        else if (i - stagePadOffset < stages.length)
          EmojiSpeakMapNode(
            id: i + 1,
            x: _pathPads[i].$1,
            y: _pathPads[i].$2,
            poolId: stages[i - stagePadOffset].poolId,
            titleEn: stages[i - stagePadOffset].titleEn,
            titleTh: stages[i - stagePadOffset].titleTh,
            isBoss: false,
          )
        else
          EmojiSpeakMapNode(
            id: i + 1,
            x: _pathPads[i].$1,
            y: _pathPads[i].$2,
            poolId: '',
            titleEn: 'Coming soon',
            titleTh: 'เร็วๆ นี้',
            isBoss: i == _pathPads.length - 1,
          ),
    ];
  }

  /// First incomplete *playable* node index (0-based), or last playable if all done.
  static int currentIndex({
    required bool Function(String poolId) isCompleted,
  }) {
    final list = nodes;
    var lastPlayable = stagePadOffset;
    for (var i = 0; i < list.length; i++) {
      final poolId = list[i].poolId;
      if (poolId.isEmpty) continue;
      lastPlayable = i;
      if (!isCompleted(poolId)) return i;
    }
    return lastPlayable;
  }
}
