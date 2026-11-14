import 'package:flutter/services.dart';

/// Opens this app's system settings page (Permissions on Android).
Future<void> openAppSettings() async {
  const channel = MethodChannel('app.channel.shared.data');
  try {
    await channel.invokeMethod('openAppSettings');
  } catch (_) {}
}
