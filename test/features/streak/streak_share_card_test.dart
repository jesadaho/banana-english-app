import 'package:banana_english/features/streak/presentation/widgets/streak_share_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('share card is 9:16 and shows the streak count', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 360,
          height: 640,
          child: StreakShareCard(streakDays: 7),
        ),
      ),
    );

    expect(find.text('7'), findsOneWidget);
    expect(find.text('วันต่อเนื่อง'), findsOneWidget);
    expect(find.text('Banana English'), findsOneWidget);
  });
}
