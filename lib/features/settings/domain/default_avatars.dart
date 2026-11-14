import 'package:flutter/material.dart';
import '../../../domain/entities/entities.dart';

enum AvatarRarity { common, rare, legendary, pro, proMax }

/// Built-in avatar catalog for Choose Avatar (Set 1).
class DefaultAvatar {
  const DefaultAvatar({
    required this.id,
    required this.assetPath,
    required this.rarity,
    required this.seedCost,
    required this.nameTh,
    required this.nameEn,
    required this.taglineTh,
    required this.taglineEn,
    this.minPerfectStars = 0,
    this.hidden = false,
    this.backgroundColors = const [Color(0xFFFFFFFF)],
    this.layered = false,
  });

  final String id;
  final String assetPath;
  final AvatarRarity rarity;
  final int seedCost;
  final String nameTh;
  final String nameEn;
  final String taglineTh;
  final String taglineEn;

  /// Minimum Perfect Stars from minigames required before unlock.
  final int minPerfectStars;
  final bool hidden;
  final bool layered;
  final List<Color> backgroundColors;
  bool get membersOnly =>
      rarity == AvatarRarity.pro || rarity == AvatarRarity.proMax;
  bool availableFor(SubscriptionTier tier) =>
      !membersOnly ||
      tier == SubscriptionTier.proMax ||
      (rarity == AvatarRarity.pro && tier == SubscriptionTier.pro);

  bool get isFree => !membersOnly && seedCost <= 0;

  String nameFor({required bool english}) => english ? nameEn : nameTh;

  String taglineFor({required bool english}) => english ? taglineEn : taglineTh;
}

/// Mid-tone backgrounds (LINE OpenChat-like). 7 colors reused across all
/// tiers — membership shows through the frame, not the background.
abstract final class AvatarPalette {
  static const periwinkle = [Color(0xFF8F8DEB)];
  static const orchid = [Color(0xFFC38EDB)];
  static const sky = [Color(0xFF6FB7EA)];
  static const mint = [Color(0xFF5CC7AE)];
  static const rose = [Color(0xFFEE8FB6)];
  static const coral = [Color(0xFFF59C8B)];
  static const mango = [Color(0xFFF7C35C)];
}

abstract final class DefaultAvatars {
  static const fallbackAsset = 'assets/images/avatars/bogy_soft.png';

  static const freeIds = {
    'bogy',
    'nana',
    'monkey',
    'thai_dog',
    'orange_cat',
    'rabbit',
    'panda',
    'penguin',
    'chick',
    'hamster',
    'cactus',
    'mini_banana',
    'sunny',
    'zig',
    'bloo'
  };

  static const List<DefaultAvatar> all = [
    DefaultAvatar(
      id: 'bogy',
      assetPath: 'assets/images/avatars/bogy_soft.png',
      layered: true,
      backgroundColors: AvatarPalette.sky,
      rarity: AvatarRarity.common,
      seedCost: 0,
      nameTh: 'โบกี้',
      nameEn: 'Bogy',
      taglineTh: 'หนุ่มน้อยนักจำ',
      taglineEn: 'The little boy who remembers',
    ),
    DefaultAvatar(
      id: 'nana',
      assetPath: 'assets/images/avatars/nana_soft.png',
      layered: true,
      backgroundColors: AvatarPalette.rose,
      rarity: AvatarRarity.common,
      seedCost: 0,
      nameTh: 'นาน่า',
      nameEn: 'Nana',
      taglineTh: 'สาวน้อยพลังบวก',
      taglineEn: 'The positive energy girl',
    ),
    DefaultAvatar(
      id: 'sunny',
      hidden: true,
      assetPath: 'assets/images/avatars/sunny.webp',
      rarity: AvatarRarity.common,
      seedCost: 0,
      nameTh: 'ซันนี่',
      nameEn: 'Sunny',
      taglineTh: 'หนุ่มหมวกกลับหัวยิ้มติดลิ้น',
      taglineEn: 'The playful cap kid with a tongue-out grin',
    ),
    DefaultAvatar(
      id: 'zig',
      hidden: true,
      assetPath: 'assets/images/avatars/zig.webp',
      rarity: AvatarRarity.common,
      seedCost: 0,
      nameTh: 'ซิก',
      nameEn: 'Zig',
      taglineTh: 'ตัวแสบกระเป๋าดาวเคราะห์',
      taglineEn: 'The quirky kid with a planet sling bag',
    ),
    DefaultAvatar(
      id: 'bloo',
      hidden: true,
      assetPath: 'assets/images/avatars/bloo.webp',
      rarity: AvatarRarity.common,
      seedCost: 0,
      nameTh: 'บลู',
      nameEn: 'Bloo',
      taglineTh: 'หูฟูหูฟังดาวกระพริบตา',
      taglineEn: 'The winky floof with star headphones',
    ),
    DefaultAvatar(
      id: 'kenji',
      // Hidden: art no longer matches the set. Owners keep it.
      hidden: true,
      assetPath: 'assets/images/avatars/kenji_soft.png',
      layered: true,
      backgroundColors: AvatarPalette.coral,
      rarity: AvatarRarity.rare,
      seedCost: 500,
      nameTh: 'เคนจิ',
      nameEn: 'Kenji',
      taglineTh: 'หนุ่มแว่นสายเนิร์ดสุดคูล',
      taglineEn: 'Super cool nerd with glasses',
    ),
    DefaultAvatar(
      id: 'sky',
      assetPath: 'assets/images/avatars/sky_soft.png',
      layered: true,
      backgroundColors: AvatarPalette.mango,
      rarity: AvatarRarity.rare,
      seedCost: 500,
      nameTh: 'สกาย',
      nameEn: 'Sky',
      taglineTh: 'สาวติสต์รักอิสระ',
      taglineEn: 'Free-spirited artistic girl',
    ),
    DefaultAvatar(
      id: 'ray',
      assetPath: 'assets/images/avatars/ray_soft.png',
      layered: true,
      backgroundColors: AvatarPalette.sky,
      rarity: AvatarRarity.rare,
      seedCost: 500,
      nameTh: 'เรย์',
      nameEn: 'Ray',
      taglineTh: 'หนุ่มสปอร์ตสายลุย',
      taglineEn: 'The adventurous sporty boy',
    ),
    DefaultAvatar(
      id: 'linda',
      // Retired: only learners who bought her still see her in the picker.
      hidden: true,
      assetPath: 'assets/images/avatars/linda.webp',
      rarity: AvatarRarity.rare,
      seedCost: 700,
      minPerfectStars: 15,
      nameTh: 'ลินดา',
      nameEn: 'Linda',
      taglineTh: 'สาวมั่นใจ รักการเรียนรู้',
      taglineEn: 'Confident learner with heart',
    ),
    DefaultAvatar(
      id: 'captain_banana',
      assetPath: 'assets/images/avatars/captain_banana_soft.png',
      layered: true,
      backgroundColors: AvatarPalette.sky,
      rarity: AvatarRarity.legendary,
      seedCost: 2500,
      nameTh: 'กัปตันบานาน่า',
      nameEn: 'Captain Banana',
      taglineTh: 'ร่างแปลงมนุษย์กล้วย ผู้นำแห่ง Banana Kingdom',
      taglineEn: 'Banana hero, leader of Banana Kingdom',
    ),
    DefaultAvatar(
        id: 'monkey',
        assetPath: 'assets/images/avatars/monkey_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'ลิง',
        nameEn: 'Monkey',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.mint),
    DefaultAvatar(
        id: 'thai_dog',
        assetPath: 'assets/images/avatars/thai_dog_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'หมาไทยหูตั้ง',
        nameEn: 'Thai Dog',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.periwinkle),
    DefaultAvatar(
        id: 'orange_cat',
        assetPath: 'assets/images/avatars/orange_cat_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'แมวส้ม',
        nameEn: 'Orange Cat',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.sky),
    DefaultAvatar(
        id: 'rabbit',
        assetPath: 'assets/images/avatars/rabbit_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'กระต่าย',
        nameEn: 'Rabbit',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.coral),
    DefaultAvatar(
        id: 'panda',
        assetPath: 'assets/images/avatars/panda_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'แพนด้า',
        nameEn: 'Panda',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.mint),
    DefaultAvatar(
        id: 'penguin',
        assetPath: 'assets/images/avatars/penguin_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'เพนกวิน',
        nameEn: 'Penguin',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.mango),
    DefaultAvatar(
        id: 'chick',
        assetPath: 'assets/images/avatars/chick_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'ลูกเจี๊ยบ',
        nameEn: 'Chick',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.periwinkle),
    DefaultAvatar(
        id: 'hamster',
        assetPath: 'assets/images/avatars/hamster_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'แฮมสเตอร์',
        nameEn: 'Hamster',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.orchid),
    DefaultAvatar(
        id: 'cactus',
        assetPath: 'assets/images/avatars/cactus_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'กระบองเพชร',
        nameEn: 'Cactus',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.rose),
    DefaultAvatar(
        id: 'mini_banana',
        assetPath: 'assets/images/avatars/mini_banana_soft.png',
        rarity: AvatarRarity.common,
        seedCost: 0,
        nameTh: 'กล้วยจิ๋ว',
        nameEn: 'Mini Banana',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.orchid),
    DefaultAvatar(
        id: 'owl',
        assetPath: 'assets/images/avatars/owl_soft.png',
        rarity: AvatarRarity.rare,
        seedCost: 500,
        nameTh: 'นกฮูกนักปราชญ์',
        nameEn: 'Owl',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.mint),
    DefaultAvatar(
        id: 'fox',
        assetPath: 'assets/images/avatars/fox_soft.png',
        rarity: AvatarRarity.rare,
        seedCost: 500,
        nameTh: 'จิ้งจอก',
        nameEn: 'Fox',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.periwinkle),
    DefaultAvatar(
        id: 'koala',
        assetPath: 'assets/images/avatars/koala_soft.png',
        rarity: AvatarRarity.rare,
        seedCost: 500,
        nameTh: 'โคอาลา',
        nameEn: 'Koala',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.rose),
    DefaultAvatar(
        id: 'white_elephant',
        assetPath: 'assets/images/avatars/white_elephant_soft.png',
        rarity: AvatarRarity.legendary,
        seedCost: 2500,
        nameTh: 'ช้างเผือก',
        nameEn: 'White Elephant',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.coral),
    DefaultAvatar(
        id: 'dj_tiger',
        assetPath: 'assets/images/avatars/dj_tiger_soft.png',
        rarity: AvatarRarity.pro,
        seedCost: 0,
        nameTh: 'เสือ DJ',
        nameEn: 'Dj Tiger',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.periwinkle),
    DefaultAvatar(
        id: 'banana_astronaut',
        assetPath: 'assets/images/avatars/banana_astronaut_soft.png',
        rarity: AvatarRarity.pro,
        seedCost: 0,
        nameTh: 'นักบินอวกาศกล้วย',
        nameEn: 'Banana Astronaut',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.orchid),
    DefaultAvatar(
        id: 'cool_black_cat',
        assetPath: 'assets/images/avatars/cool_black_cat_soft.png',
        rarity: AvatarRarity.proMax,
        seedCost: 0,
        nameTh: 'แมวดำสาย cool',
        nameEn: 'Cool Black Cat',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.mango),
    DefaultAvatar(
        id: 'street_lion',
        assetPath: 'assets/images/avatars/street_lion_soft.png',
        rarity: AvatarRarity.proMax,
        seedCost: 0,
        nameTh: 'สิงโตสายสตรีท',
        nameEn: 'Street Lion',
        taglineTh: '',
        taglineEn: '',
        layered: true,
        backgroundColors: AvatarPalette.rose),
  ];

  static const defaultId = 'bogy';

  /// Onboarding avatar from About You survey gender.
  static String defaultIdForSurveyGender(String? surveyGender) {
    return switch (surveyGender?.trim()) {
      'female' => 'nana',
      'male' => 'bogy',
      _ => defaultId,
    };
  }

  /// Server / client catalog costs keyed by avatar id.
  static const Map<String, int> seedCostsById = {
    'street_lion': 0,
    'cool_black_cat': 0,
    'banana_astronaut': 0,
    'dj_tiger': 0,
    'white_elephant': 2500,
    'koala': 500,
    'fox': 500,
    'owl': 500,
    'mini_banana': 0,
    'cactus': 0,
    'hamster': 0,
    'chick': 0,
    'penguin': 0,
    'panda': 0,
    'rabbit': 0,
    'orange_cat': 0,
    'thai_dog': 0,
    'monkey': 0,
    'bogy': 0,
    'nana': 0,
    'sunny': 0,
    'zig': 0,
    'bloo': 0,
    'kenji': 500,
    'sky': 500,
    'ray': 500,
    'linda': 700,
    'captain_banana': 2500,
  };

  static const Map<String, int> minPerfectStarsById = {
    'linda': 15,
  };

  static int minPerfectStarsFor(String id) => minPerfectStarsById[id] ?? 0;

  static DefaultAvatar byId(String? id) {
    if (id == null || id.isEmpty) return all.first;
    // Migrate legacy placeholder ids.
    if (id.startsWith('avatar_')) return all.first;
    for (final avatar in all) {
      if (avatar.id == id) return avatar;
    }
    return all.first;
  }

  static String assetForId(String? id) => byId(id).assetPath;

  /// Picker list. A hidden (retired) avatar still shows for learners who
  /// bought it ([purchasedIds]); free retired ones stay hidden.
  static List<DefaultAvatar> byRarity(
    AvatarRarity rarity, {
    Set<String> purchasedIds = const {},
  }) =>
      all
          .where((a) => a.rarity == rarity && isShownInPicker(a, purchasedIds))
          .toList(growable: false);

  static bool isShownInPicker(DefaultAvatar a, Set<String> purchasedIds) =>
      !a.hidden || (!a.isFree && purchasedIds.contains(a.id));

  static bool isKnownId(String id) => seedCostsById.containsKey(id);
}
