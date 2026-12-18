/// Yearly price countdown. Remote Config `yearly_offer_ends_at` is an
/// ISO-8601 instant. Empty hides the bar. A missing or unreadable value
/// keeps [yearlyOfferEndsAtDefault]: 1 Jan 2027 00:00 in Thailand.
const yearlyOfferEndsAtDefaultIso = '2026-12-31T17:00:00.000Z';

final yearlyOfferEndsAtDefault = DateTime.utc(2026, 12, 31, 17);

const _thaiMonths = [
  'ม.ค.',
  'ก.พ.',
  'มี.ค.',
  'เม.ย.',
  'พ.ค.',
  'มิ.ย.',
  'ก.ค.',
  'ส.ค.',
  'ก.ย.',
  'ต.ค.',
  'พ.ย.',
  'ธ.ค.',
];

/// `null` hides the countdown. Anything else is the instant it disappears.
DateTime? parseYearlyOfferEndsAt(String? raw) {
  if (raw == null) return yearlyOfferEndsAtDefault;
  final text = raw.trim();
  if (text.isEmpty) return null;
  return DateTime.tryParse(text)?.toUtc() ?? yearlyOfferEndsAtDefault;
}

DateTime _wallClock(DateTime endsAt) {
  final wall = endsAt.toUtc().add(const Duration(hours: 7));
  final midnight = wall.hour == 0 &&
      wall.minute == 0 &&
      wall.second == 0 &&
      wall.millisecond == 0 &&
      wall.microsecond == 0;
  // A midnight cutoff is the last minute of the day before.
  return midnight ? wall.subtract(const Duration(minutes: 1)) : wall;
}

/// Paywall clock, e.g. `31 ธ.ค. 23:59 น.`
String yearlyOfferEndsClock(DateTime endsAt) {
  final wall = _wallClock(endsAt);
  final hour = wall.hour.toString().padLeft(2, '0');
  final minute = wall.minute.toString().padLeft(2, '0');
  return '${wall.day} ${_thaiMonths[wall.month - 1]} $hour:$minute น.';
}

/// Compact card note, e.g. `ถึง 31 ธ.ค.`
String yearlyOfferEndsDay(DateTime endsAt) {
  final wall = _wallClock(endsAt);
  return 'ถึง ${wall.day} ${_thaiMonths[wall.month - 1]}';
}
