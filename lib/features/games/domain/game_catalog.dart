import '../../describe_it/domain/describe_it_pools.dart';

/// Catalog entry for the Games tab.
class GameCatalogItem {
  const GameCatalogItem({
    required this.id,
    required this.titleEn,
    required this.titleTh,
    required this.subtitleEn,
    required this.subtitleTh,
    required this.difficultyLabelEn,
    required this.difficultyLabelTh,
    required this.difficultyStars,
    required this.route,
    this.iconAsset,
    this.iconZoom = 1.08,
    this.emoji,
    this.enabled = true,
    this.requiresPro = false,
    this.isNew = false,
    this.shortSubtitleEn,
    this.shortSubtitleTh,
  });

  final String id;
  final String titleEn;
  final String titleTh;
  final String subtitleEn;
  final String subtitleTh;
  final String difficultyLabelEn;
  final String difficultyLabelTh;
  final int difficultyStars;
  final String route;
  final String? iconAsset;

  /// Games-grid zoom over the squircle asset. `1.08` crops past a dark rim;
  /// edge-to-edge icons (Word Cards) stay at `1.0`.
  final double iconZoom;

  final String? emoji;
  final bool enabled;
  final bool requiresPro;

  /// Shows a NEW badge on the Games grid.
  final bool isNew;

  /// Two-line max blurb for the grid tile (falls back to [subtitleEn]/[subtitleTh]).
  final String? shortSubtitleEn;
  final String? shortSubtitleTh;

  String titleFor({required bool english}) => english ? titleEn : titleTh;

  String subtitleFor({required bool english}) =>
      english ? subtitleEn : subtitleTh;

  String shortSubtitleFor({required bool english}) => english
      ? (shortSubtitleEn ?? subtitleEn)
      : (shortSubtitleTh ?? subtitleTh);

  String difficultyLabelFor({required bool english}) =>
      english ? difficultyLabelEn : difficultyLabelTh;
}

/// Static games available from the Games tab.
abstract final class GameCatalog {
  static const emojiSpeak = GameCatalogItem(
    id: 'emoji_speak',
    titleEn: 'Emoji Speak',
    titleTh: 'Emoji Speak',
    subtitleEn: 'Think of the word, then say it',
    subtitleTh: 'นึกศัพท์แล้วพูดเป็นคำ',
    difficultyLabelEn: 'Easy',
    difficultyLabelTh: 'ง่าย',
    difficultyStars: 1,
    route: '/games/emoji-speak',
    shortSubtitleEn: 'Say the word from an emoji',
    shortSubtitleTh: 'นึกศัพท์จากอีโมจิแล้วพูด',
    iconAsset: 'assets/images/emoji_speak/game_icon.webp',
    emoji: '😊',
  );

  static const sayItInEnglish = GameCatalogItem(
    id: 'say_it_in_english',
    titleEn: 'Say It in English',
    titleTh: 'Say It in English',
    subtitleEn: 'Translate Thai and put the sentence together',
    subtitleTh: 'ต้องแปลงภาษาไทยและเรียงประโยค',
    difficultyLabelEn: 'Medium',
    difficultyLabelTh: 'ปานกลาง',
    difficultyStars: 2,
    route: '/games/say-it-in-english',
    shortSubtitleEn: 'Thai → English',
    shortSubtitleTh: 'แปลไทยเป็นอังกฤษ',
    iconAsset: 'assets/images/say_it_in_english/game_icon.webp',
    emoji: '🎙️',
    enabled: true,
  );

  static const explainIt = GameCatalogItem(
    id: 'explain_it',
    titleEn: 'Explain It',
    titleTh: 'Explain It',
    subtitleEn: 'Invent an explanation and connect several sentences',
    subtitleTh: 'คิดคำอธิบายและเชื่อมหลายประโยคเอง',
    difficultyLabelEn: 'Challenging',
    difficultyLabelTh: 'ท้าทาย',
    difficultyStars: 3,
    route: '/games/explain-it',
    shortSubtitleEn: 'Explain in a few sentences',
    shortSubtitleTh: 'อธิบายต่อกันหลายประโยค',
    iconAsset: 'assets/images/explain_it/game_icon.webp',
    emoji: '💡',
    enabled: true,
  );

  static const describeIt = GameCatalogItem(
    id: 'describe_it',
    titleEn: 'See & Say',
    titleTh: 'See & Say',
    subtitleEn: 'Hear the question, then answer from the picture',
    subtitleTh: 'ฟังคำถามแล้วคิดคำตอบจากภาพ',
    difficultyLabelEn: 'Medium',
    difficultyLabelTh: 'ปานกลาง',
    difficultyStars: 2,
    route: DescribeItPools.hubRoute,
    shortSubtitleEn: 'Answer from the picture',
    shortSubtitleTh: 'ฟังคำถามแล้วตอบจากภาพ',
    iconAsset: 'assets/images/describe_it/game_icon.webp',
    emoji: '🖼️',
    enabled: true,
  );

  static const pronunciation = GameCatalogItem(
    id: 'pronunciation',
    titleEn: 'Pronunciation',
    titleTh: 'การออกเสียง',
    subtitleEn: 'Hear a model, then repeat',
    subtitleTh: 'มีเสียงต้นแบบให้พูดตาม',
    difficultyLabelEn: 'Easy',
    difficultyLabelTh: 'ง่าย',
    difficultyStars: 1,
    route: '/learn/pronunciation',
    shortSubtitleEn: 'Listen, then repeat',
    shortSubtitleTh: 'ฟังเสียงต้นแบบแล้วพูดตาม',
    iconAsset: 'assets/images/learn/speaking.webp',
    emoji: '🎯',
    requiresPro: true,
  );

  static const inOnAt = GameCatalogItem(
    id: 'in_on_at',
    titleEn: 'in · on · at',
    titleTh: 'in · on · at',
    subtitleEn: 'Pick in / on / at for time and place',
    subtitleTh: 'เลือก in / on / at ของเวลาและสถานที่',
    shortSubtitleEn: 'in / on / at with a triangle',
    shortSubtitleTh: 'เลือก in on at ด้วยสามเหลี่ยม',
    difficultyLabelEn: 'Easy',
    difficultyLabelTh: 'ง่าย',
    difficultyStars: 1,
    route: '/games/in-on-at',
    iconAsset: 'assets/images/in_on_at/game_icon.webp',
    emoji: '🔺',
    requiresPro: true,
  );

  static const timeHop = GameCatalogItem(
    id: 'time_hop',
    titleEn: 'Time Hop',
    titleTh: 'Time Hop',
    subtitleEn: 'Hear the chant, then say the verb for each time',
    subtitleTh: 'ฟังเพลง แล้วพูดคำกริยาให้ตรงกับช่วงเวลา',
    shortSubtitleEn: 'Yesterday · Now · Tomorrow',
    shortSubtitleTh: 'เมื่อวาน · ตอนนี้ · พรุ่งนี้',
    difficultyLabelEn: 'Medium',
    difficultyLabelTh: 'ปานกลาง',
    difficultyStars: 2,
    route: '/games/time-hop/intro',
    iconAsset: 'assets/images/time_hop/game_icon.webp',
    iconZoom: 1.0,
    emoji: '⏰',
    isNew: true,
    requiresPro: true,
  );

  static const speakCard = GameCatalogItem(
    id: 'speak_card',
    titleEn: 'Word Cards',
    titleTh: 'Word Cards',
    subtitleEn: 'Remember the cards, then say the picked one',
    subtitleTh: 'จำการ์ด แล้วพูดคำของใบที่ถูกเลือก',
    shortSubtitleEn: 'Remember, then say it',
    shortSubtitleTh: 'จำการ์ดแล้วพูด',
    difficultyLabelEn: 'Easy',
    difficultyLabelTh: 'ง่าย',
    difficultyStars: 1,
    route: '/games/speak-card',
    iconAsset: 'assets/images/speak_card/game_icon.webp',
    iconZoom: 1.0,
    emoji: '🃏',
  );

  static const List<GameCatalogItem> all = [
    speakCard,
    emojiSpeak,
    inOnAt,
    pronunciation,
    timeHop,
    sayItInEnglish,
    describeIt,
    explainIt,
  ];
}
