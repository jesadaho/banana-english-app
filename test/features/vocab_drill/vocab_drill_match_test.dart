import 'package:banana_english/features/vocab_drill/domain/vocab_drill_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds expected carrier sentences for a single word', () {
    final sentences = expectedSentencesForVocabTarget('book');
    expect(sentences, contains('book'));
    expect(sentences, contains('This is a book'));
    expect(sentences, contains("It's a book"));
    expect(sentences, contains('The word is book'));
  });

  test('uses an before vowel-starting words', () {
    final sentences = expectedSentencesForVocabTarget('apple');
    expect(sentences, contains('This is an apple'));
    expect(sentences, contains("It's an apple"));
  });

  test('passes bare word or carrier sentence transcripts', () {
    expect(
      vocabDrillTranscriptMatches(transcript: 'book', target: 'book'),
      isTrue,
    );
    expect(
      vocabDrillTranscriptMatches(
        transcript: 'This is a book.',
        target: 'book',
      ),
      isTrue,
    );
    expect(
      vocabDrillTranscriptMatches(
        transcript: "It's a book",
        target: 'book',
      ),
      isTrue,
    );
  });

  test('passes soft mishears inside a sentence', () {
    expect(
      vocabDrillTranscriptMatches(
        transcript: 'This is a buk',
        target: 'book',
      ),
      isTrue,
    );
    expect(
      vocabDrillTranscriptMatches(transcript: 'tirty', target: 'thirty'),
      isTrue,
    );
  });

  test('still rejects unrelated speech', () {
    expect(
      vocabDrillTranscriptMatches(
        transcript: 'I like pizza',
        target: 'book',
      ),
      isFalse,
    );
  });

  test('honors authored expected sentences', () {
    expect(
      vocabDrillTranscriptMatches(
        transcript: 'Please say thank you',
        target: 'Thank you',
        expectedSentences: expectedSentencesForVocabTarget(
          'Thank you',
          authored: const ['Please say thank you'],
        ),
      ),
      isTrue,
    );
  });
}
