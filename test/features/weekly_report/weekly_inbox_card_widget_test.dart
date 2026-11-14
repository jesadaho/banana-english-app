import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/features/weekly_report/debug/weekly_report_fixtures.dart';
import 'package:banana_english/features/weekly_report/presentation/weekly_inbox_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SizedBox(width: 358, child: child),
        ),
      ),
    );

void main() {
  testWidgets('latest card shows day circles, numbers and report button',
      (tester) async {
    await tester.pumpWidget(_wrap(WeeklyInboxCard(
      data: weeklyInboxLatest,
      locale: ContentLocale.th,
      timeLabel: 'เมื่อสักครู่',
      onTap: () {},
    )));
    expect(find.byType(WeeklyDayBar), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(7));
    expect(find.text('142 ประโยค · 48 นาที · 23 คำใหม่'), findsOneWidget);
    expect(find.text('ดูรายงาน'), findsOneWidget);
    expect(find.text('เมื่อสักครู่'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('archive card has no day bar and an outlined button',
      (tester) async {
    await tester.pumpWidget(_wrap(WeeklyInboxCard(
      data: weeklyInboxArchive,
      locale: ContentLocale.th,
      unread: false,
      onTap: () {},
    )));
    expect(find.byType(WeeklyDayBar), findsNothing);
    expect(find.byType(OutlinedButton), findsOneWidget);
  });

  testWidgets('idle card is a quiet card with a learn button', (tester) async {
    await tester.pumpWidget(_wrap(WeeklyInboxCard(
      data: weeklyInboxIdle,
      locale: ContentLocale.th,
      onTap: () {},
    )));
    expect(find.byIcon(Icons.bar_chart_rounded), findsNothing);
    expect(find.text('เรียนต่อ'), findsOneWidget);
  });
}
