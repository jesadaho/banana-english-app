/// Foundation Learn-path catalog the app knows how to render.
enum FoundationPathVersion {
  v2,
  v7;

  static const productionDefault = v7;
  static const playtestDefault = v7;

  /// Remote Config `foundation_path_version` values: `v2` / `v7`.
  /// Missing or unknown values use V7. Set `v2` explicitly to roll back.
  static FoundationPathVersion parse(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'v2':
      case '2':
      case 'foundation_v2':
        return v2;
      default:
        return v7;
    }
  }

  String get endpoint => switch (this) {
        v2 => '/learn-path/foundation-v2',
        v7 => '/learn-path/foundation-v7',
      };

  String get cacheKey => switch (this) {
        v2 => 'foundation_v2_path_cache_v1',
        v7 => 'foundation_v7_path_cache_v7_guided',
      };

  String get fetchedDayKey => switch (this) {
        v2 => 'foundation_v2_path_fetched_day_v1',
        v7 => 'foundation_v7_path_fetched_day_v7_guided',
      };
}

const adventureA2CourseId = 'adventure_a2';

/// Adventure tab body: legacy Everyday English card or the A2 path map.
enum AdventureCourseVersion {
  v2Legacy,
  a2;

  static const productionDefault = a2;
  static const playtestDefault = a2;

  /// Remote Config `adventure_course_version`: `a2` or anything else shows the
  /// A2 map. Set `v2_legacy` explicitly to roll back to Everyday English.
  static AdventureCourseVersion parse(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'v2':
      case 'v2_legacy':
      case 'legacy':
        return v2Legacy;
      default:
        return a2;
    }
  }
}
