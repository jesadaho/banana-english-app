import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bundled WAV cache for intro Turn 1 opening.
class IntroTurn1AudioCache {
  static const assetPath = 'assets/audio/banana_intro_turn1.wav';

  Uint8List? _bytes;
  Future<Uint8List>? _load;

  Uint8List? get cachedBytes => _bytes;

  Future<Uint8List> loadAssetBytes() {
    return _load ??= () async {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      _bytes = bytes;
      return bytes;
    }();
  }

  Future<void> warmUp({bool prefetchApi = false}) async {
    await loadAssetBytes();
  }

  /// Kept for landing warm-up call sites; Turn 1 always uses the bundled WAV.
  Future<void> prefetchFromApi() => loadAssetBytes();
}
