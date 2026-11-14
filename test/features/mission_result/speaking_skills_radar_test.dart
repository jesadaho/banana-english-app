import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/core/config/content_locale.dart';
import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/mission_result/presentation/widgets/speaking_skills_radar.dart';

void main() {
  testWidgets('SpeakingSkillsRadar renders five skill chips', (tester) async {
    const skills = SpeakingSkills(
      pronunciation: 4.5,
      fluency: 4.0,
      confidence: 4.8,
      vocabulary: 3.8,
      grammar: 3.9,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 400,
              child: SpeakingSkillsRadar(
                skills: skills,
                locale: ContentLocale.en,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Speaking Skills'), findsOneWidget);
    expect(find.textContaining('Pronunciation'), findsWidgets);
    expect(find.textContaining('Fluency'), findsWidgets);
    expect(find.textContaining('Confidence'), findsWidgets);
    expect(find.textContaining('Vocabulary'), findsWidgets);
    expect(find.textContaining('Grammar'), findsWidgets);
  });
}
