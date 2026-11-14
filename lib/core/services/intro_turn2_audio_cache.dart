import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Bundled WAV cache for intro Turn 2 (praise + ask name).
class IntroTurn2AudioCache {
  static const assetPath = 'assets/audio/banana_intro_turn2.wav';

  Future<Uint8List>? _load;

  Future<Uint8List> loadBytes() {
    return _load ??= () async {
      final data = await rootBundle.load(assetPath);
      return data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
    }();
  }

  Future<Uint8List?> cachedBytes() async {
    final bytes = await loadBytes();
    return bytes.isNotEmpty ? bytes : null;
  }

  Future<void> warmUp() async {
    await loadBytes();
  }
}
