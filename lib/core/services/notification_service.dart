import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import 'fcm_background_handler.dart';

class NotificationBootstrapResult {
  const NotificationBootstrapResult({
    this.fcmToken,
    this.timezone = 'Asia/Bangkok',
  });

  final String? fcmToken;
  final String timezone;
}

enum NotificationPermissionOutcome { granted, notDetermined, denied, error }

class NotificationPermissionResult {
  const NotificationPermissionResult({
    required this.outcome,
    this.fcmToken,
    this.status,
    this.errorMessage,
  });

  final NotificationPermissionOutcome outcome;
  final String? fcmToken;
  final AuthorizationStatus? status;
  final String? errorMessage;

  bool get isGranted =>
      outcome == NotificationPermissionOutcome.granted ||
      status == AuthorizationStatus.authorized ||
      status == AuthorizationStatus.provisional;

  bool get needsSettings =>
      outcome == NotificationPermissionOutcome.denied ||
      status == AuthorizationStatus.denied;
}

class NotificationService {
  NotificationService(this._prefs);

  final SharedPreferences _prefs;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  StreamSubscription<String>? _tokenRefreshSub;
  bool _listenersStarted = false;

  bool get _hasPromptedBefore =>
      _prefs.getBool(AppConstants.notificationPermissionPromptedKey) ?? false;

  bool get _firebaseReady => !kIsWeb && Firebase.apps.isNotEmpty;

  NotificationPermissionResult _firebaseUnavailableResult() {
    return const NotificationPermissionResult(
      outcome: NotificationPermissionOutcome.error,
    );
  }

  Future<void> _markPrompted() async {
    await _prefs.setBool(AppConstants.notificationPermissionPromptedKey, true);
  }

  /// Permission can succeed while FCM token fetch fails (e.g. missing APNS).
  Future<String?> _safeGetFcmToken(FirebaseMessaging messaging) async {
    try {
      return await messaging.getToken().timeout(const Duration(seconds: 8));
    } catch (e, st) {
      debugPrint(
          'FCM getToken failed (permission may still be granted): $e\n$st');
      return null;
    }
  }

  NotificationPermissionResult _resultFromSettings(
      NotificationSettings settings) {
    final status = settings.authorizationStatus;
    if (status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional) {
      return NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.granted,
        status: status,
      );
    }

    if (status == AuthorizationStatus.notDetermined) {
      return NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.notDetermined,
        status: status,
      );
    }

    return NotificationPermissionResult(
      outcome: NotificationPermissionOutcome.denied,
      status: status,
    );
  }

  Future<NotificationPermissionResult> _finalizeGranted(
    NotificationSettings settings,
    FirebaseMessaging messaging,
  ) async {
    final token = await _safeGetFcmToken(messaging);
    return NotificationPermissionResult(
      outcome: NotificationPermissionOutcome.granted,
      fcmToken: token,
      status: settings.authorizationStatus,
    );
  }

  /// Full initialize: requests permission + gets token.
  /// Used when permission has already been granted in a prior session.
  Future<NotificationBootstrapResult> initialize() async {
    if (kIsWeb) {
      final timezone = await _resolveTimezone();
      return NotificationBootstrapResult(timezone: timezone);
    }

    final timezone = await _resolveTimezone();
    if (!_firebaseReady) {
      return NotificationBootstrapResult(timezone: timezone);
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        final token = await _safeGetFcmToken(messaging);
        return NotificationBootstrapResult(
          fcmToken: token,
          timezone: timezone,
        );
      }
    } catch (e, st) {
      debugPrint('Notification initialize failed: $e\n$st');
    }

    return NotificationBootstrapResult(timezone: timezone);
  }

  /// Bootstrap without triggering any permission dialog.
  /// Only resolves timezone; gets token if permission was already granted.
  Future<NotificationBootstrapResult> initializeWithoutPermission() async {
    final timezone = await _resolveTimezone();

    if (kIsWeb) {
      return NotificationBootstrapResult(timezone: timezone);
    }

    if (!_firebaseReady) {
      return NotificationBootstrapResult(timezone: timezone);
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.getNotificationSettings();

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        final token = await _safeGetFcmToken(messaging);
        return NotificationBootstrapResult(fcmToken: token, timezone: timezone);
      }
    } catch (e, st) {
      debugPrint('Notification bootstrap failed: $e\n$st');
    }

    return NotificationBootstrapResult(timezone: timezone);
  }

  Future<NotificationPermissionResult> checkPermission() async {
    if (kIsWeb) {
      return const NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.denied,
      );
    }

    if (!_firebaseReady) {
      return _firebaseUnavailableResult();
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        return _finalizeGranted(settings, messaging);
      }

      if (settings.authorizationStatus == AuthorizationStatus.notDetermined) {
        return NotificationPermissionResult(
          outcome: NotificationPermissionOutcome.notDetermined,
          status: settings.authorizationStatus,
        );
      }

      return NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.denied,
        status: settings.authorizationStatus,
      );
    } catch (e, st) {
      debugPrint('Notification permission check failed: $e\n$st');
      return NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.error,
        errorMessage: e.toString(),
      );
    }
  }

  /// Requests notification permission when still undetermined.
  /// Returns the current status without re-prompting if already decided.
  Future<NotificationPermissionResult> requestPermission() async {
    if (kIsWeb) {
      return const NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.denied,
      );
    }

    if (!_firebaseReady) {
      return _firebaseUnavailableResult();
    }

    try {
      final messaging = FirebaseMessaging.instance;
      final current = await messaging.getNotificationSettings();
      debugPrint(
        'Notification permission before request: '
        '${current.authorizationStatus.name}',
      );

      if (current.authorizationStatus == AuthorizationStatus.authorized ||
          current.authorizationStatus == AuthorizationStatus.provisional) {
        return _finalizeGranted(current, messaging);
      }

      if (current.authorizationStatus == AuthorizationStatus.denied) {
        if (!_hasPromptedBefore) {
          // Some Android builds report denied before the first POST_NOTIFICATIONS prompt.
          await Future<void>.delayed(Duration.zero);
          final settings = await messaging.requestPermission(
            alert: true,
            badge: true,
            sound: true,
          );
          await _markPrompted();

          debugPrint(
            'Notification permission after first Android request: '
            '${settings.authorizationStatus.name}',
          );

          final result = _resultFromSettings(settings);
          if (result.isGranted) {
            return _finalizeGranted(settings, messaging);
          }
          return result;
        }

        return NotificationPermissionResult(
          outcome: NotificationPermissionOutcome.denied,
          status: current.authorizationStatus,
        );
      }

      // Let the platform attach the current Activity on Android before prompting.
      await Future<void>.delayed(Duration.zero);
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await _markPrompted();

      debugPrint(
        'Notification permission after request: '
        '${settings.authorizationStatus.name}',
      );

      final result = _resultFromSettings(settings);
      if (result.isGranted) {
        return _finalizeGranted(settings, messaging);
      }
      return result;
    } catch (e, st) {
      debugPrint('Notification permission request failed: $e\n$st');
      return NotificationPermissionResult(
        outcome: NotificationPermissionOutcome.error,
        errorMessage: e.toString(),
      );
    }
  }

  /// Explicitly requests notification permission and returns the FCM token
  /// if the user grants it. Returns null if denied.
  @Deprecated('Use requestPermission()')
  Future<String?> requestPermissionAndGetToken() async {
    final result = await requestPermission();
    return result.fcmToken;
  }

  Future<String> _resolveTimezone() async {
    try {
      return await FlutterTimezone.getLocalTimezone();
    } catch (_) {
      return 'Asia/Bangkok';
    }
  }

  Future<void> startMessageListeners({
    VoidCallback? onForegroundMessage,
    void Function(String route)? onNavigate,
    Future<void> Function(String token)? onTokenRefresh,
  }) async {
    if (kIsWeb || _listenersStarted || !_firebaseReady) return;
    _listenersStarted = true;

    try {
      final messaging = FirebaseMessaging.instance;

      _foregroundSub = FirebaseMessaging.onMessage.listen((_) {
        onForegroundMessage?.call();
      });

      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        onForegroundMessage?.call();
        final route = routeFromRemoteMessage(message);
        if (route != null) onNavigate?.call(route);
      });

      if (onTokenRefresh != null) {
        _tokenRefreshSub = messaging.onTokenRefresh.listen((token) {
          unawaited(onTokenRefresh(token));
        });
      }

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        onForegroundMessage?.call();
        final route = routeFromRemoteMessage(initial);
        if (route != null) {
          Future<void>.delayed(const Duration(milliseconds: 400), () {
            onNavigate?.call(route);
          });
        }
      }
    } catch (e, st) {
      debugPrint('Notification listeners failed to start: $e\n$st');
      _listenersStarted = false;
    }
  }

  void disposeListeners() {
    unawaited(_foregroundSub?.cancel());
    unawaited(_openedAppSub?.cancel());
    unawaited(_tokenRefreshSub?.cancel());
    _foregroundSub = null;
    _openedAppSub = null;
    _tokenRefreshSub = null;
    _listenersStarted = false;
  }
}
