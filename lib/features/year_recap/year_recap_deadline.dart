/// Year in Review 2026 visibility. Remote Config `year_recap_hides_at` is an
/// ISO-8601 instant. Empty hides Path and Me. A missing or unreadable value
/// keeps [yearRecapHidesAtDefault]: 1 Feb 2027 00:00 in Thailand, so the
/// cards stay through 31 Jan 2027 23:59.
const yearRecapHidesAtDefaultIso = '2027-01-31T17:00:00.000Z';

final yearRecapHidesAtDefault = DateTime.utc(2027, 1, 31, 17);

/// `null` hides the cards. Anything else is the instant they disappear.
DateTime? parseYearRecapHidesAt(String? raw) {
  if (raw == null) return yearRecapHidesAtDefault;
  final text = raw.trim();
  if (text.isEmpty) return null;
  return DateTime.tryParse(text)?.toUtc() ?? yearRecapHidesAtDefault;
}
