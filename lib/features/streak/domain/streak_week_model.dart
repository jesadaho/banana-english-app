class StreakDaySlot {
  const StreakDaySlot({
    required this.date,
    required this.dayLabel,
    required this.isToday,
    required this.isCompleted,
    required this.isUpcoming,
  });

  final DateTime date;
  final String dayLabel;
  final bool isToday;
  final bool isCompleted;
  final bool isUpcoming;
}

const _thaiDayLabels = ['จ', 'อ', 'พุธ', 'พฤ', 'ศ', 'ส', 'อา'];
const _englishDayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const _calendarDayLabelsTh = ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา'];
const _calendarDayLabelsEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

String thaiDayLabel(DateTime date) => _thaiDayLabels[date.weekday - 1];

String streakDayLabel(DateTime date, {bool english = false}) =>
    (english ? _englishDayLabels : _thaiDayLabels)[date.weekday - 1];

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Monday–Sunday calendar week. Today is marked separately in the UI.
List<StreakDaySlot> buildCalendarWeekSlots({
  required int streakDays,
  DateTime? now,
  bool practicedToday = true,
  bool english = false,
}) {
  final today = _dateOnly(now ?? DateTime.now());
  final monday = today.subtract(Duration(days: today.weekday - 1));
  final labels = english ? _calendarDayLabelsEn : _calendarDayLabelsTh;
  final lastCompleted =
      practicedToday ? today : today.subtract(const Duration(days: 1));
  final firstCompleted = streakDays <= 0
      ? null
      : lastCompleted.subtract(Duration(days: streakDays - 1));

  return List.generate(7, (index) {
    final date = monday.add(Duration(days: index));
    final isToday = date == today;
    final isUpcoming = date.isAfter(today);
    final isCompleted = firstCompleted != null &&
        !date.isAfter(lastCompleted) &&
        !date.isBefore(firstCompleted);

    return StreakDaySlot(
      date: date,
      dayLabel: labels[index],
      isToday: isToday,
      isCompleted: isCompleted,
      isUpcoming: isUpcoming,
    );
  });
}

List<StreakDaySlot> buildStreakWeekSlots({
  required int streakDays,
  DateTime? now,
  bool english = false,
}) {
  final today = now ?? DateTime.now();
  final todayDate = DateTime(today.year, today.month, today.day);
  final completedCount = streakDays.clamp(0, 7);
  // Window starts on the oldest day in the streak (up to 7) and runs forward.
  final startOffset = completedCount > 0 ? -(completedCount - 1) : 0;

  return List.generate(7, (index) {
    final date = todayDate.add(Duration(days: startOffset + index));
    final dayOffsetFromToday = date.difference(todayDate).inDays;
    final isToday = dayOffsetFromToday == 0;
    final isCompleted =
        dayOffsetFromToday >= startOffset && dayOffsetFromToday <= 0;
    final isUpcoming = dayOffsetFromToday > 0;

    return StreakDaySlot(
      date: date,
      dayLabel: streakDayLabel(date, english: english),
      isToday: isToday,
      isCompleted: isCompleted,
      isUpcoming: isUpcoming,
    );
  });
}
