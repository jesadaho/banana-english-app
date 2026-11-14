import 'package:banana_english/features/speak_card/data/word_cards_progress.dart';
import 'package:banana_english/features/speak_card/domain/speak_card_rules.dart';
import 'package:banana_english/features/speak_card/presentation/word_cards_pack_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('counts distinct correct words and persists between sessions', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final pack = SpeakCardPack.all().first;
    final progress = WordCardsProgress(prefs);
    addTearDown(progress.dispose);
    await progress.recordCorrect(pack.id, pack.items[0].answer);
    await progress.recordCorrect(
        pack.id, ' ${pack.items[0].answer.toUpperCase()} ');
    await progress.recordCorrect(pack.id, pack.items[1].answer);
    expect(progress.state[pack.id], hasLength(2));
    final restored = WordCardsProgress(prefs);
    addTearDown(restored.dispose);
    expect(restored.state[pack.id], progress.state[pack.id]);
    expect(restored.state[SpeakCardPack.all()[1].id], isEmpty);
  });

  test('ignores unknown words and packs; legacy scores stay unchanged',
      () async {
    final pack = SpeakCardPack.all().first;
    final legacy = 'speak_card_best_${pack.id}';
    SharedPreferences.setMockInitialValues({legacy: '6/6'});
    final prefs = await SharedPreferences.getInstance();
    final progress = WordCardsProgress(prefs);
    addTearDown(progress.dispose);
    await progress.recordCorrect(pack.id, 'not-a-pack-answer');
    await progress.recordCorrect('unknown-pack', pack.items.first.answer);
    expect(progress.state[pack.id], isEmpty);
    expect(progress.state.containsKey('unknown-pack'), isFalse);
    expect(prefs.getString(legacy), '6/6');
  });

  test('restoration filters stale words and normalizes duplicates', () async {
    final pack = SpeakCardPack.all().first;
    final word = pack.items.first.answer;
    SharedPreferences.setMockInitialValues({
      WordCardsProgress.storageKey(pack.id): [
        word,
        word.toUpperCase(),
        'obsolete'
      ],
    });
    final progress = WordCardsProgress(await SharedPreferences.getInstance());
    addTearDown(progress.dispose);
    expect(progress.state[pack.id], {word.trim().toLowerCase()});
  });

  for (final sample in [
    (0, 13, true, '0/13 words', '0%', 0.0),
    (6, 15, false, '6/15 คำ', '40%', 0.4),
    (15, 15, true, '15/15 words', '100%', 1.0),
    (20, 15, true, '15/15 words', '100%', 1.0),
    (0, 0, true, '0/0 words', '0%', 0.0)
  ]) {
    testWidgets('renders bounded progress ${sample.$1}/${sample.$2}',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
            width: 150,
            child: WordCardsPackProgress(
              completed: sample.$1,
              total: sample.$2,
              english: sample.$3,
              textStyle: const TextStyle(fontSize: 11),
            )),
      ))));
      expect(find.text(sample.$4), findsOneWidget);
      expect(find.text(sample.$5), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
      expect(bar.value, sample.$6);
      expect(tester.takeException(), isNull);
    });
  }
}
