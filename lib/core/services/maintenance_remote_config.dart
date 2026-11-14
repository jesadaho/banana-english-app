import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

/// Firebase Remote Config keys for app-wide maintenance mode.
///
/// Console → Remote Config (publish after edit):
/// - [keyEnabled] bool — default false
/// - [keyTitle] string
/// - [keyMessage] string
abstract final class MaintenanceRemoteConfigKeys {
  static const keyEnabled = 'maintenance_enabled';
  static const keyTitle = 'maintenance_title';
  static const keyMessage = 'maintenance_message';
}

class MaintenanceStatus {
  const MaintenanceStatus({
    required this.enabled,
    required this.title,
    required this.message,
  });

  final bool enabled;
  final String title;
  final String message;

  static const inactive = MaintenanceStatus(
    enabled: false,
    title: '',
    message: '',
  );
}

/// Reads maintenance flags from Firebase Remote Config.
/// Fail-open: any error / unsupported platform → [MaintenanceStatus.inactive].
class MaintenanceRemoteConfig {
  MaintenanceRemoteConfig({FirebaseRemoteConfig? remoteConfig})
      : _remoteConfig = remoteConfig;

  FirebaseRemoteConfig? _remoteConfig;

  static const _defaultTitle = '🚧 กำลังปรับปรุงอยู่';
  static const _defaultMessage = 'ครูพี่บีกำลังอัปเดตให้ดีขึ้น 🍌\n'
      'อีกไม่นานก็กลับมาฝึกภาษาอังกฤษกันได้แล้ว';

  static const _fetchDeadline = Duration(seconds: 12);

  Future<MaintenanceStatus> fetchStatus() async {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) {
      return MaintenanceStatus.inactive;
    }

    if (Firebase.apps.isEmpty) {
      debugPrint(
          'Maintenance Remote Config skipped (Firebase not initialized)');
      return MaintenanceStatus.inactive;
    }

    try {
      return await _fetchStatusOnce().timeout(
        _fetchDeadline,
        onTimeout: () {
          debugPrint('Maintenance Remote Config timed out (fail-open)');
          return MaintenanceStatus.inactive;
        },
      );
    } catch (e, st) {
      debugPrint('Maintenance Remote Config failed (fail-open): $e\n$st');
      return MaintenanceStatus.inactive;
    }
  }

  Future<MaintenanceStatus> _fetchStatusOnce() async {
    final remoteConfig = _remoteConfig ?? FirebaseRemoteConfig.instance;
    _remoteConfig = remoteConfig;

    await remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        // Keep short so ops can flip maintenance without waiting an hour.
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(minutes: 5),
      ),
    );
    await remoteConfig.setDefaults(const {
      MaintenanceRemoteConfigKeys.keyEnabled: false,
      MaintenanceRemoteConfigKeys.keyTitle: _defaultTitle,
      MaintenanceRemoteConfigKeys.keyMessage: _defaultMessage,
    });

    await remoteConfig.fetchAndActivate();

    final enabled =
        remoteConfig.getBool(MaintenanceRemoteConfigKeys.keyEnabled);
    if (!enabled) return MaintenanceStatus.inactive;

    final title =
        remoteConfig.getString(MaintenanceRemoteConfigKeys.keyTitle).trim();
    final message =
        remoteConfig.getString(MaintenanceRemoteConfigKeys.keyMessage).trim();

    return MaintenanceStatus(
      enabled: true,
      title: title.isEmpty ? _defaultTitle : title,
      message: message.isEmpty ? _defaultMessage : message,
    );
  }
}
