import 'package:banana_english/features/clips/domain/clip_dictation.dart';
import 'package:banana_english/features/clips/domain/clip_models.dart';
import 'package:banana_english/features/clips/domain/shadow_score.dart';
import 'package:banana_english/features/clips/domain/word_timing.dart';
import 'package:flutter_test/flutter_test.dart';

ClipSentence _s(String text, {List<int> hide = const [], List<String> distractors = const []}) =>
    ClipSentence(
      idx: 3,
      startMs: 0,
      endMs: 1000,
      text: text,
      textTh: '',
      dictation: ClipDictation(hide: hide, distractors: distractors),
    );

void main() {
  group('dictation', () {
    test('every word is a choice; bank = the hidden words; dots count letters', () {
      final ex = DictationExercise.from(
        _s('Can I get a large latte, please?', hide: [4, 5], distractors: ['lunch']),
      );
      expect(ex.blankIndexes, [0, 1, 2, 3, 4, 5, 6]);
      expect(ex.bank.length, 7);
      expect(ex.bank.contains('lunch'), isFalse);
      expect(ex.slots[5].dots, '•••••');
    });

    test('cap by level: A1–A2 10 choices, B1+ 12; the rest stay as hints', () {
      final s = _s('I told you that we would never ever go back there again, right?');
      final b1 = DictationExercise.from(s, level: 'B1');
      expect(b1.blankIndexes.length, 12);
      expect(b1.blankIndexes.contains(0), isFalse); // "I" stays visible
      final a2 = DictationExercise.from(s, level: 'A2');
      expect(a2.blankIndexes.length, 10);
      expect(a2.bank.length, 10);
      expect(a2.slots[1].dots, '••••'); // told
    });

    test('check ignores case and punctuation', () {
      final ex = DictationExercise.from(_s('large latte?'));
      expect(ex.check(['Large', 'latte']), [true, true]);
      expect(ex.check(['lunch', 'latte?']), [false, true]);
      expect(ex.check([null]), [false, false]);
    });
  });

  group('word cursor', () {
    final line = ClipSentence(
      idx: 0,
      startMs: 1000,
      endMs: 4000,
      text: 'Good morning, everyone. I am Georgie.',
      textTh: '',
      dictation: const ClipDictation(hide: [], distractors: []),
    );

    test('spans cover the line in order, longer words get more time', () {
      final spans = estimateWordSpans(line);
      expect(spans.length, 6);
      expect(spans.first.startMs, 1000);
      for (var i = 1; i < spans.length; i++) {
        expect(spans[i].startMs, greaterThanOrEqualTo(spans[i - 1].endMs));
      }
      expect(spans.last.endMs, lessThanOrEqualTo(4000));
      final everyone = spans[2].endMs - spans[2].startMs;
      final am = spans[4].endMs - spans[4].startMs;
      expect(everyone, greaterThan(am));
    });

    test('wordIndexAt follows the time', () {
      final spans = estimateWordSpans(line);
      expect(wordIndexAt(spans, 500), -1);
      expect(wordIndexAt(spans, 1000), 0);
      expect(wordIndexAt(spans, spans[3].startMs + 1), 3);
      expect(wordIndexAt(spans, 9999), 5);
    });
  });

  group('shadowing score', () {
    test('perfect read scores 100', () {
      final r = scoreShadowing('Sure. For here or to go?', 'sure for here or to go');
      expect(r.score, 100);
      expect(r.words.every((w) => w.status == ShadowWordStatus.good), isTrue);
    });

    test('close and missing words lower the score', () {
      final r = scoreShadowing('Sure. For here or to go?', 'sure for hear or go');
      expect(r.words[2].status, ShadowWordStatus.close); // here ~ hear
      expect(r.words[4].status, ShadowWordStatus.missed); // to
      expect(r.score, lessThan(100));
      expect(r.score, greaterThan(50));
    });

    test('extra words do not shift the alignment', () {
      final r = scoreShadowing('I like coffee', 'um I really like coffee');
      expect(r.score, 100);
    });

    test('silence scores 0', () {
      expect(scoreShadowing('Hello there', '').score, 0);
    });
  });
}
