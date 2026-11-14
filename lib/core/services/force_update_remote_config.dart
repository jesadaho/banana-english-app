import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import 'app_version.dart';

/// Firebase Remote Config key for forced app update.
///
/// Console → Remote Config (string, publish after edit):
/// - [keyConfig] JSON, e.g. `{"minVersion":"1.1.0"}`
///
/// Optional JSON fields:
/// - `title`, `message`
/// - `androidStoreUrl`, `iosStoreUrl` (override store links)
abstract final class ForceUpdateRemoteConfigKeys {
  static const keyConfig = 'force_update';
}

class ForceUpdateStatus {
  const ForceUpdateStatus({
    required this.required,
    required this.minVersion,
    required this.currentVersion,
    required this.title,
    required this.message,
    this.androidStoreUrl,
    this.iosStoreUrl,
  });

  final bool required;
  final String minVersion;
  final String currentVersion;
  final String title;
  final String message;
  final String? androidStoreUrl;
  final String? iosStoreUrl;

  static const inactive = ForceUpdateStatus(
    required: false,
    minVersion: '',
    currentVersion: '',
    title: '',
    message: '',
  );
}

/// Reads force-update JSON from Firebase Remote Config.
/// Fail-open: any error / unsupported platform → [ForceUpdateStatus.inactive].
class ForceUpdateRemoteConfig {
  ForceUpdateRemoteConfig({FirebaseRemoteConfig? remoteConfig})
      : _remoteConfig = remoteConfig;

  FirebaseRemoteConfig? _remoteConfig;

  static const _defaultTitle = 'อัปเดตแอปก่อนนะครับ';
  static const _defaultMessage = 'มีเวอร์ชันใหม่ที่ต้องอัปเดตก่อนใช้งานต่อ\n'
      'กดปุ่มด้านล่างเพื่อไปที่สโตร์ได้เลยครับ 🍌';
  static const _defaultConfigJson = '{"minVersion":""}';

  static const _fetchDeadline = Duration(seconds: 12);

  Future<ForceUpdateStatus> fetchStatus({
    required String currentVersion,
  }) async {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) {
      return ForceUpdateStatus.inactive;
    }
    // Sideload / QA APKs: `--dart-define=SKIP_FORCE_UPDATE=true`
    if (const bool.fromEnvironment('SKIP_FORCE_UPDATE')) {
      debugPrint('Force Update skipped (SKIP_FORCE_UPDATE)');
      return ForceUpdateStatus.inactive;
    }

    if (Firebase.apps.isEmpty) {
      debugPrint(
          'Force Update Remote Config skipped (Firebase not initialized)');
      return ForceUpdateStatus.inactive;
    }

    try {
      return await _fetchStatusOnce(currentVersion: currentVersion).timeout(
        _fetchDeadline,
        onTimeout: () {
          debugPrint('Force Update Remote Config timed out (fail-open)');
          return ForceUpdateStatus.inactive;
        },
      );
    } catch (e, st) {
      debugPrint('Force Update Remote Config failed (fail-open): $e\n$st');
      return ForceUpdateStatus.inactive;
    }
  }

  Future<ForceUpdateStatus> _fetchStatusOnce({
    required String currentVersion,
  }) async {
    final remoteConfig = _remoteConfig ?? FirebaseRemoteConfig.instance;
    _remoteConfig = remoteConfig;

    await remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(minutes: 5),
      ),
    );
    await remoteConfig.setDefaults(const {
      ForceUpdateRemoteConfigKeys.keyConfig: _defaultConfigJson,
    });

    await remoteConfig.fetchAndActivate();

    final raw =
        remoteConfig.getString(ForceUpdateRemoteConfigKeys.keyConfig).trim();
    return parseStatus(
      configJson: raw.isEmpty ? _defaultConfigJson : raw,
      currentVersion: currentVersion,
    );
  }

  /// Pure parse + compare — used by [fetchStatus] and unit tests.
  static ForceUpdateStatus parseStatus({
    required String configJson,
    required String currentVersion,
  }) {
    try {
      final decoded = jsonDecode(configJson);
      if (decoded is! Map) return ForceUpdateStatus.inactive;

      final map = Map<String, dynamic>.from(decoded);
      final minVersion = '${map['minVersion'] ?? ''}'.trim();
      if (minVersion.isEmpty) {
        return ForceUpdateStatus(
          required: false,
          minVersion: '',
          currentVersion: currentVersion,
          title: '',
          message: '',
        );
      }

      final title = '${map['title'] ?? ''}'.trim();
      final message = '${map['message'] ?? ''}'.trim();
      final androidStoreUrl = _optionalUrl(map['androidStoreUrl']);
      final iosStoreUrl = _optionalUrl(map['iosStoreUrl']);
      final requiredUpdate = isAppVersionBelowMin(currentVersion, minVersion);

      return ForceUpdateStatus(
        required: requiredUpdate,
        minVersion: minVersion,
        currentVersion: currentVersion,
        title: title.isEmpty ? _defaultTitle : title,
        message: message.isEmpty ? _defaultMessage : message,
        androidStoreUrl: androidStoreUrl,
        iosStoreUrl: iosStoreUrl,
      );
    } catch (e, st) {
      debugPrint('Force Update config parse failed (fail-open): $e\n$st');
      return ForceUpdateStatus.inactive;
    }
  }

  static String? _optionalUrl(Object? value) {
    final text = '$value'.trim();
    if (text.isEmpty || text == 'null') return null;
    return text;
  }
}
