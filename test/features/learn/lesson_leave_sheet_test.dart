import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/features/learn/presentation/lesson_leave_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lesson leave sheet offers skip, exit, and stay', (tester) async {
    LessonLeaveChoice? choice;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                choice = await showLessonLeaveSheet(
                  context: context,
                  locale: ContentLocale.th,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Leave this lesson?'), findsOneWidget);
    expect(find.text('I already know this'), findsOneWidget);
    expect(find.text('Leave lesson'), findsOneWidget);
    expect(find.text('Keep learning'), findsOneWidget);
    expect(find.text('ข้ามบทเรียนนี้และไปต่อได้เลย'), findsNothing);

    await tester.tap(find.text('I already know this'));
    await tester.pumpAndSettle();
    expect(choice, LessonLeaveChoice.understood);
  });
}
