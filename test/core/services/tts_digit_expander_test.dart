import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/core/services/tts_digit_expander.dart';

void main() {
  group('TtsDigitExpander', () {
    test('expands digits in Thai context to Thai words', () {
      expect(
        TtsDigitExpander.expand('พูดเลข 18 ให้พี่บีฟังหน่อยครับ'),
        'พูดเลข สิบแปด ให้พี่บีฟังหน่อยครับ',
      );
      expect(
        TtsDigitExpander.expand('เลข 7 อ่านว่าอะไร?'),
        'เลข เจ็ด อ่านว่าอะไร?',
      );
      expect(
        TtsDigitExpander.expand('เลข 11 คือ eleven'),
        'เลข สิบเอ็ด คือ eleven',
      );
      expect(
        TtsDigitExpander.expand('ยี่สิบเอ็ดคือ 21'),
        'ยี่สิบเอ็ดคือ ยี่สิบเอ็ด',
      );
    });

    test('expands digits in English context to English words', () {
      expect(
        TtsDigitExpander.expand('Say 18 please'),
        'Say eighteen please',
      );
      expect(
        TtsDigitExpander.expand('Number 21 is twenty-one'),
        'Number twenty one is twenty-one',
      );
    });

    test('keeps English number words and skips clock times', () {
      expect(
        TtsDigitExpander.expand('เยี่ยมเลยครับ twelve ถูกต้องครับ'),
        'เยี่ยมเลยครับ twelve ถูกต้องครับ',
      );
      expect(
        TtsDigitExpander.expand('7:30 อ่านว่า It\'s seven thirty'),
        '7:30 อ่านว่า It\'s seven thirty',
      );
    });

    test('maps digit + คือ / อ่านว่า as Thai even after English words', () {
      expect(
        TtsDigitExpander.expand(
          'เลข 0 อ่านว่า zero, 1 คือ one, 2 คือ two',
        ),
        'เลข ศูนย์ อ่านว่า zero, หนึ่ง คือ one, สอง คือ two',
      );
      expect(
        TtsDigitExpander.expand('zero, 1 คือ one'),
        'zero, หนึ่ง คือ one',
      );
    });
  });
}
