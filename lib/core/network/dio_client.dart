import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../analytics/analytics_events.dart';
import '../analytics/analytics_service.dart';
import '../config/api_config.dart';
import 'api_exception.dart';

const anonymousUserIdHeader = 'X-Anonymous-User-Id';
const authSessionIdHeader = 'X-Auth-Session-Id';
const appPlatformHeader = 'X-App-Platform';
const appVersionHeader = 'X-App-Version';

/// Platform name for [appPlatformHeader]: ios / android / web / other.
String get appPlatformName {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    TargetPlatform.android => 'android',
    _ => 'other',
  };
}

Future<String?>? _appVersionFuture;

Future<String?> _appVersion() => _appVersionFuture ??= PackageInfo.fromPlatform()
    .then<String?>((info) => '${info.version}+${info.buildNumber}')
    .catchError((Object _) => null);

typedef IdTokenProvider = Future<String?> Function();

Dio createDioClient({
  String? baseUrl,
  String? anonymousUserId,
  String Function()? resolveAnonymousUserId,
  String? Function()? resolveAuthSessionId,
  void Function()? onAuthSessionReplaced,
  AnalyticsService? analytics,
  bool chatDebug = false,
  IdTokenProvider? idTokenProvider,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? ApiConfig.baseUrl,
      connectTimeout: const Duration(milliseconds: ApiConfig.connectTimeoutMs),
      receiveTimeout: const Duration(milliseconds: ApiConfig.receiveTimeoutMs),
      headers: {
        'Accept': 'application/json',
        if (anonymousUserId != null) anonymousUserIdHeader: anonymousUserId,
        if (chatDebug) chatDebugHeader: '1',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        options.headers[chatDebugHeader] = chatDebug ? '1' : '0';
        options.headers[appPlatformHeader] = appPlatformName;
        final version = await _appVersion();
        if (version != null) options.headers[appVersionHeader] = version;
        final resolvedId = resolveAnonymousUserId?.call() ?? anonymousUserId;
        if (resolvedId != null && resolvedId.isNotEmpty) {
          options.headers[anonymousUserIdHeader] = resolvedId;
        } else {
          options.headers.remove(anonymousUserIdHeader);
        }
        final sessionId = resolveAuthSessionId?.call()?.trim();
        if (sessionId != null && sessionId.isNotEmpty) {
          options.headers[authSessionIdHeader] = sessionId;
        } else {
          options.headers.remove(authSessionIdHeader);
        }
        if (idTokenProvider != null) {
          try {
            final token = await idTokenProvider();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            } else {
              options.headers.remove('Authorization');
            }
          } catch (_) {
            options.headers.remove('Authorization');
          }
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        // Soft retry for warm/bootstrap GETs during deploy blips only.
        if (_shouldRetryIdempotentGet(error)) {
          final opts = error.requestOptions;
          final attempt = (opts.extra[_retryExtraKey] as int?) ?? 0;
          if (attempt < _maxIdempotentGetRetries) {
            opts.extra[_retryExtraKey] = attempt + 1;
            await Future<void>.delayed(
              Duration(milliseconds: 250 * (attempt + 1)),
            );
            try {
              final response = await dio.fetch(opts);
              return handler.resolve(response);
            } catch (_) {
              // Fall through to normal error mapping.
            }
          }
        }
        final apiError = ApiException.fromDio(error);
        if (apiError.statusCode == 401 &&
            isAuthSessionReplacedError(apiError)) {
          onAuthSessionReplaced?.call();
        }
        // A missing Year Recap card is a normal empty result, including the
        // current API's 404. Do not count that as an API failure.
        final missingYearRecap = apiError.statusCode == 404 &&
            error.requestOptions.path.contains('year-recap');
        if (analytics != null && !missingYearRecap) {
          unawaited(
            analytics.log(AnalyticsEvents.apiError, {
              AnalyticsParams.statusCode: apiError.statusCode,
              AnalyticsParams.path: _analyticsPath(error.requestOptions.path),
              AnalyticsParams.method: error.requestOptions.method.toUpperCase(),
              AnalyticsParams.errorType: error.type.name,
              AnalyticsParams.message: apiError.message,
            }),
          );
        }
        handler.reject(
          DioException(
            requestOptions: error.requestOptions,
            response: error.response,
            type: error.type,
            error: apiError,
            message: apiError.message,
          ),
        );
      },
    ),
  );

  return dio;
}

const _retryExtraKey = 'be_idempotent_get_retry';
const _maxIdempotentGetRetries = 2;

bool _shouldRetryIdempotentGet(DioException error) {
  final method = error.requestOptions.method.toUpperCase();
  if (method != 'GET') return false;
  final status = error.response?.statusCode;
  if (status == 502 || status == 503 || status == 504) return true;
  return switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError =>
      true,
    _ => false,
  };
}

/// Firebase Analytics string params are capped at 100 chars.
String _analyticsPath(String path) {
  final cleaned = path.split('?').first;
  if (cleaned.length <= 100) return cleaned;
  return cleaned.substring(0, 100);
}
