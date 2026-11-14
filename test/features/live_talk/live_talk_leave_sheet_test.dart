import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/features/live_talk/presentation/live_talk_leave_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('leave confirmation is always shown', (tester) async {
    LiveTalkLeaveResult? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showLiveTalkLeaveSheet(
                  context: context,
                  locale: ContentLocale.en,
                  isHost: false,
                  showRating: false,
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

    expect(find.text('Leave Live Talk?'), findsOneWidget);
    expect(find.text('How was this conversation?'), findsNothing);
    expect(find.text('Leave Room'), findsOneWidget);
    expect(find.text('Stay'), findsOneWidget);

    await tester.tap(find.text('Leave Room'));
    await tester.pumpAndSettle();
    expect(result?.choice, LiveTalkLeaveChoice.leave);
    expect(result?.rating, isNull);
  });

  testWidgets('sampled leave shows thumbs and stores a downvote note', (
    tester,
  ) async {
    LiveTalkLeaveResult? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showLiveTalkLeaveSheet(
                  context: context,
                  locale: ContentLocale.en,
                  isHost: true,
                  showRating: true,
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

    expect(find.text('Leave Live Talk?'), findsOneWidget);
    expect(find.text('How was this conversation?'), findsOneWidget);
    expect(
      find.text(
        'You’re the host. If you leave, the live talk ends for everyone in the room.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.thumb_down_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'too quiet');
    await tester.tap(find.text('Leave Room'));
    await tester.pumpAndSettle();

    expect(result?.choice, LiveTalkLeaveChoice.leave);
    expect(result?.rating, 'down');
    expect(result?.feedback, 'too quiet');
  });
}
