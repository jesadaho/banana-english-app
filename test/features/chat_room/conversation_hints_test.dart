import 'package:banana_english/domain/entities/entities.dart';
import 'package:banana_english/features/chat_room/domain/conversation_hints.dart';
import 'package:flutter_test/flutter_test.dart';

SimulationConfig _movieTicket() {
  return const SimulationConfig(
    simulationId: 'foundation_v7_u09n09',
    title: 'Buy a Movie Ticket',
    missionNumber: 1,
    missionTitleTh: 'Buy a Movie Ticket',
    scenarioTh: 'ซื้อตั๋วหนัง',
    goalsTh: ['ขอตั๋วหนึ่งใบ', 'ยืนยันวันและเวลาของหนัง'],
    goalHints: [
      null,
      SimulationGoalHint(
        intentTh: 'ทวนวันและเวลาหนัง',
        starterEn: 'On Friday …',
        modelEn: 'On Friday at ten.',
      ),
    ],
    difficulty: 'easy',
    estimatedMinutes: 4,
    bananaCost: 1,
    systemInstruction: '',
    successCriteria: ['ticket', 'time'],
    maxTurns: 5,
    vocabDrill: [
      VocabDrillWord(
        word: 'One ticket, please',
        pronunciation: '',
        meaningTh: 'ขอตั๋วหนึ่งใบ',
      ),
      VocabDrillWord(
        word: 'Friday at ten?',
        pronunciation: '',
        meaningTh: 'ยืนยันวันและเวลาของหนัง',
      ),
    ],
  );
}

void main() {
  test('first stuck sheet is the ticket request', () {
    final hints = conversationExpectedHints(_movieTicket(), const {});
    expect(hints.map((hint) => hint.sentenceEn), ['One ticket, please']);
    expect(hints.single.label, 'ขอตั๋วหนึ่งใบ');
  });

  test('later sheet keeps the expected line and drops the starter fragment',
      () {
    final hints = conversationExpectedHints(
      _movieTicket(),
      const {'ticket': true},
    );
    expect(
      hints.map((hint) => hint.sentenceEn),
      ['Friday at ten?', 'On Friday at ten.'],
    );
    expect(hints.any((hint) => hint.sentenceEn.contains('…')), isFalse);
  });
}
