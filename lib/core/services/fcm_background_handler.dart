import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint(
    'FCM background message: ${message.messageId} '
    'title=${message.notification?.title}',
  );
}

String? routeFromRemoteMessage(RemoteMessage message) {
  final route = message.data['route'];
  if (route == null || route.trim().isEmpty) return null;
  return route.trim();
}
