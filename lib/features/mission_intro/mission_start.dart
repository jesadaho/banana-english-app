import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/analytics/user_error_feedback.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/session_routing.dart';
import '../../core/providers/app_providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/simulation_display.dart';
import '../chat_room/providers/chat_room_provider.dart';
import '../learn/domain/foundation_path.dart';
import 'conversation_cutscene.dart';

/// Adventure conversations go straight on. Basics still offers warmup.
bool missionOffersWarmup(SimulationConfig simulation) {
  if (simulation.simulationId.startsWith('a2_')) return false;
  return simulation.withBriefing.vocabDrill.isNotEmpty;
}

bool missionOffersWarmupNow(WidgetRef ref, SimulationConfig simulation) {
  if (!missionOffersWarmup(simulation)) return false;
  final skipWarmup = ref
          .read(sharedPreferencesProvider)
          .getBool(AppConstants.skipWarmupIntroKey) ??
      false;
  return !skipWarmup;
}

/// Cutscene when one is published, otherwise the simulation chat.
///
/// [replaceRoute] replaces the current page, used after warmup so Back does
/// not return to the drill.
Future<void> openCutsceneOrMission({
  required BuildContext context,
  required WidgetRef ref,
  required String simulationId,
  required bool isDailyMission,
  bool replaceRoute = false,
}) async {
  final route = conversationCutsceneAfterIntro(
    simulationId: simulationId,
    cutsceneUrl: activeLearnPathFor(simulationId)
        ?.nodeByContentId(simulationId)
        ?.cutsceneUrl,
    isDailyMission: isDailyMission,
  );
  if (route != null) {
    if (replaceRoute) {
      context.pushReplacement(route);
    } else {
      context.push(route);
    }
    return;
  }

  await enterSimulationMission(
    context: context,
    ref: ref,
    simulationId: simulationId,
    isDailyMission: isDailyMission,
  );
}

/// Shared path into the simulation chat after banana check already passed.
Future<void> enterSimulationMission({
  required BuildContext context,
  required WidgetRef ref,
  required String simulationId,
  bool isDailyMission = false,
}) async {
  await ref.read(ttsServiceProvider).stop();
  await ref.read(audioPlaybackServiceProvider).stop();

  final chatKey = simulationChatKey(simulationId);
  if (ref.exists(chatRoomProvider(chatKey))) {
    await ref.read(chatRoomProvider(chatKey).notifier).abandonSession();
  }
  ref.invalidate(chatRoomProvider(chatKey));

  if (isDailyMission) {
    ref.read(pendingDailyMissionProvider.notifier).state = true;
  }

  if (!context.mounted) return;

  final restartToken = DateTime.now().millisecondsSinceEpoch;
  final chatRoute = '/chat/simulation/$simulationId?t=$restartToken';

  try {
    final recorder = ref.read(audioRecordingServiceProvider);
    final hasMic = await recorder.hasPermission();
    if (!context.mounted) return;

    if (hasMic) {
      unawaited(recorder.warmUp());
      context.go(chatRoute);
    } else {
      context.go('/mic-permission?next=${Uri.encodeComponent(chatRoute)}');
    }
  } catch (e) {
    ref.read(pendingDailyMissionProvider.notifier).state = false;
    if (!context.mounted) return;
    _showMissionStartError(context, ref, e);
    rethrow;
  }
}

void showMissionStartError(BuildContext context, WidgetRef ref, Object error) {
  _showMissionStartError(context, ref, error);
}

void _showMissionStartError(BuildContext context, WidgetRef ref, Object error) {
  showUserErrorSnackBar(
    context,
    source: 'mission_start',
    message: formatChatRoomError(
      error,
      showDebug: ref.read(chatDebugLogsProvider),
    ),
    duration: const Duration(seconds: 10),
  );
}
