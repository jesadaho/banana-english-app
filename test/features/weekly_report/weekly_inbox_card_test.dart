import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/weekly_report/debug/weekly_report_fixtures.dart';
import 'package:banana_english/features/weekly_report/domain/weekly_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('latest weekly inbox card shows the day bar and numbers', () {
    expect(weeklyInboxLatest.showDayBar, isTrue);
    expect(weeklyInboxLatest.showNumbers, isTrue);
    expect(weeklyInboxLatest.activeDays, '1111111');
  });

  test('archive weekly inbox card hides the day bar and numbers', () {
    expect(weeklyInboxArchive.showDayBar, isFalse);
    expect(weeklyInboxArchive.showNumbers, isFalse);
  });

  test('idle weekly card has no report extras', () {
    expect(weeklyInboxIdle.isIdle, isTrue);
    expect(weeklyInboxIdle.showDayBar, isFalse);
    expect(weeklyInboxIdle.route, '/train');
  });

  test('parses activeDays from notification data', () {
    final item = AppNotification(
      id: 'n1',
      type: 'weekly_report',
      title: 'สรุปอาทิตย์นี้มาแล้ว',
      body: 'พูดไป 142 ประโยค',
      sentAt: DateTime(2026, 11, 1, 19),
      route: '/weekly-report/2026-W44',
      data: const {
        'route': '/weekly-report/2026-W44',
        'segment': 'active',
        'templateId': 'open_01+close_01',
        'weekKey': '2026-W44',
        'sentences': '142',
        'minutes': '48',
        'words': '23',
        'activeDays': '1111111',
      },
    );
    final card = WeeklyInboxCardData.fromNotification(item);
    expect(card.showDayBar, isTrue);
    expect(card.sentences, 142);
    expect(card.templateId, 'open_01+close_01');
  });

  test('first-week hero uses sentences and English snapshot title stays as sent', () {
    final report = weeklyReportFixtures['first']!;
    expect(report.hero().unit, 'ประโยค');
    expect(report.title, 'สรุปสัปดาห์แรกของคุณ');
    expect(
      WeeklyReportView.fromJson({
        'title': 'Your first week is in',
        'locale': 'en',
        'segment': 'first_week',
        'templateId': 'title_first',
        'payload': {
          'firstWeek': true,
          'sentences': 18,
          'activeDays': '1111000',
          'activeDayCount': 4,
        },
      }).title,
      'Your first week is in',
    );
  });
}
