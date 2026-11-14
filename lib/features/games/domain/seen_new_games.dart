import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/app_providers.dart';

/// Per-user NEW badge state for catalog games marked `isNew`.
/// The badge hides on the first tap, or 3 days after this user first saw it.
class NewGameBadges {
  const NewGameBadges({required this.tapped, required this.firstSeen});

  final Set<String> tapped;

  /// gameId → first time the badge was on screen.
  final Map<String, DateTime> firstSeen;

  static const lifetime = Duration(days: 3);

  bool shows(String gameId, {DateTime? now}) {
    if (tapped.contains(gameId)) return false;
    final seen = firstSeen[gameId];
    if (seen == null) return true;
    return (now ?? DateTime.now()).difference(seen) < lifetime;
  }
}

class SeenNewGamesNotifier extends StateNotifier<NewGameBadges> {
  SeenNewGamesNotifier(this._prefs) : super(_load(_prefs));

  static const tappedKey = 'games_seen_new_badges';
  static const firstSeenKey = 'games_new_badge_first_seen';

  final SharedPreferences _prefs;

  static NewGameBadges _load(SharedPreferences prefs) {
    final firstSeen = <String, DateTime>{};
    try {
      final raw = jsonDecode(prefs.getString(firstSeenKey) ?? '{}');
      if (raw is Map) {
        raw.forEach((key, value) {
          if (value is int) {
            firstSeen['$key'] = DateTime.fromMillisecondsSinceEpoch(value);
          }
        });
      }
    } catch (_) {}
    return NewGameBadges(
      tapped: (prefs.getStringList(tappedKey) ?? const <String>[]).toSet(),
      firstSeen: firstSeen,
    );
  }

  /// Starts the 3-day clock for badges shown for the first time.
  void markShown(Iterable<String> gameIds) {
    final missing = gameIds.where((id) => !state.firstSeen.containsKey(id));
    if (missing.isEmpty) return;
    final now = DateTime.now();
    final next = {...state.firstSeen, for (final id in missing) id: now};
    state = NewGameBadges(tapped: state.tapped, firstSeen: next);
    _prefs.setString(
      firstSeenKey,
      jsonEncode({
        for (final e in next.entries) e.key: e.value.millisecondsSinceEpoch,
      }),
    );
  }

  void markTapped(String gameId) {
    if (state.tapped.contains(gameId)) return;
    final tapped = {...state.tapped, gameId};
    state = NewGameBadges(tapped: tapped, firstSeen: state.firstSeen);
    _prefs.setStringList(tappedKey, tapped.toList());
  }
}

final seenNewGamesProvider =
    StateNotifierProvider<SeenNewGamesNotifier, NewGameBadges>((ref) {
  return SeenNewGamesNotifier(ref.watch(sharedPreferencesProvider));
});
