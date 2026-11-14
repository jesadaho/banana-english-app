import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/mission_result/domain/practice_words.dart';
import 'package:flutter_test/flutter_test.dart';

MissionResult _result({
  List<PronunciationIssue> issues = const [],
  String bestSentenceEn = '',
  List<VocabItem> vocab = const [],
}) {
  return MissionResult(
    sessionId: 's1',
    feedbackEn: 'Nice work',
    feedbackTh: 'เก่งมาก',
    grammarTip: '',
    vocab: vocab,
    duration: const Duration(minutes: 3),
    bestSentenceEn: bestSentenceEn,
    pronunciationIssues: issues,
  );
}

void main() {
  test('drops a phonetic guess that is not a real session word', () {
    final issues = resolvePracticeWords(
      _result(
        issues: const [PronunciationIssue(word: 'Rabai', scorePercent: 60)],
        bestSentenceEn: 'I have to do a coding audit. It is so difficult.',
      ),
    );
    expect(issues, isEmpty);
  });

  test('keeps real words from the best sentence or vocab', () {
    final issues = resolvePracticeWords(
      _result(
        issues: const [
          PronunciationIssue(word: 'difficult', scorePercent: 62),
          PronunciationIssue(word: 'audit', scorePercent: 70),
        ],
        bestSentenceEn: 'I have to do a coding audit. It is so difficult.',
        vocab: const [
          VocabItem(word: 'audit', meaningTh: 'การตรวจสอบ', exampleEn: ''),
        ],
      ),
    );
    expect(issues.map((item) => item.word), ['Difficult', 'Audit']);
  });

  test('fuzzy-maps a close STT token to the canonical word', () {
    const vocab = [
      VocabItem(word: 'hobby', meaningTh: 'งานอดิเรก', exampleEn: 'My hobby'),
    ];
    final issues = resolvePracticeWords(
      _result(
        issues: const [PronunciationIssue(word: 'hoby', scorePercent: 55)],
        vocab: vocab,
      ),
    );
    expect(issues.single.word, 'Hobby');
    expect(practiceWordMeaning('Hobby', _result(vocab: vocab)), 'งานอดิเรก');
  });
}
