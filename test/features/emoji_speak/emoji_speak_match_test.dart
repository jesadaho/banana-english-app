import 'package:banana_english/features/emoji_speak/domain/emoji_speak_match.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tea accepts the drink and the letter GCP returns for it', () {
    expect(matchesEmojiSpeakAnswer('tea', 'tea'), isTrue);
    expect(matchesEmojiSpeakAnswer('Tea.', 'tea'), isTrue);
    expect(matchesEmojiSpeakAnswer('T.', 'tea'), isTrue);
    expect(matchesEmojiSpeakAnswer('TT.', 'tea'), isTrue);
    expect(matchesEmojiSpeakAnswer('TTT.', 'tea'), isTrue);
    expect(matchesEmojiSpeakAnswer('tee', 'tea'), isTrue);
    expect(matchesEmojiSpeakAnswer('ที', 'tea'), isTrue);
    expect(matchesEmojiSpeakAnswer('ชา', 'tea'), isTrue);
  });

  test('tea does not accept another drink that only contains the letter t', () {
    expect(matchesEmojiSpeakAnswer('water', 'tea'), isFalse);
    expect(matchesEmojiSpeakAnswer('coffee', 'tea'), isFalse);
  });

  test('rice accepts near STT spellings and rejects another food', () {
    expect(matchesEmojiSpeakAnswer('Rice.', 'rice'), isTrue);
    expect(matchesEmojiSpeakAnswer('Rise.', 'rice'), isTrue);
    expect(matchesEmojiSpeakAnswer('Reis.', 'rice'), isTrue);
    expect(matchesEmojiSpeakAnswer('bread', 'rice'), isFalse);
    expect(matchesEmojiSpeakAnswer('water', 'rice'), isFalse);
  });
}
