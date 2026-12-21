import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/features/streak/presentation/widgets/speaking_tree_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  int days, {
  VoidCallback? onContinue,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SpeakingTreeView(
          streakDays: days,
          locale: ContentLocale.th,
          onHome: () {},
          onContinue: onContinue ?? () {},
          playSound: false,
        ),
      ),
    ),
  );
  // Run the whole intro.
  for (var i = 0; i < 26; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('day kinds', () {
    expect(streakDayKindFor(15), StreakDayKind.ordinary);
    expect(streakDayKindFor(14), StreakDayKind.stage);
    expect(streakDayKindFor(3), StreakDayKind.stage);
    expect(streakDayKindFor(7), StreakDayKind.celebration);
    expect(streakDayKindFor(30), StreakDayKind.celebration);
    expect(streakDayKindFor(100), StreakDayKind.celebration);
  });

  testWidgets('ordinary day shows the count and days to the next stage',
      (tester) async {
    await _pump(tester, 15);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('วันต่อเนื่อง'), findsOneWidget);
    expect(find.byKey(const ValueKey('streak_next_stage')), findsOneWidget);
    expect(find.textContaining('อีก 15 วันถึง'), findsOneWidget);
    expect(find.byKey(SpeakingTreeView.shareKey), findsOneWidget);
  });

  testWidgets('stage and celebration days have no progress line',
      (tester) async {
    await _pump(tester, 14);
    expect(find.text('14'), findsOneWidget);
    expect(find.byKey(const ValueKey('streak_next_stage')), findsNothing);

    await _pump(tester, 30);
    expect(find.text('30'), findsOneWidget);
    expect(find.byKey(const ValueKey('streak_next_stage')), findsNothing);
  });

  testWidgets('Next leaves the page', (tester) async {
    var done = 0;
    await _pump(tester, 2, onContinue: () => done++);
    await tester.tap(find.byKey(SpeakingTreeView.continueKey));
    await tester.pump(const Duration(milliseconds: 300));
    expect(done, 1);
    await tester.tap(find.byKey(SpeakingTreeView.continueKey));
    await tester.pump(const Duration(milliseconds: 300));
    expect(done, 1, reason: 'only once');
  });

  testWidgets('reduced motion shows everything at once', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          disableAnimations: true,
        ),
        child: MaterialApp(
          home: Scaffold(
            body: SpeakingTreeView(
              streakDays: 15,
              locale: ContentLocale.th,
              onHome: () {},
              onContinue: () {},
              playSound: false,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('15'), findsOneWidget);
    expect(find.text('14'), findsNothing);
  });
}
