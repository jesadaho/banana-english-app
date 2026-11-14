import 'package:banana_english/features/streak/domain/streak_week_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final wednesday = DateTime(2026, 8, 12);

  group('buildStreakWeekSlots', () {
    test('2-day streak checks yesterday and today', () {
      final slots = buildStreakWeekSlots(streakDays: 2, now: wednesday);

      expect(slots.where((s) => s.isCompleted).length, 2);
      expect(slots[0].isCompleted, isTrue);
      expect(slots[1].isCompleted, isTrue);
      expect(slots[1].isToday, isTrue);
      expect(slots[2].isCompleted, isFalse);
      expect(slots[2].isUpcoming, isTrue);
    });

    test('1-day streak checks today only', () {
      final slots = buildStreakWeekSlots(streakDays: 1, now: wednesday);

      expect(slots.where((s) => s.isCompleted).length, 1);
      expect(slots[0].isToday, isTrue);
      expect(slots[0].isCompleted, isTrue);
      expect(slots[1].isUpcoming, isTrue);
    });

    test('7-day streak fills the whole row', () {
      final slots = buildStreakWeekSlots(streakDays: 7, now: wednesday);

      expect(slots.where((s) => s.isCompleted).length, 7);
      expect(slots.last.isToday, isTrue);
      expect(slots.every((s) => !s.isUpcoming), isTrue);
    });
  });

  group('buildCalendarWeekSlots', () {
    final friday = DateTime(2026, 9, 11);

    test('uses Monday–Sunday labels and marks today', () {
      final slots = buildCalendarWeekSlots(streakDays: 12, now: friday);

      expect(slots.map((s) => s.dayLabel).toList(),
          ['จ', 'อ', 'พ', 'พฤ', 'ศ', 'ส', 'อา']);
      expect(slots[4].isToday, isTrue);
      expect(slots[4].dayLabel, 'ศ');
      expect(slots[5].isUpcoming, isTrue);
      expect(slots[6].isUpcoming, isTrue);
    });

    test('12-day streak fills Mon–Fri of this week', () {
      final slots = buildCalendarWeekSlots(streakDays: 12, now: friday);

      expect(slots.take(5).every((s) => s.isCompleted), isTrue);
      expect(slots[5].isCompleted, isFalse);
      expect(slots[6].isCompleted, isFalse);
    });

    test('2-day streak only marks yesterday and today', () {
      final slots = buildCalendarWeekSlots(streakDays: 2, now: friday);

      expect(slots[0].isCompleted, isFalse);
      expect(slots[1].isCompleted, isFalse);
      expect(slots[2].isCompleted, isFalse);
      expect(slots[3].isCompleted, isTrue);
      expect(slots[4].isCompleted, isTrue);
      expect(slots[4].isToday, isTrue);
    });

    test('skips today when the learner has not practiced yet', () {
      final slots = buildCalendarWeekSlots(
        streakDays: 2,
        now: friday,
        practicedToday: false,
      );

      expect(slots[3].isCompleted, isTrue);
      expect(slots[4].isToday, isTrue);
      expect(slots[4].isCompleted, isFalse);
    });
  });
}
