/// Teaching-bar denominator for Around Town when the API omits progressMax.
/// Session [maxTurns] is a force-complete ceiling (coffee showed 4/24).
const _fallbackMax = <String, int>{
  'ee_around_town_shopping': 12,
  'ee_around_town_restaurant': 6,
  'ee_around_town_coffee': 6,
  'ee_around_town_convenience': 6,
  'ee_around_town_transport': 6,
  'ee_around_town_smart_shopper': 8,
  'ee_around_town_hotel': 6,
  'ee_around_town_airport': 6,
  'ee_around_town_pharmacy': 6,
  'ee_around_town_survival': 5,
  'ee_around_town_review': 10,
};

int? aroundTownProgressMaxFor(String? lessonId) {
  if (lessonId == null || !lessonId.startsWith('ee_around_town_')) {
    return null;
  }
  return _fallbackMax[lessonId] ?? 6;
}

/// Visible teaching step when [progressTurn] is missing.
/// Intro is the last beat before roleplay; staff asks hide the bar.
int? aroundTownFallbackProgressStep({
  required int progressMax,
  required int currentTurn,
  required int extraTurns,
  required bool isClosingTurn,
  required bool hasRoleplayIntro,
  required bool inActiveRoleplay,
}) {
  if (isClosingTurn) return progressMax;
  if (inActiveRoleplay) return null;
  if (hasRoleplayIntro) {
    return (progressMax - 1).clamp(1, progressMax);
  }
  final compressed = currentTurn - extraTurns;
  final lastTeaching = (progressMax - 1).clamp(1, progressMax);
  return (compressed <= 0 ? 1 : compressed).clamp(1, lastTeaching);
}
