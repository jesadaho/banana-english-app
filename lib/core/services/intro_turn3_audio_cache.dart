import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../features/chat_room/domain/intro_script.dart';

/// Bundled WAV cache for intro Turn 3 (session complete).
class IntroTurn3AudioCache {
  static const _assetPaths = <IntroTurn3Case, String>{
    IntroTurn3Case.named: 'assets/audio/intro_turn3_case1.wav',
    IntroTurn3Case.fallback: 'assets/audio/intro_turn3_case2.wav',
    IntroTurn3Case.silent: 'assets/audio/intro_turn3_case3.wav',
  };

  final _bytes = <IntroTurn3Case, Uint8List>{};
  final _loads = <IntroTurn3Case, Future<Uint8List>>{};

  Future<Uint8List> _load(IntroTurn3Case turnCase) {
    return _loads[turnCase] ??= () async {
      final path = _assetPaths[turnCase]!;
      final data = await rootBundle.load(path);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      _bytes[turnCase] = bytes;
      return bytes;
    }();
  }

  Future<Uint8List?> bytesForCase(IntroTurn3Case turnCase) async {
    final bytes = await _load(turnCase);
    return bytes.isNotEmpty ? bytes : null;
  }

  Future<void> warmUp() async {
    await Future.wait(IntroTurn3Case.values.map(_load));
  }
}
