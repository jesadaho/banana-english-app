import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/session_routing.dart';
import '../../core/providers/app_providers.dart';
import '../chat_room/providers/chat_room_provider.dart';

/// Shared path into a Learn teaching chat after Lesson Cover.
Future<void> enterLearnLesson({
  required BuildContext context,
  required WidgetRef ref,
  required String lessonId,
}) async {
  await ref.read(ttsServiceProvider).stop();
  await ref.read(audioPlaybackServiceProvider).stop();
  final chatKey = lessonChatKey(lessonId);
  if (ref.exists(chatRoomProvider(chatKey))) {
    await ref.read(chatRoomProvider(chatKey).notifier).abandonSession();
  }
  ref.invalidate(chatRoomProvider(chatKey));

  if (!context.mounted) return;

  final restartToken = DateTime.now().millisecondsSinceEpoch;
  final chatRoute = '/chat/lesson/$lessonId?t=$restartToken';

  final recorder = ref.read(audioRecordingServiceProvider);
  final hasMic = await recorder.hasPermission();
  if (!context.mounted) return;

  if (hasMic) {
    context.go(chatRoute);
  } else {
    context.go('/mic-permission?next=${Uri.encodeComponent(chatRoute)}');
  }
}
