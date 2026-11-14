import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('app.channel.shared.data');

/// True on Google Play pre-launch report / Firebase Test Lab devices
/// (Android `Settings.System` "firebase.test.lab" == "true").
Future<bool> isGoogleTestDevice() async {
  if (kIsWeb || !Platform.isAndroid) return false;
  try {
    return await _channel.invokeMethod<bool>('isTestLab') ?? false;
  } catch (_) {
    return false;
  }
}
