import 'package:flutter/foundation.dart';

/// Runtime-selectable API targets (Debug settings).
enum ApiEnvironment {
  staging,
  production,
  local;

  String get label => switch (this) {
        ApiEnvironment.staging => 'stg',
        ApiEnvironment.production => 'prod',
        ApiEnvironment.local => 'local',
      };

  String get title => switch (this) {
        ApiEnvironment.staging => 'Staging',
        ApiEnvironment.production => 'Production',
        ApiEnvironment.local => 'Local',
      };

  String get url {
    switch (this) {
      case ApiEnvironment.staging:
        return ApiConfig.stagingUrl;
      case ApiEnvironment.production:
        return ApiConfig.productionUrl;
      case ApiEnvironment.local:
        // Android emulator loopback to host machine.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          return 'http://10.0.2.2:8000';
        }
        return 'http://localhost:8000';
    }
  }

  static ApiEnvironment? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    for (final value in ApiEnvironment.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static ApiEnvironment fromUrl(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('staging')) return ApiEnvironment.staging;
    if (lower.contains('production') ||
        lower == ApiConfig.productionUrl.toLowerCase()) {
      return ApiEnvironment.production;
    }
    if (lower.contains('localhost') ||
        lower.contains('127.0.0.1') ||
        lower.contains('10.0.2.2')) {
      return ApiEnvironment.local;
    }
    // Custom dart-define URL — treat as production-like default for picker.
    return ApiEnvironment.production;
  }
}

abstract final class ApiConfig {
  static const productionUrl =
      'https://banana-english-api-production.up.railway.app';

  static const stagingUrl = 'https://banana-english-api-staging.up.railway.app';

  static const _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Set by [apiEnvironmentProvider] so Dio + debug labels stay in sync.
  static String? _runtimeBaseUrl;

  static void bindRuntimeBaseUrl(String url) {
    _runtimeBaseUrl = url;
  }

  /// Compile-time default (ignores Debug picker).
  static String get compileTimeBaseUrl {
    final configured = _envBaseUrl.isEmpty
        ? (kDebugMode ? stagingUrl : productionUrl)
        : _envBaseUrl;
    if (_iosShouldUseProduction(configured)) {
      return productionUrl;
    }
    return configured;
  }

  /// Active API base — runtime Debug override when set, else compile-time.
  static String get baseUrl {
    final runtime = _runtimeBaseUrl?.trim();
    if (runtime != null && runtime.isNotEmpty) {
      if (_iosShouldUseProduction(runtime)) {
        return productionUrl;
      }
      return runtime;
    }
    return compileTimeBaseUrl;
  }

  /// Short label for Settings debug: `stg` / `prod` / `local` / `custom`.
  static String get environmentLabel {
    final url = baseUrl.toLowerCase();
    if (url.contains('staging')) return 'stg';
    if (url.contains('production') || url == productionUrl.toLowerCase()) {
      return 'prod';
    }
    if (url.contains('localhost') ||
        url.contains('127.0.0.1') ||
        url.contains('10.0.2.2')) {
      return 'local';
    }
    return 'custom';
  }

  static bool _iosShouldUseProduction(String url) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return false;
    }
    final lower = url.toLowerCase();
    return lower.contains('localhost') || lower.contains('127.0.0.1');
  }

  static const useMock = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: false,
  );

  static const connectTimeoutMs = 30000;
  static const receiveTimeoutMs = 120000;

  /// Turn exchange waits on Gemini — cap below global receive timeout.
  static const turnExchangeTimeoutMs = 45000;
  static const whisperTimeoutMs = 60000;

  /// Streaming Cloud TTS (gRPC). 15s was killing long lines on slow networks.
  static const cloudTtsGrpcTimeoutMs = 60000;
}
