import 'package:banana_english/features/streak/domain/streak_day_copy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('weekday copy is unique per day', () {
    expect(streakDayCopyFor(1).title, 'เมล็ดแห่งเสียง');
    expect(
      streakDayCopyFor(2).title,
      'เมล็ดกำลังตื่น',
    );
    expect(
      streakDayCopyFor(2).message,
      'การกลับมาพูดวันนี้ เติมพลังให้เมล็ดอีกครั้ง',
    );
    expect(streakDayCopyFor(8).title, 'ต้นอ่อนแห่งเสียง');
    expect(streakDayCopyFor(3).titleEn, 'The first sprout is born');
    expect(streakDayCopyFor(100).titleEn, 'The tree of voice');
    expect(streakDayCopyFor(1).titleFor(english: true), 'A seed of voice');
    expect(
      streakDayCopyFor(1).messageFor(english: true),
      'Your first voice woke a tiny magic seed.',
    );
  });

  test('days after 100 use the fallback message', () {
    expect(streakDayCopyFor(101).title, 'ต้นไม้แห่งเสียง');
    expect(
      streakDayCopyFor(101).message,
      'เสียงของคุณยังคงหล่อเลี้ยงต้นไม้ให้เติบโตต่อไป',
    );
  });
}
