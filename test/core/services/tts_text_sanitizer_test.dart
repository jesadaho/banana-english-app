import 'package:flutter_test/flutter_test.dart';

import 'package:banana_english/core/services/tts_text_sanitizer.dart';

void main() {
  group('TtsTextSanitizer', () {
    test('removes symbols the engine reads aloud by name', () {
      expect(
        TtsTextSanitizer.clean('ลองฟังสองแบบนะครับ\n❌ ta-BLE\n✅ TA-ble'),
        'ลองฟังสองแบบนะครับ\nta-BLE\nTA-ble',
      );
      expect(TtsTextSanitizer.clean('👋 สวัสดีครับ'), 'สวัสดีครับ');
      expect(TtsTextSanitizer.clean('stop → สะ-ต๊อป'), 'stop สะ-ต๊อป');
    });

    test('keeps Thai, English and punctuation untouched', () {
      const line = 'พูดว่า "Good morning" นะครับ (เช้า ๆ) 7:30';
      expect(TtsTextSanitizer.clean(line), line);
    });

    test('keeps line breaks and collapses leftover spacing', () {
      expect(
        TtsTextSanitizer.clean('❌ wan\n✅ want'),
        'wan\nwant',
      );
      expect(TtsTextSanitizer.clean(''), '');
    });
  });
}
