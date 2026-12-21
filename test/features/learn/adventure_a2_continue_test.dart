import 'package:banana_english/features/learn/learn_navigation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('John final interview continues into Adventure A2', () {
    expect(opensAdventureA2AfterScenario('final_interview_john'), isTrue);
    expect(opensAdventureA2AfterScenario('final_interview_minnie'), isFalse);
    expect(opensAdventureA2AfterScenario('final_interview_nina'), isFalse);
    expect(opensAdventureA2AfterScenario(null), isFalse);
  });
}
