import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'app_haptics.dart';

const correctSuccessSfxAsset = 'audio/vocab_drill_success.mp3';

/// Soft confirmation on a correct answer / mission success.
void playCorrectSuccessHaptic() {
  AppHaptics.success();
}

/// Soft warning when the learner answers incorrectly.
void playWrongWarningHaptic() {
  AppHaptics.warning();
}

Future<void> playCorrectSuccessSfx(AudioPlayer player) async {
  playCorrectSuccessHaptic();
  try {
    await player.stop();
    await player.setReleaseMode(ReleaseMode.release);
    await player.play(
      AssetSource(correctSuccessSfxAsset),
      volume: 0.9,
    );
  } catch (e) {
    debugPrint('Success SFX failed: $e');
  }
}
