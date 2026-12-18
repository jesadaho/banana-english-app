import 'package:banana_english/features/live_talk/presentation/live_talk_create_options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sets a speaker-only cap and offers an immediate lobby',
      (tester) async {
    LiveTalkCreateSettings settings = liveTalkDefaultSettings;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          return LiveTalkCreateOptions(
            value: settings,
            english: true,
            enabled: true,
            onChanged: (value) => setState(() => settings = value),
          );
        }),
      ),
    ));

    expect(find.text('Up to 50 listeners'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    final dropdown = tester.widget<DropdownButton<int>>(
      find.byType(DropdownButton<int>),
    );
    expect(
        dropdown.items!.map((item) => item.value), [3, 4, 5, 6, 7, 8, 9, 10]);
    await tester.tap(find.text('3').last);
    await tester.pumpAndSettle();
    expect(settings.speakerCap, 3);

    await tester.tap(find.text('Set start time'));
    await tester.pumpAndSettle();
    expect(settings.scheduled, isTrue);
    expect(settings.startsAt!.isAfter(DateTime.now()), isTrue);
    expect(find.text('People can enter the waiting room right away'),
        findsOneWidget);

    await tester.tap(find.text('Start now'));
    await tester.pumpAndSettle();
    expect(settings.startsAt, isNull);
    expect(settings.speakerCap, 3);
    expect(find.byType(OutlinedButton), findsNothing);
  });
}
