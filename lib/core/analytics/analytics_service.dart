import 'dart:io' show Platform;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'analytics_events.dart';

abstract class AnalyticsService {
  Future<void> log(String event, [Map<String, Object?> params = const {}]);

  Future<void> setUserProperty(String name, String? value);

  /// Internal id (the API's anonymousId, never an email) so events can be
  /// joined with the database.
  Future<void> setUserId(String? id);

  Future<void> logAppOpen();

  Future<void> logFirstOpenIfNeeded();

  /// Sets the current screen; Analytics attaches it to every later event
  /// (`Page title and screen name`), errors included.
  Future<void> logScreenView(String screenName);
}

class NoOpAnalyticsService implements AnalyticsService {
  @override
  Future<void> log(String event,
      [Map<String, Object?> params = const {}]) async {}

  @override
  Future<void> setUserProperty(String name, String? value) async {}

  @override
  Future<void> setUserId(String? id) async {}

  @override
  Future<void> logAppOpen() async {}

  @override
  Future<void> logFirstOpenIfNeeded() async {}

  @override
  Future<void> logScreenView(String screenName) async {}
}

class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService({
    required FirebaseAnalytics analytics,
    required PackageInfo packageInfo,
    required Future<bool> Function() isFirstOpen,
    required Future<void> Function() markFirstOpenLogged,
  })  : _analytics = analytics,
        _packageInfo = packageInfo,
        _isFirstOpen = isFirstOpen,
        _markFirstOpenLogged = markFirstOpenLogged;

  final FirebaseAnalytics _analytics;
  final PackageInfo _packageInfo;
  final Future<bool> Function() _isFirstOpen;
  final Future<void> Function() _markFirstOpenLogged;

  Map<String, Object> get _defaultParams => {
        AnalyticsParams.appVersion: _packageInfo.version,
        AnalyticsParams.platform: _platformName,
        AnalyticsParams.language: _languageCode,
      };

  String get _platformName {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    if (Platform.isAndroid) return 'android';
    return 'other';
  }

  String get _languageCode {
    final locale = Platform.localeName;
    if (locale.isEmpty) return 'th';
    return locale.split('_').first.toLowerCase();
  }

  @override
  Future<void> log(
    String event, [
    Map<String, Object?> params = const {},
  ]) async {
    final merged = <String, Object>{
      ..._defaultParams,
      ..._sanitizeParams(params),
    };
    await _analytics.logEvent(name: event, parameters: merged);
  }

  @override
  Future<void> setUserProperty(String name, String? value) async {
    await _analytics.setUserProperty(name: name, value: value);
  }

  @override
  Future<void> setUserId(String? id) async {
    await _analytics.setUserId(id: id);
  }

  @override
  Future<void> logAppOpen() async {
    await log(AnalyticsEvents.appOpen);
  }

  @override
  Future<void> logFirstOpenIfNeeded() async {
    // `first_open` is reserved: Firebase logs it automatically and throws if
    // we log it ourselves (that threw on every launch, since the mark below
    // was never reached). Only keep the local flag.
    if (!await _isFirstOpen()) return;
    await _markFirstOpenLogged();
  }

  @override
  Future<void> logScreenView(String screenName) async {
    await _analytics.logScreenView(
      screenName: screenName,
      screenClass: screenName,
    );
  }

  Map<String, Object> _sanitizeParams(Map<String, Object?> params) {
    final sanitized = <String, Object>{};
    for (final entry in params.entries) {
      final value = entry.value;
      if (value == null) continue;
      if (value is bool) {
        sanitized[entry.key] = value ? 1 : 0;
      } else if (value is String) {
        sanitized[entry.key] =
            value.length <= 100 ? value : value.substring(0, 100);
      } else if (value is int || value is double) {
        sanitized[entry.key] = value;
      }
    }
    return sanitized;
  }
}
