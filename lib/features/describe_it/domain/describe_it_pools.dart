abstract final class DescribeItPools {
  static const dealCount = 5;
  static const bananaCost = 1;
  static const hubRoute = '/games/describe-it';
  static const iconAsset = 'assets/images/describe_it/game_icon.webp';
  static const headerBannerAsset =
      'assets/images/describe_it/header_banner.jpg';
  static const introArtAsset = 'assets/images/describe_it/intro_art.jpg';
  static const tagEn = 'SEE';
  static const emoji = '🖼️';
  static const titleEn = 'See & Say';
  static const titleTh = 'See & Say';
  static const blurbTh = 'ดูภาพ ฟังคำถาม แล้วตอบเป็นภาษาอังกฤษ';
  static const blurbEn =
      'Look at the picture, listen to the question, then answer in English';

  static int dealCountFor(String poolId) {
    if (poolId == 'fnd_v7_u03n05') return 6;
    if (poolId == 'fnd_v7_u06n06' || poolId == 'fnd_v7_u06n16') return 8;
    if (poolId.isEmpty) return dealCount;
    return dealCount;
  }
}
