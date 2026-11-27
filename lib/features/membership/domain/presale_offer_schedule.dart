import 'package:shared_preferences/shared_preferences.dart';

import 'presale_config.dart';

/// Local-day key, e.g. `2026-10-25`.
String presaleDayKey(DateTime now) {
  final d = now.toLocal();
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

int _daysBetween(String fromKey, String toKey) {
  final a = DateTime.parse(fromKey);
  final b = DateTime.parse(toKey);
  return DateTime.utc(b.year, b.month, b.day)
      .difference(DateTime.utc(a.year, a.month, a.day))
      .inDays;
}

/// 1-based offer day counted from [firstOfferDay] (today = 1 when never shown).
int presaleOfferDayIndex({required String today, String? firstOfferDay}) {
  if (firstOfferDay == null) return 1;
  return _daysBetween(firstOfferDay, today) + 1;
}

/// After the [PresaleConfig.lessonsPerDay]-th node of the day, once per day:
/// - reserve: hold-your-spot offer on [offerDays] (legacy)
/// - earlyBird: purchase paywall every day (legacy sale window)
/// - specialOffer: purchase paywall on [offerDays] for the eligible cohort only
/// - normal (regular sale): plans paywall on [offerDays] for free users
///   (paywall default-plan A/B test)
bool shouldShowPresaleOffer({
  required PresalePhase phase,
  required PresaleConfig config,
  required bool reserved,
  required int nodesToday,
  required String today,
  String? firstOfferDay,
  String? lastShownDay,
  bool specialOfferEligible = true,
  bool subscribed = false,
}) {
  if (phase != PresalePhase.reserve &&
      phase != PresalePhase.earlyBird &&
      phase != PresalePhase.specialOffer &&
      phase != PresalePhase.normal) {
    return false;
  }
  if (phase == PresalePhase.normal) {
    if (subscribed) return false;
  } else if (phase == PresalePhase.specialOffer) {
    if (!specialOfferEligible || reserved) return false;
  } else if (phase == PresalePhase.reserve && reserved) {
    return false;
  }
  if (nodesToday < config.lessonsPerDay) return false;
  if (lastShownDay == today) return false;
  if (phase == PresalePhase.earlyBird) return true;
  final index = presaleOfferDayIndex(today: today, firstOfferDay: firstOfferDay);
  return config.offerDays.contains(index);
}

/// Prefs-backed counters for the post-lesson offer + Special Offer cohort.
class PresaleOfferStore {
  PresaleOfferStore(this._prefs);

  final SharedPreferences _prefs;

  static const _nodesDateKey = 'presale_nodes_date';
  static const _nodesTodayKey = 'presale_nodes_today';
  static const _firstDayKey = 'presale_offer_first_day';
  static const _lastShownKey = 'presale_offer_last_shown_day';
  static const _eligibleKey = 'special_offer_eligible';
  static const _cohortMigratedKey = 'special_offer_cohort_migrated';
  static String _seenKey(String pathId) => 'presale_seen_nodes_$pathId';

  int nodesToday(String today) => _prefs.getString(_nodesDateKey) == today
      ? _prefs.getInt(_nodesTodayKey) ?? 0
      : 0;

  String? get firstOfferDay => _prefs.getString(_firstDayKey);
  String? get lastShownDay => _prefs.getString(_lastShownKey);

  /// Users who never saw Early Bird (no legacy offer keys on first migration).
  bool get isSpecialOfferEligible {
    ensureSpecialOfferCohort();
    return _prefs.getBool(_eligibleKey) ?? false;
  }

  /// One-shot: anyone with prior Early Bird offer exposure is ineligible.
  void ensureSpecialOfferCohort() {
    if (_prefs.getBool(_cohortMigratedKey) == true) return;
    final exposed = firstOfferDay != null || lastShownDay != null;
    _prefs.setBool(_eligibleKey, !exposed);
    _prefs.setBool(_cohortMigratedKey, true);
  }

  /// Count one Games-tab round (in · on · at, Explain It, free-play Say It /
  /// See & Say / Emoji Speak). Path-map game nodes already increment via
  /// [recordCompletedNodes] — skip those so a map Say It is not counted twice.
  Future<int> recordGamePlay({required String today}) =>
      _add(today, 1);

  /// Diff [completedNodeIds] against the last snapshot of [pathId] and add
  /// newly completed nodes to today's count. The first snapshot is a baseline.
  Future<int> recordCompletedNodes({
    required String pathId,
    required Set<String> completedNodeIds,
    required String today,
  }) async {
    final key = _seenKey(pathId);
    final previous = _prefs.getStringList(key);
    await _prefs.setStringList(key, completedNodeIds.toList());
    if (previous == null) return nodesToday(today);
    final added = completedNodeIds.difference(previous.toSet()).length;
    if (added == 0) return nodesToday(today);
    return _add(today, added);
  }

  Future<int> _add(String today, int added) async {
    if (added <= 0) return nodesToday(today);
    final next = nodesToday(today) + added;
    await _prefs.setString(_nodesDateKey, today);
    await _prefs.setInt(_nodesTodayKey, next);
    return next;
  }

  Future<void> markShown(String today) async {
    if (firstOfferDay == null) await _prefs.setString(_firstDayKey, today);
    await _prefs.setString(_lastShownKey, today);
  }

  /// Debug panel reset (also clears Special Offer cohort so QA can re-qualify).
  Future<void> reset() async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith('presale_') || key.startsWith('special_offer_')) {
        await _prefs.remove(key);
      }
    }
  }
}
