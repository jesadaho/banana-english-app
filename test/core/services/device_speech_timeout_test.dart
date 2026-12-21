import 'package:banana_english/core/services/tts_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('device speech timeout stays between 8s and 30s', () {
    expect(deviceSpeechTimeout('Hi'), const Duration(seconds: 8));
    expect(
      deviceSpeechTimeout('สุดยอดครับ วันนี้คุณทักทายได้หลายแบบแล้ว'),
      greaterThan(const Duration(seconds: 8)),
    );
    expect(
      deviceSpeechTimeout('ก' * 400),
      const Duration(seconds: 30),
    );
  });
}
