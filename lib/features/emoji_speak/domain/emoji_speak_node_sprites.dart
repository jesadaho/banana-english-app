/// Sliced node sprites for the Emoji Speak world map.
abstract final class EmojiSpeakNodeSprites {
  static const _dir = 'assets/images/emoji_speak/nodes';

  static const lockedGrey = '$_dir/locked_grey.webp';
  static const lockedCream = '$_dir/locked_cream.webp';
  static const empty = '$_dir/empty.webp';
  static const currentGlow = '$_dir/current_glow.webp';
  static const progressPartial = '$_dir/progress_partial.webp';
  static const completedCheck = '$_dir/completed_check.webp';
  static const completedPerfect = '$_dir/completed_perfect.webp';
  static const completedStar = '$_dir/completed_star.webp';
  static const numbered = '$_dir/numbered.webp';
  static const starProgress = '$_dir/star_progress.webp';
  static const bossCrown = '$_dir/boss_crown.webp';
  static const bossCurrent = '$_dir/boss_current.webp';

  /// Intrinsic pixel size of each sprite (after slice).
  static const sizes = <String, (double, double)>{
    lockedGrey: (246, 249),
    lockedCream: (243, 252),
    empty: (247, 246),
    currentGlow: (304, 299),
    progressPartial: (252, 251),
    completedCheck: (244, 244),
    completedPerfect: (249, 264),
    completedStar: (271, 263),
    numbered: (246, 247),
    starProgress: (244, 249),
    bossCrown: (275, 298),
    bossCurrent: (335, 353),
  };

  /// Normalized hotspot (circle center) inside the sprite.
  static const hotspots = <String, (double, double)>{
    lockedGrey: (0.50, 0.50),
    lockedCream: (0.50, 0.50),
    empty: (0.50, 0.50),
    currentGlow: (0.50, 0.52),
    progressPartial: (0.50, 0.50),
    completedCheck: (0.50, 0.50),
    completedPerfect: (0.50, 0.50),
    completedStar: (0.50, 0.50),
    numbered: (0.50, 0.49),
    starProgress: (0.50, 0.50),
    bossCrown: (0.50, 0.56),
    bossCurrent: (0.50, 0.52),
  };

  /// Pick sprite for a map node state.
  static String assetFor({
    required bool isBoss,
    required bool locked,
    required bool current,
    required bool completed,
    required bool perfect,
    bool retired = false,
  }) {
    // Permanently unused pad (e.g. awkward first cottage node).
    if (retired) return lockedGrey;
    if (locked) return lockedCream;
    if (isBoss) {
      if (current) return bossCurrent;
      if (completed) return bossCrown;
      return bossCrown;
    }
    // Current keeps glow pad; profile marker sits above it.
    if (current) return currentGlow;
    if (completed) {
      return perfect ? completedPerfect : completedCheck;
    }
    return empty;
  }

  /// Display width so the button face roughly matches [circleDiameter].
  static double displayWidth(String asset, double circleDiameter) {
    // Core circle fills ~most of regular sprites; glow/boss are padded.
    final coreFraction = switch (asset) {
      currentGlow => 0.72,
      bossCurrent => 0.58,
      bossCrown => 0.70,
      completedPerfect || completedStar => 0.82,
      _ => 0.90,
    };
    return circleDiameter / coreFraction;
  }
}
