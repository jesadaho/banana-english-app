import 'package:banana_english/features/live_talk/presentation/live_talk_captions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects host questions even when STT drops the "?"', () {
    expect(liveTalkLooksLikeQuestion('What did you eat today?'), isTrue);
    expect(liveTalkLooksLikeQuestion('what did you eat today'), isTrue);
    expect(liveTalkLooksLikeQuestion('So, do you like coffee'), isTrue);
    expect(liveTalkLooksLikeQuestion('I like it. How about you'), isTrue);
    expect(liveTalkLooksLikeQuestion('Really?'), isTrue);
    expect(liveTalkLooksLikeQuestion("I'm fine thank you"), isFalse);
    expect(liveTalkLooksLikeQuestion('Today we talk about food.'), isFalse);
    expect(liveTalkLooksLikeQuestion('How'), isFalse);
  });
}
