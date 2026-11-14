import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import 'mic_session_flow.dart';

MicSessionFlow miniGameMicFlow(WidgetRef ref) => MicSessionFlow(
      recorder: ref.read(audioRecordingServiceProvider),
      stt: ref.read(groqSttServiceProvider),
    );

void warmUpMiniGameMic(WidgetRef ref) {
  unawaited(ref.read(audioRecordingServiceProvider).warmUp());
}
