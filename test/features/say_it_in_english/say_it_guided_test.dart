import 'package:banana_english/features/learn/domain/foundation_path_version.dart';
import 'package:banana_english/features/say_it_in_english/domain/say_it_item.dart';
import 'package:banana_english/features/say_it_in_english/presentation/widgets/say_it_guided_choices.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses V7 guided items with a stem and three spoken choices', () {
    final guided = SayItItem.fromJson({
      'id': 'fnd_v7_u03n04_q1',
      'promptTh': 'ฉันพร้อมแล้ว',
      'answerEn': 'I am ready',
      'acceptedAnswers': ["I'm ready"],
      'mode': 'guided',
      'hintEn': 'I am …',
      'choices': ['I am ready', 'You are ready', 'I am tired'],
    });
    final unaided = SayItItem.fromJson({
      'id': 'fnd_v7_u03n04_q4',
      'promptTh': 'ฉันไม่เหนื่อย',
      'answerEn': 'I am not tired',
      'acceptedAnswers': ["I'm not tired"],
    });

    expect(guided.isGuided, isTrue);
    expect(guided.hintEn, 'I am …');
    expect(guided.choices, ['I am ready', 'You are ready', 'I am tired']);
    expect(guided.allAccepted, containsAll(['I am ready', "I'm ready"]));
    expect(unaided.isGuided, isFalse);
    expect(unaided.hintEn, isNull);
    expect(unaided.choices, isEmpty);
  });

  test('treats hintEn + choices as guided even if mode is omitted', () {
    final item = SayItItem.fromJson({
      'id': 'q1',
      'promptTh': 'ฉันหิว',
      'answerEn': 'I am hungry',
      'hintEn': 'I am …',
      'choices': ['I am hungry', 'I am happy', 'You are hungry'],
    });
    expect(item.isGuided, isTrue);
  });

  test('bumps V7 path cache so guided nodes unlock the same day', () {
    expect(
      FoundationPathVersion.v7.cacheKey,
      'foundation_v7_path_cache_v7_guided',
    );
    expect(
      FoundationPathVersion.v7.fetchedDayKey,
      'foundation_v7_path_fetched_day_v7_guided',
    );
    expect(FoundationPathVersion.v7.endpoint, '/learn-path/foundation-v7');
  });

  testWidgets('guided chips preview the tapped sentence without auto-grading',
      (tester) async {
    String? heard;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SayItGuidedChoices(
            choices: const ['I am ready', 'You are ready', 'I am tired'],
            enabled: true,
            onSelect: (choice) => heard = choice,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('say-it-guided-choices')), findsOneWidget);
    expect(find.text('I am ready'), findsOneWidget);
    expect(find.text('You are ready'), findsOneWidget);
    expect(find.text('I am tired'), findsOneWidget);

    await tester.tap(find.text('You are ready'));
    expect(heard, 'You are ready');
  });
}
