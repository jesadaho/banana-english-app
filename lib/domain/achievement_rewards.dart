import 'entities/entities.dart';

/// Client-side reward catalog used as display fallback when the API has not
/// yet returned reward metadata (e.g. older production build).
const Map<String, AchievementReward> kAchievementRewardCatalog = {
  'first_hello': AchievementReward(seeds: 20, bananas: 0),
  'first_lesson': AchievementReward(seeds: 20, bananas: 0),
  'first_mission': AchievementReward(seeds: 0, bananas: 1),
  'beginner': AchievementReward(
    seeds: 100,
    bananas: 0,
    outfitId: 'banana_cap',
    outfitNameEn: 'Banana Cap',
    outfitNameTh: 'หมวกกล้วย',
    outfitIconKey: 'banana_cap',
  ),
  'study_time': AchievementReward(seeds: 30, bananas: 0),
  'bookworm': AchievementReward(seeds: 50, bananas: 0),
  'scholar': AchievementReward(seeds: 100, bananas: 0),
  'banana_graduate': AchievementReward(
    seeds: 0,
    bananas: 0,
    outfitId: 'graduation_cap',
    outfitNameEn: 'Graduation Cap',
    outfitNameTh: 'หมวกบัณฑิต',
    outfitIconKey: 'graduation_cap',
  ),
  'say_hello': AchievementReward(seeds: 20, bananas: 0),
  'talkative': AchievementReward(seeds: 50, bananas: 0),
  'smooth_speaker': AchievementReward(seeds: 100, bananas: 0),
  'conversation_master': AchievementReward(
    seeds: 0,
    bananas: 0,
    outfitId: 'headphones',
    outfitNameEn: 'Headphones',
    outfitNameTh: 'หูฟัง',
    outfitIconKey: 'headphones',
  ),
  'streak_3': AchievementReward(seeds: 0, bananas: 2),
  'streak_7': AchievementReward(seeds: 100, bananas: 3),
  'streak_14': AchievementReward(seeds: 200, bananas: 4),
  'streak_30': AchievementReward(
    seeds: 400,
    bananas: 5,
    outfitId: 'flame_jacket',
    outfitNameEn: 'Flame Jacket',
    outfitNameTh: 'แจ็คเก็ตเปลวไฟ',
    outfitIconKey: 'flame_jacket',
  ),
  'crystal_clear': AchievementReward(seeds: 50, bananas: 0),
  'no_hint_hero': AchievementReward(seeds: 50, bananas: 0),
  'english_only': AchievementReward(seeds: 50, bananas: 0),
  'perfect_mission': AchievementReward(seeds: 50, bananas: 0),
  'clear_voice': AchievementReward(
    seeds: 0,
    bananas: 0,
    outfitId: 'studio_microphone',
    outfitNameEn: 'Studio Microphone',
    outfitNameTh: 'ไมค์สตูดิโอ',
    outfitIconKey: 'studio_microphone',
  ),
  'perfect_drill': AchievementReward(seeds: 50, bananas: 0),
  'daily_life_explorer': AchievementReward(seeds: 50, bananas: 0),
  'travel_explorer': AchievementReward(seeds: 50, bananas: 0),
  'work_career_explorer': AchievementReward(seeds: 50, bananas: 0),
  'social_explorer': AchievementReward(seeds: 50, bananas: 0),
  'survival_explorer': AchievementReward(seeds: 50, bananas: 0),
};

AchievementReward? rewardForAchievement(String achievementId) =>
    kAchievementRewardCatalog[achievementId];

const _outfitAssets = <String, String>{
  'banana_cap': 'assets/images/outfits/banana_cap.webp',
  'graduation_cap': 'assets/images/outfits/graduation_cap.webp',
  'headphones': 'assets/images/outfits/headphones.webp',
  'flame_jacket': 'assets/images/outfits/flame_jacket.webp',
  'studio_microphone': 'assets/images/outfits/studio_microphone.webp',
  'glasses': 'assets/images/outfits/glasses.webp',
  'backpack': 'assets/images/outfits/backpack.webp',
};

String? outfitAssetFor(String? iconKey) =>
    iconKey == null ? null : _outfitAssets[iconKey];
