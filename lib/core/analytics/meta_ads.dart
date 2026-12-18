import 'dart:async';
import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../services/google_test_device.dart';

/// Meta App Events for ad measurement.
///
/// Sends only app activation, completed registration, and subscribe.
/// Stays off in debug builds, on Google Play pre-launch devices, and until
/// the native App ID and client token are present.
class MetaAds {
  MetaAds._();

  static final FacebookAppEvents _events = FacebookAppEvents();
  static Future<void>? _starting;
  static bool _ready = false;

  /// Same release gate as Firebase Analytics. Safe to call more than once.
  static Future<void> start() {
    return _starting ??= _start();
  }

  static Future<void> logCompleteRegistration() async {
    await start();
    if (!_ready) return;
    try {
      await _events.logCompletedRegistration();
    } catch (e) {
      debugPrint('Meta CompleteRegistration failed: $e');
    }
  }

  static Future<void> logSubscribe({
    required double price,
    required String currency,
    required String orderId,
  }) async {
    await start();
    if (!_ready) return;
    try {
      await _events.logSubscribe(
        price: price,
        currency: currency,
        orderId: orderId,
      );
    } catch (e) {
      debugPrint('Meta Subscribe failed: $e');
    }
  }

  static Future<void> _start() async {
    if (kIsWeb || kDebugMode) return;
    if (!Platform.isIOS && !Platform.isAndroid) return;
    try {
      if (await isGoogleTestDevice()) return;
      var allowAdvertiserId = true;
      if (Platform.isIOS) {
        await _afterFirstFrame();
        final status =
            await AppTrackingTransparency.requestTrackingAuthorization();
        allowAdvertiserId = status == TrackingStatus.authorized;
      }
      await _events.initializeSdk();
      await _events.setAdvertiserIdCollectionEnabled(allowAdvertiserId);
      await _events.setAutoLogAppEventsEnabled(true);
      await _events.activateApp();
      _ready = true;
    } catch (e) {
      debugPrint('Meta ads not started: $e');
    }
  }

  static Future<void> _afterFirstFrame() {
    final frame = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!frame.isCompleted) frame.complete();
    });
    return frame.future;
  }
}
