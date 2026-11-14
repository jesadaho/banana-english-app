import 'dart:ui' as ui;

import 'package:banana_english/features/speak_card/domain/speak_card_rules.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every playable Word Cards pack has a bundled 192px icon', () async {
    final packs = SpeakCardPack.all();
    expect(packs, isNotEmpty);
    for (final pack in packs) {
      final bytes = await rootBundle.load(
        'assets/images/word_cards/${pack.id}.webp',
      );
      final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      ));
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 192, reason: pack.id);
      expect(frame.image.height, 192, reason: pack.id);
      frame.image.dispose();
      codec.dispose();
    }
  });
}
