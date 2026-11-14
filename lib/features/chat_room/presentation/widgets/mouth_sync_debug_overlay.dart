import 'package:flutter/material.dart';

import '../../domain/mouth_shape.dart';
import '../../domain/teacher_banana_lottie_config.dart';
import '../../../../domain/entities/entities.dart';

/// Lip-sync debug HUD — visible when Settings → Chat debug logs is on.
class MouthSyncDebugOverlay extends StatelessWidget {
  const MouthSyncDebugOverlay({
    super.key,
    required this.snapshot,
    required this.characterState,
    required this.ttsMode,
    this.aiDebug,
  });

  final MouthSyncSnapshot snapshot;
  final String characterState;
  final String ttsMode;
  final AiDebug? aiDebug;

  @override
  Widget build(BuildContext context) {
    final pose = TeacherBananaLottieConfig.poseName(snapshot.poseIndex);
    final blinkMode = !snapshot.blinking
        ? 'off'
        : snapshot.utteranceActive
            ? 'speak-wink'
            : 'idle-full';

    return IgnorePointer(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 210),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(8),
        ),
        child: DefaultTextStyle(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontFamily: 'monospace',
            height: 1.35,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Lip sync',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              Text('state  $characterState'),
              Text('tts    $ttsMode'),
              Text('mouth  ${snapshot.mouthLabel}'),
              Text('pose   ${snapshot.poseIndex} $pose'),
              Text('blink  ${snapshot.blinking}  $blinkMode'),
              Text('src    ${snapshot.loopActive ? 'loop' : 'idle'}'),
              Text('utt    ${snapshot.utteranceActive}'),
              if (aiDebug != null) ...[
                const SizedBox(height: 4),
                const Text('AI timing',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                Text(aiDebug!.displayText),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
