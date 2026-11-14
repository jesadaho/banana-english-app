import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers/app_providers.dart';
import '../chat_room/providers/chat_room_provider.dart';

/// Shared path into Free Talk chat after the cover screen.
Future<void> enterFreeTalk({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final topicId = AppConstants.freeTalkTopicId;
  await ref.read(ttsServiceProvider).stop();
  await ref.read(audioPlaybackServiceProvider).stop();

  if (ref.exists(chatRoomProvider(topicId))) {
    await ref.read(chatRoomProvider(topicId).notifier).abandonSession();
  }
  ref.invalidate(chatRoomProvider(topicId));

  if (!context.mounted) return;

  final restartToken = DateTime.now().millisecondsSinceEpoch;
  final chatRoute = '/chat/${AppConstants.freeTalkTopicId}?t=$restartToken';

  final recorder = ref.read(audioRecordingServiceProvider);
  final hasMic = await recorder.hasPermission();
  if (!context.mounted) return;

  if (hasMic) {
    context.go(chatRoute);
  } else {
    context.go('/mic-permission?next=${Uri.encodeComponent(chatRoute)}');
  }
}
