/// Client-side XP → level progression for the My Journey profile card.
///
/// Thresholds match the mockup (Level 3 at 3,280 total XP → 1,280 / 2,000):
/// - Levels 1–2: 1,000 XP each
/// - Level 3+: 2,000 XP each
class UserLevelProgress {
  const UserLevelProgress({
    required this.level,
    required this.xpInLevel,
    required this.xpRequired,
    required this.xpToNextLevel,
  });

  /// 1-based user level.
  final int level;

  /// XP earned toward the current level (0 … [xpRequired]).
  final int xpInLevel;

  /// XP needed to clear the current level.
  final int xpRequired;

  /// Remaining XP before the next level (`xpRequired - xpInLevel`).
  final int xpToNextLevel;

  double get progressFraction {
    if (xpRequired <= 0) return 0;
    return (xpInLevel / xpRequired).clamp(0.0, 1.0);
  }

  static int xpRequiredForLevel(int level) {
    if (level <= 2) return 1000;
    return 2000;
  }

  /// Derives level progress from total accumulated XP.
  static UserLevelProgress fromTotalXp(int totalXp) {
    var remaining = totalXp < 0 ? 0 : totalXp;
    var level = 1;

    while (true) {
      final required = xpRequiredForLevel(level);
      if (remaining < required) {
        return UserLevelProgress(
          level: level,
          xpInLevel: remaining,
          xpRequired: required,
          xpToNextLevel: required - remaining,
        );
      }
      remaining -= required;
      level++;
    }
  }
}
