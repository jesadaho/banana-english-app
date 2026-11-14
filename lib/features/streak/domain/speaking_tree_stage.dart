class SpeakingTreeStage {
  const SpeakingTreeStage({
    required this.milestoneDay,
    required this.title,
    required this.description,
    required this.treeAsset,
    this.characterAsset,
    this.treeLiftFactor = 0,
  });

  final int milestoneDay;
  final String title;
  final String description;
  final String treeAsset;
  final String? characterAsset;

  /// Fraction of screen height to raise the tree so the dirt sits on the
  /// upper stone disk (assets place later mounds too low).
  final double treeLiftFactor;

  bool isMilestone(int streakDays) => streakDays == milestoneDay;

  String sceneAsset(int streakDays) {
    if (streakDays == 100) return '${_assetRoot}scene-day100.webp';
    if (streakDays == 60) return '${_assetRoot}scene-day60.webp';
    if (streakDays == 30) return '${_assetRoot}scene-day30.webp';
    return '${_assetRoot}scene-daytime.webp';
  }
}

const _assetRoot = 'assets/images/streak/speaking_tree/';
const speakingTreeMilestoneDays = <int>{3, 7, 14, 30, 60, 100};

SpeakingTreeStage speakingTreeStageFor(int streakDays) {
  if (streakDays >= 100) {
    return const SpeakingTreeStage(
      milestoneDay: 100,
      title: 'ต้นไม้แห่งเสียง',
      description: 'เสียงของคุณเติบโตเป็นต้นไม้มหัศจรรย์แล้ว',
      treeAsset: '${_assetRoot}tree-day100.webp',
      treeLiftFactor: 0.186,
    );
  }
  if (streakDays >= 60) {
    return const SpeakingTreeStage(
      milestoneDay: 60,
      title: 'ผลแห่งการสื่อสาร',
      description: 'การฝึกของคุณเริ่มผลิดอกออกผลแล้ว',
      treeAsset: '${_assetRoot}tree-day60.webp',
      treeLiftFactor: 0.186,
    );
  }
  if (streakDays >= 30) {
    return const SpeakingTreeStage(
      milestoneDay: 30,
      title: 'ดอกแรกผลิบาน',
      description: 'ความมั่นใจของคุณกำลังผลิบาน',
      treeAsset: '${_assetRoot}tree-day30.webp',
      treeLiftFactor: 0.133,
      characterAsset: '${_assetRoot}capybara-day30.webp',
    );
  }
  if (streakDays >= 14) {
    return const SpeakingTreeStage(
      milestoneDay: 14,
      title: 'กิ่งแรกแข็งแรง',
      description: 'ประโยคของคุณทำให้ต้นไม้แข็งแรงขึ้น',
      treeAsset: '${_assetRoot}tree-day14.webp',
      treeLiftFactor: 0.109,
      characterAsset: '${_assetRoot}bird-day14.webp',
    );
  }
  if (streakDays >= 7) {
    return const SpeakingTreeStage(
      milestoneDay: 7,
      title: 'ต้นอ่อนแห่งเสียง',
      description: 'เสียงของคุณเริ่มเติบโตอย่างมหัศจรรย์',
      treeAsset: '${_assetRoot}tree-day7.webp',
      treeLiftFactor: 0.106,
    );
  }
  if (streakDays >= 3) {
    return const SpeakingTreeStage(
      milestoneDay: 3,
      title: 'หน่อแห่งความกล้า',
      description: 'ความกล้าของคุณเริ่มเติบโตแล้ว',
      treeAsset: '${_assetRoot}tree-day3.webp',
      treeLiftFactor: 0.031,
    );
  }
  return const SpeakingTreeStage(
    milestoneDay: 1,
    title: 'เมล็ดแห่งเสียง',
    description: 'เสียงแรกของคุณปลุกเมล็ดวิเศษแล้ว',
    treeAsset: '${_assetRoot}tree-day1.webp',
    treeLiftFactor: 0.022,
  );
}

bool isSpeakingTreeMilestone(int streakDays) =>
    speakingTreeMilestoneDays.contains(streakDays);
