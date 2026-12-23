import 'package:audioplayers/audioplayers.dart';

/// One mix per celebration film. Nice and Great are timed to their film (the
/// high five at 0.7s; the landing at 0.45s and the confetti at 1.0s).
///
/// The Perfect mixes are mastered hot, so they play back lower to sit at the
/// same level as Nice, Great and the streak page.
const _sounds = <String, (String, double)>{
  'normal': ('audio/celebrate_nice.mp3', 1),
  'great': ('audio/celebrate_great.mp3', 1),
  'perfect': ('ui_v2_web/studio/lesson-ending/mix.wav', .56),
  'judges': ('ui_v2_web/studio/judges/mix.wav', .67),
  'milestone': ('ui_v2_web/studio/end-moon/mix.wav', .62),
};

Future<void> playCelebrationSound(AudioPlayer player,
    {required String level}) async {
  final sound = _sounds[level];
  if (sound == null) return;
  try {
    await player.play(AssetSource(sound.$1), volume: sound.$2);
  } catch (_) {}
}
