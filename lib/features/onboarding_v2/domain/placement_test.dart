/// Placement test for onboarding v2.
///
/// MOCK: the question bank and scoring live in the app until the API exists.
/// Swap [placementRepositoryProvider] for an API-backed implementation later;
/// screens only talk to [PlacementRepository].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PlacementQuestionKind {
  /// Read the prompt and pick an answer.
  read,

  /// Teacher audio (device TTS in the mock) then pick an answer.
  listen,
}

class PlacementQuestion {
  const PlacementQuestion({
    required this.id,
    required this.kind,
    required this.prompt,
    required this.promptTh,
    required this.options,
    required this.correctIndex,
    this.audioText,
  });

  final String id;
  final PlacementQuestionKind kind;

  /// English line shown as Teacher B's bubble.
  final String prompt;

  /// Thai instruction under the bubble.
  final String promptTh;
  final List<String> options;
  final int correctIndex;

  /// Spoken text for [PlacementQuestionKind.listen]; defaults to [prompt].
  final String? audioText;
}

class PlacementAnswer {
  const PlacementAnswer({required this.questionId, this.selectedIndex});

  final String questionId;

  /// null = skipped ("ไม่รู้").
  final int? selectedIndex;
}

class PlacementResult {
  const PlacementResult({
    required this.level,
    required this.correct,
    required this.total,
  });

  /// `A1` | `A2` | `B1`
  final String level;
  final int correct;
  final int total;

  /// Maps to the self-reported level values the API already accepts.
  String get surveyLevel => switch (level) {
        'B1' => 'intermediate',
        'A2' => 'elementary',
        _ => 'beginner',
      };
}

/// Teacher John interview covers A1 skills. High scores → A2, otherwise A1.
String placementLevelFromInterview({
  required int correct,
  required int total,
}) {
  if (total <= 0) return 'A1';
  return correct >= (total * 0.5).ceil() ? 'A2' : 'A1';
}

abstract class PlacementRepository {
  Future<List<PlacementQuestion>> fetchQuestions();
  Future<PlacementResult> submit(List<PlacementAnswer> answers);
}

class MockPlacementRepository implements PlacementRepository {
  const MockPlacementRepository();

  @override
  Future<List<PlacementQuestion>> fetchQuestions() async => mockPlacementQuestions;

  @override
  Future<PlacementResult> submit(List<PlacementAnswer> answers) async {
    final byId = {for (final q in mockPlacementQuestions) q.id: q};
    var correct = 0;
    for (final a in answers) {
      final q = byId[a.questionId];
      if (q != null && a.selectedIndex == q.correctIndex) correct++;
    }
    final total = mockPlacementQuestions.length;
    final level = correct >= 16
        ? 'B1'
        : correct >= 10
            ? 'A2'
            : 'A1';
    return PlacementResult(level: level, correct: correct, total: total);
  }
}

final placementRepositoryProvider = Provider<PlacementRepository>(
  (ref) => const MockPlacementRepository(),
);

/// 20 items, easy → harder. Mock content: replace with the real bank.
const mockPlacementQuestions = <PlacementQuestion>[
  PlacementQuestion(id: 'p01', kind: PlacementQuestionKind.listen, prompt: 'Hello! How are you?', promptTh: 'ฟังแล้วเลือกคำตอบที่เหมาะ', options: ["I'm fine, thank you.", "I'm ten.", 'I am a book.'], correctIndex: 0),
  PlacementQuestion(id: 'p02', kind: PlacementQuestionKind.read, prompt: 'What is your name?', promptTh: 'ตอบคำถามนี้', options: ['My name is Ploy.', 'I like rice.', 'It is Monday.'], correctIndex: 0),
  PlacementQuestion(id: 'p03', kind: PlacementQuestionKind.listen, prompt: 'Where do you live?', promptTh: 'ฟังแล้วเลือกคำตอบที่ตอบคำถามได้', options: ['I live in Bangkok.', 'I like Bangkok food.', 'I am fine, thank you.'], correctIndex: 0),
  PlacementQuestion(id: 'p04', kind: PlacementQuestionKind.read, prompt: 'I ___ a student.', promptTh: 'เติมคำที่ถูก', options: ['am', 'is', 'are'], correctIndex: 0),
  PlacementQuestion(id: 'p05', kind: PlacementQuestionKind.listen, prompt: 'How old are you?', promptTh: 'ฟังแล้วเลือกคำตอบ', options: ["I'm 20 years old.", "I'm from Thailand.", "I'm happy."], correctIndex: 0),
  PlacementQuestion(id: 'p06', kind: PlacementQuestionKind.read, prompt: 'She ___ coffee every morning.', promptTh: 'เติมคำที่ถูก', options: ['drinks', 'drink', 'drinking'], correctIndex: 0),
  PlacementQuestion(id: 'p07', kind: PlacementQuestionKind.listen, prompt: 'What do you do on weekends?', promptTh: 'ฟังแล้วเลือกคำตอบที่เหมาะ', options: ['I usually play football.', 'Yes, I do.', 'It is on the table.'], correctIndex: 0),
  PlacementQuestion(id: 'p08', kind: PlacementQuestionKind.read, prompt: 'There ___ two cats in the garden.', promptTh: 'เติมคำที่ถูก', options: ['are', 'is', 'am'], correctIndex: 0),
  PlacementQuestion(id: 'p09', kind: PlacementQuestionKind.listen, prompt: 'Can I have the bill, please?', promptTh: 'ประโยคนี้พูดที่ไหน?', options: ['At a restaurant', 'At a school', 'At a hospital'], correctIndex: 0),
  PlacementQuestion(id: 'p10', kind: PlacementQuestionKind.read, prompt: 'I ___ to the market yesterday.', promptTh: 'เติมคำที่ถูก', options: ['went', 'go', 'going'], correctIndex: 0),
  PlacementQuestion(id: 'p11', kind: PlacementQuestionKind.listen, prompt: 'What did you do last weekend?', promptTh: 'ฟังแล้วเลือกคำตอบที่เหมาะ', options: ['I visited my grandparents.', 'I visit my grandparents tomorrow.', 'I am visiting now.'], correctIndex: 0),
  PlacementQuestion(id: 'p12', kind: PlacementQuestionKind.read, prompt: 'My brother is ___ than me.', promptTh: 'เติมคำที่ถูก', options: ['taller', 'tall', 'tallest'], correctIndex: 0),
  PlacementQuestion(id: 'p13', kind: PlacementQuestionKind.listen, prompt: 'Have you ever been to Japan?', promptTh: 'ฟังแล้วเลือกคำตอบ', options: ["Yes, I've been there twice.", 'Yes, I go there.', 'No, I am Japan.'], correctIndex: 0),
  PlacementQuestion(id: 'p14', kind: PlacementQuestionKind.read, prompt: "If it rains, we ___ at home.", promptTh: 'เติมคำที่ถูก', options: ['will stay', 'stayed', 'staying'], correctIndex: 0),
  PlacementQuestion(id: 'p15', kind: PlacementQuestionKind.listen, prompt: "I'm sorry, I can't make it tonight.", promptTh: 'ผู้พูดหมายความว่าอะไร?', options: ["They can't come tonight.", 'They will cook tonight.', 'They are making a cake.'], correctIndex: 0),
  PlacementQuestion(id: 'p16', kind: PlacementQuestionKind.read, prompt: 'The phone ___ by my sister.', promptTh: 'เติมคำที่ถูก', options: ['was broken', 'broke', 'is break'], correctIndex: 0),
  PlacementQuestion(id: 'p17', kind: PlacementQuestionKind.listen, prompt: 'How long have you been learning English?', promptTh: 'ฟังแล้วเลือกคำตอบ', options: ['For about two years.', 'Two years ago.', 'Yes, English.'], correctIndex: 0),
  PlacementQuestion(id: 'p18', kind: PlacementQuestionKind.read, prompt: "She said she ___ tired.", promptTh: 'เติมคำที่ถูก', options: ['was', 'is being', 'be'], correctIndex: 0),
  PlacementQuestion(id: 'p19', kind: PlacementQuestionKind.listen, prompt: 'Would you mind opening the window?', promptTh: 'ตอบแบบสุภาพที่สุด', options: ['Not at all.', 'Yes, open.', 'I mind the window.'], correctIndex: 0),
  PlacementQuestion(id: 'p20', kind: PlacementQuestionKind.read, prompt: 'I wish I ___ more time to travel.', promptTh: 'เติมคำที่ถูก', options: ['had', 'have', 'will have'], correctIndex: 0),
];
