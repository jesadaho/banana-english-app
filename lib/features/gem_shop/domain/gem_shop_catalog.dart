import '../../settings/domain/default_avatars.dart';

enum GemShopFilter { all, avatars, streak, icons }

enum GemShopItemKind { avatar, streakShield, streakRevival, appIcon }

class GemShopItem {
  const GemShopItem({
    required this.sku,
    required this.kind,
    required this.nameTh,
    required this.nameEn,
    required this.descriptionTh,
    required this.descriptionEn,
    required this.price,
    this.avatar,
    this.assetPath,
    this.iconArtKind,
    this.proOnly = false,
  });

  final String sku;
  final GemShopItemKind kind;
  final String nameTh;
  final String nameEn;
  final String descriptionTh;
  final String descriptionEn;
  final int price;
  final DefaultAvatar? avatar;
  final String? assetPath;

  /// shield | revival | classic | sensei
  final String? iconArtKind;

  /// Shows the gold PRO pill (same as Pro game tiles).
  final bool proOnly;

  String name({required bool english}) => english ? nameEn : nameTh;
  String description({required bool english}) =>
      english ? descriptionEn : descriptionTh;
}

abstract final class GemShopCatalog {
  static const streakShield = GemShopItem(
    sku: 'streak_shield',
    kind: GemShopItemKind.streakShield,
    nameTh: 'Shield Privilege',
    nameEn: 'Shield Privilege',
    descriptionTh: 'ป้องกันสตรีคเมื่อพลาดเรียน 1 วัน',
    descriptionEn: 'Protect your streak if you miss 1 day',
    price: 120,
    assetPath: 'assets/images/gem_shop/shield_privilege.png',
    iconArtKind: 'shield',
  );

  static const streakRevival = GemShopItem(
    sku: 'streak_revival',
    kind: GemShopItemKind.streakRevival,
    nameTh: 'Monthly Revival',
    nameEn: 'Monthly Revival',
    descriptionTh: 'กู้สตรีคที่ขาดได้ 1 ครั้งในเดือนนี้',
    descriptionEn: 'Restore a broken streak once this month',
    price: 300,
    assetPath: 'assets/images/gem_shop/monthly_revival.png',
    iconArtKind: 'revival',
    proOnly: true,
  );

  static const appIconClassic = GemShopItem(
    sku: 'app_icon_classic',
    kind: GemShopItemKind.appIcon,
    nameTh: 'Classic',
    nameEn: 'Classic',
    descriptionTh: 'ไอคอน Banana English แบบเดิม',
    descriptionEn: 'The original Banana English icon',
    price: 0,
    assetPath: 'assets/images/app_icon.png',
    iconArtKind: 'classic',
  );

  static const appIconSenseiB = GemShopItem(
    sku: 'app_icon_sensei_b',
    kind: GemShopItemKind.appIcon,
    nameTh: 'Sensei B',
    nameEn: 'Sensei B',
    descriptionTh: 'The Grammar Boss. You did your homework, right?',
    descriptionEn: 'The Grammar Boss. You did your homework, right?',
    price: 750,
    assetPath: 'assets/images/gem_shop/app_icon_sensei_b.png',
    iconArtKind: 'sensei',
  );

  static const streakItems = [streakShield, streakRevival];
  static const appIcons = [appIconSenseiB, appIconClassic];

  /// Paid, visible catalog avatars (not grant-only / membership-only).
  static List<DefaultAvatar> shopAvatars() {
    return DefaultAvatars.all.where((a) {
      if (a.hidden || a.membersOnly || a.isFree) return false;
      if (a.seedCost <= 0 || a.seedCost >= 99999) return false;
      return true;
    }).toList(growable: false);
  }

  static GemShopItem? avatarItem(DefaultAvatar avatar) {
    return GemShopItem(
      sku: avatar.id,
      kind: GemShopItemKind.avatar,
      nameTh: avatar.nameTh,
      nameEn: avatar.nameEn,
      descriptionTh: 'ปลดล็อกตัวละครสำหรับโปรไฟล์ของคุณ',
      descriptionEn: 'Unlock this character for your profile',
      price: avatar.seedCost,
      avatar: avatar,
    );
  }
}
