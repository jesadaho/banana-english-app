import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/api_config.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/feature_flags_remote_config.dart';
import '../../story_talk/domain/story_talk.dart' show storyTalkIds;
import '../domain/foundation_path.dart';
import '../domain/foundation_path_version.dart';

/// Staging/local always get V7. Production follows Remote Config
/// `foundation_path_version` (`v2` / `v7`) so a store build can switch catalogs
/// without a rebuild.
FoundationPathVersion resolveFoundationPathVersion({
  required ApiEnvironment environment,
  required FeatureFlags flags,
}) {
  if (environment == ApiEnvironment.production) {
    return FoundationPathVersion.parse(flags.foundationPathVersion);
  }
  return FoundationPathVersion.playtestDefault;
}

/// Staging/local show the A2 map. Production follows Remote Config
/// `adventure_course_version` and also defaults to A2. Publish `v2_legacy`
/// to roll the Adventure tab back to Everyday English.
AdventureCourseVersion resolveAdventureCourseVersion({
  required ApiEnvironment environment,
  required FeatureFlags flags,
}) {
  if (environment == ApiEnvironment.production) {
    return AdventureCourseVersion.parse(flags.adventureCourseVersion);
  }
  return AdventureCourseVersion.playtestDefault;
}

/// Where one Learn course is fetched and cached.
class LearnPathSource {
  const LearnPathSource({
    required this.endpoint,
    required this.cacheKey,
    required this.fetchedDayKey,
    this.capabilities,
  });

  factory LearnPathSource.foundation(FoundationPathVersion version) =>
      LearnPathSource(
        endpoint: version.endpoint,
        cacheKey: version.cacheKey,
        fetchedDayKey: version.fetchedDayKey,
        // Add `word_cards` to show the chapter Word Cards review nodes
        // (API ready). Off for now: Word Cards ships in Games first.
        // `listen_drill`: Listen Up (easy) before each A1 conversation.
        // `story_bites` (Story Talk): short animated scene with spoken answers (after 4.5).
        // `object_pronouns`: optional me / him / her / them sets (Ch 7, 10, 11).
        capabilities: version == FoundationPathVersion.v7
            ? 'say_it_guided,describe_it,interactive_scenario,listen_drill,in_on_at,object_pronouns,story_bites'
            : null,
      );

  static const adventureA2 = LearnPathSource(
    endpoint: '/learn-path/adventure-a2',
    cacheKey: 'adventure_a2_path_cache_v1',
    fetchedDayKey: 'adventure_a2_path_fetched_day_v1',
    capabilities:
        'say_it_guided,describe_it,interactive_scenario,listen_up,story_bites',
  );

  final String endpoint;
  final String cacheKey;
  final String fetchedDayKey;

  /// `capabilities` query (client mechanics this build can open).
  final String? capabilities;
}

abstract class LearnPathRepository {
  /// Returns the course path. Uses same-day disk cache unless [forceRefresh].
  Future<FoundationPath> getFoundationV2({bool forceRefresh = false});

  /// Drop cached JSON + day marker (debug / force next network load).
  Future<void> clearCache();

  /// Keep last JSON as offline fallback but force the next read to hit the network
  /// (e.g. after completing a lesson so progress stays fresh).
  Future<void> markCacheStale();

  /// Settings: wipe server learn-path progress (sessions, skips, path mini-games).
  /// [pathId] is `foundation_v7` / `adventure_a2` (or slug). Omit to wipe all.
  Future<void> resetCourse({String? pathId});
}

class ApiLearnPathRepository implements LearnPathRepository {
  ApiLearnPathRepository(
    this._dio,
    this._prefs, {
    required this.source,
    this.alwaysFetch = false,
  });

  final Dio _dio;
  final SharedPreferences _prefs;
  final LearnPathSource source;

  /// Staging and local: new nodes show the next time the app opens, not the
  /// next day.
  final bool alwaysFetch;

  /// Coming back to the map reuses it; finishing a node marks it stale.
  bool _fetchedThisRun = false;

  String get _cacheKey => source.cacheKey;

  String get _fetchedDayKey => source.fetchedDayKey;

  String get _endpoint => source.endpoint;

  static String _todayKey() {
    final now = DateTime.now();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    // A build that can open more stories does not wait for tomorrow to ask.
    return '${now.year}-$m-$d ${storyTalkIds.join(',')}';
  }

  FoundationPath? _readCachedPath() {
    final cached = _prefs.getString(_cacheKey);
    if (cached == null || cached.isEmpty) return null;
    try {
      final decoded = jsonDecode(cached);
      if (decoded is Map<String, dynamic>) {
        return FoundationPath.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  bool get _isFreshToday => _prefs.getString(_fetchedDayKey) == _todayKey();

  Future<void> _writeCache(Map<String, dynamic> data) async {
    _fetchedThisRun = true;
    await _prefs.setString(_cacheKey, jsonEncode(data));
    if (alwaysFetch) {
      // Never passes for today's production path after switching servers.
      await _prefs.remove(_fetchedDayKey);
    } else {
      await _prefs.setString(_fetchedDayKey, _todayKey());
    }
  }

  @override
  Future<void> clearCache() async {
    _fetchedThisRun = false;
    await _prefs.remove(_cacheKey);
    await _prefs.remove(_fetchedDayKey);
  }

  @override
  Future<void> markCacheStale() async {
    _fetchedThisRun = false;
    await _prefs.remove(_fetchedDayKey);
  }

  @override
  Future<void> resetCourse({String? pathId}) async {
    await _dio.post<void>(
      '/learn-path/reset-course',
      data: pathId == null ? null : {'pathId': pathId},
    );
  }

  @override
  Future<FoundationPath> getFoundationV2({bool forceRefresh = false}) async {
    // Debug hits the network once per run so catalog edits show up after a
    // restart, instead of serving yesterday's node types until the next day.
    final fresh =
        kDebugMode || alwaysFetch ? _fetchedThisRun : _isFreshToday;
    if (!forceRefresh && fresh) {
      final cached = _readCachedPath();
      if (cached != null) return cached;
    }

    try {
      final capabilities = source.capabilities;
      final response = await _dio.get<Map<String, dynamic>>(
        _endpoint,
        queryParameters:
            capabilities == null ? null : {'capabilities': capabilities},
      );
      final data = response.data;
      if (data == null) {
        throw StateError('Empty $_endpoint response');
      }
      await _writeCache(data);
      return FoundationPath.fromJson(data);
    } catch (_) {
      final cached = _readCachedPath();
      if (cached != null) return cached;
      rethrow;
    }
  }
}

final learnPathRepositoryProvider = Provider<LearnPathRepository>((ref) {
  final environment = ref.watch(apiEnvironmentProvider);
  final flags =
      ref.watch(featureFlagsProvider).valueOrNull ?? FeatureFlags.defaults;
  return ApiLearnPathRepository(
    ref.watch(dioProvider),
    ref.watch(sharedPreferencesProvider),
    source: LearnPathSource.foundation(
      resolveFoundationPathVersion(
        environment: environment,
        flags: flags,
      ),
    ),
    alwaysFetch: environment != ApiEnvironment.production,
  );
});

/// Debug preview only: Level Test entry `(pathId, nodeId)` applied on top of
/// the real path progress, so the map and Path tutorial start there.
final debugPlacementEntryOverrideProvider =
    StateProvider<({String pathId, String nodeId})?>((ref) => null);

FoundationPath _withDebugPlacementEntry(Ref ref, FoundationPath path) {
  final entry = ref.watch(debugPlacementEntryOverrideProvider);
  if (entry == null || entry.pathId != path.pathId) return path;
  return path.withDebugPlacementEntry(entry.nodeId);
}

final foundationV2PathProvider =
    FutureProvider.autoDispose<FoundationPath>((ref) async {
  ref.watch(apiEnvironmentProvider);
  await ref.watch(featureFlagsProvider.future);
  final repo = ref.watch(learnPathRepositoryProvider);
  final path = _withDebugPlacementEntry(ref, await repo.getFoundationV2());
  setActiveFoundationPath(path);
  return path;
});

final adventureA2RepositoryProvider = Provider<LearnPathRepository>((ref) {
  final environment = ref.watch(apiEnvironmentProvider);
  return ApiLearnPathRepository(
    ref.watch(dioProvider),
    ref.watch(sharedPreferencesProvider),
    source: LearnPathSource.adventureA2,
    alwaysFetch: environment != ApiEnvironment.production,
  );
});

final adventureA2PathProvider =
    FutureProvider.autoDispose<FoundationPath>((ref) async {
  ref.watch(apiEnvironmentProvider);
  final path = _withDebugPlacementEntry(
    ref,
    await ref.watch(adventureA2RepositoryProvider).getFoundationV2(),
  );
  setActiveCoursePath(path);
  return path;
});

/// Which Adventure tab body to show (map vs legacy Everyday English card).
final adventureCourseVersionProvider = Provider<AdventureCourseVersion>((ref) {
  final flags =
      ref.watch(featureFlagsProvider).valueOrNull ?? FeatureFlags.defaults;
  return resolveAdventureCourseVersion(
    environment: ref.watch(apiEnvironmentProvider),
    flags: flags,
  );
});

/// Path map provider for a course id (`foundation` / `adventure_a2`).
ProviderListenable<AsyncValue<FoundationPath>> learnPathProviderFor(
  String courseId,
) =>
    courseId == adventureA2CourseId
        ? adventureA2PathProvider
        : foundationV2PathProvider;

/// Map course id shown for a Learn course tab, or null when that tab has no map.
final learnMapCourseIdForTabProvider =
    Provider.family<String?, String>((ref, tabId) {
  if (tabId == 'basics' && ref.watch(debugFoundationPathMapProvider)) {
    return 'foundation';
  }
  if (tabId == 'everyday_english' &&
      ref.watch(adventureCourseVersionProvider) == AdventureCourseVersion.a2) {
    return adventureA2CourseId;
  }
  return null;
});

/// Section (zone number) the course map is showing; published by the map.
final learnPathVisibleZoneProvider =
    StateProvider.family<int?, String>((ref, courseId) => null);

/// Section picked from the course dropdown; the map applies it and clears it.
final learnPathZoneRequestProvider =
    StateProvider.family<int?, String>((ref, courseId) => null);

/// After any path content finishes: refetch every Learn course on next read.
/// Cheap for courses that are not on screen (autoDispose providers).
Future<void> refreshLearnPaths(WidgetRef ref) async {
  await ref.read(learnPathRepositoryProvider).markCacheStale();
  await ref.read(adventureA2RepositoryProvider).markCacheStale();
  ref.invalidate(foundationV2PathProvider);
  ref.invalidate(adventureA2PathProvider);
}

Future<void> refreshLearnPathsIn(ProviderContainer container) async {
  await container.read(learnPathRepositoryProvider).markCacheStale();
  await container.read(adventureA2RepositoryProvider).markCacheStale();
  container.invalidate(foundationV2PathProvider);
  container.invalidate(adventureA2PathProvider);
}

/// Drop both caches (debug / account switch).
Future<void> clearLearnPathCaches(WidgetRef ref) async {
  await ref.read(learnPathRepositoryProvider).clearCache();
  await ref.read(adventureA2RepositoryProvider).clearCache();
  ref.invalidate(foundationV2PathProvider);
  ref.invalidate(adventureA2PathProvider);
}
