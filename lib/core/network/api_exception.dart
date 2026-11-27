import 'package:dio/dio.dart';

const chatDebugHeader = 'X-Chat-Debug';
const authSessionReplacedCode = 'AUTH_SESSION_REPLACED';
const authSessionReplacedMessage = 'บัญชีนี้เข้าสู่ระบบที่เครื่องอื่นแล้ว';

bool isAuthSessionReplacedError(Object? error) {
  if (error == null) return false;
  if (error is ApiException) {
    return error.message.contains('เครื่องอื่น') ||
        error.message.toLowerCase().contains('another device') ||
        (error.debugDetail ?? '')
            .toLowerCase()
            .contains(authSessionReplacedCode.toLowerCase());
  }
  return _errorBlob(error).contains(authSessionReplacedCode.toLowerCase()) ||
      _errorBlob(error).contains('เครื่องอื่น');
}

/// User-facing network/auth text. Never dump DioException / status codes.
String userFacingNetworkMessage(Object error) {
  if (error is ApiException) return error.message;
  if (error is DioException) {
    if (error.error is ApiException) {
      return (error.error! as ApiException).message;
    }
    return ApiException.fromDio(error).message;
  }
  final blob = error.toString();
  if (looksLikeTechnicalErrorText(blob)) {
    return 'เกิดข้อผิดพลาด ลองใหม่อีกครั้งนะ';
  }
  return blob;
}

bool looksLikeTechnicalErrorText(String raw) {
  final text = raw.toLowerCase();
  return text.contains('dioexception') ||
      text.contains('socketexception') ||
      text.contains('httpexception') ||
      text.contains('auth_session_replaced') ||
      text.contains('bad response') ||
      text.contains('instance of') ||
      text.contains('statuscode') ||
      text.contains('status code') ||
      text.contains('googlesigninexception') ||
      text.contains('firebaseauthexception') ||
      text.contains('firebase_auth') ||
      text.contains('sign-in failed (') ||
      text.contains('firebase auth failed') ||
      text.contains('account reauth failed') ||
      text.contains('google sign-in failed') ||
      RegExp(r'\bunknown\b').hasMatch(text);
}

String _errorBlob(Object error) {
  if (error is DioException) {
    return '${error.message} ${error.error} ${error.response?.data}'
        .toLowerCase();
  }
  return error.toString().toLowerCase();
}

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.debugDetail});

  final String message;
  final int? statusCode;
  final String? debugDetail;

  String get displayMessage {
    final detail = debugDetail?.trim();
    if (detail == null || detail.isEmpty) return message;
    return '$message\n\n$detail';
  }

  factory ApiException.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;
    final detail = _extractDetail(data);
    final debugDetail = _extractDebug(data);
    final text = detail?.toLowerCase() ?? '';
    final path = error.requestOptions.path.toLowerCase();

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return ApiException(
        'เชื่อมต่อ server ช้าเกินไป ลองใหม่อีกครั้ง',
        statusCode: status,
        debugDetail: debugDetail,
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      return ApiException(
        'เชื่อมต่อ server ไม่ได้ ตรวจสอบว่า API รันอยู่ที่ ${error.requestOptions.baseUrl}',
        statusCode: status,
        debugDetail: debugDetail,
      );
    }

    if (_isGeminiTtsQuotaError(path, status, text)) {
      return ApiException(
        'Gemini TTS quota หมด — เปิด billing ที่ Google AI Studio หรือเช็ค GEMINI_API_KEY บน Railway',
        statusCode: status,
        debugDetail: debugDetail,
      );
    }

    if (_isGeminiApiQuotaError(path, status, text)) {
      return ApiException(
        'Gemini API quota หมด — เปิด billing ที่ Google AI Studio หรือเช็ค GEMINI_API_KEY บน Railway',
        statusCode: status,
        debugDetail: debugDetail,
      );
    }

    if (_isAiHighDemandError(status, text)) {
      return ApiException(
        'กำลังใช้งานหนาแน่น — We are experiencing high demand. '
        'ลองใหม่อีกครั้งในสักครู่นะ',
        statusCode: status,
        debugDetail: debugDetail,
      );
    }

    if (_isAuthSessionReplaced(
      detail: detail,
      data: data,
      message: error.message,
      nestedError: error.error,
    )) {
      return ApiException(
        authSessionReplacedMessage,
        statusCode: status,
        debugDetail: debugDetail,
      );
    }

    if (detail != null) {
      return ApiException(detail, statusCode: status, debugDetail: debugDetail);
    }

    return ApiException(
      'เกิดข้อผิดพลาด (${status ?? 'unknown'})',
      statusCode: status,
      debugDetail: debugDetail,
    );
  }

  static bool _isAuthSessionReplaced({
    String? detail,
    Object? data,
    String? message,
    Object? nestedError,
  }) {
    final blob =
        '${detail ?? ''} ${data ?? ''} ${message ?? ''} ${nestedError ?? ''}'
            .toLowerCase();
    return blob.contains(authSessionReplacedCode.toLowerCase());
  }

  static String? _extractDetail(dynamic data) {
    if (data is Map) {
      final message = data['message'];
      if (message is Map) {
        final nested = message['message'];
        if (nested != null) return nested.toString();
      }
      if (message is List && message.isNotEmpty) {
        return message.first.toString();
      }
      final detail = data['detail'] ?? message;
      if (detail != null) {
        return detail.toString();
      }
    }
    if (data is String && data.trim().isNotEmpty) return data.trim();
    return null;
  }

  static String? _extractDebug(dynamic data) {
    if (data is Map) {
      final message = data['message'];
      if (message is Map && message['debug'] != null) {
        return message['debug'].toString();
      }
      if (data['debug'] != null) {
        return data['debug'].toString();
      }
    }
    return null;
  }

  static bool _isGeminiTtsQuotaError(String path, int? status, String text) {
    if (!path.contains('/tts/') && !text.contains('gemini tts')) {
      return false;
    }

    return status == 429 ||
        text.contains('quota') ||
        text.contains('too_many_requests');
  }

  static bool _isGeminiApiQuotaError(String path, int? status, String text) {
    if (path.contains('/tts/')) {
      return false;
    }

    return status == 429 ||
        text.contains('resource_exhausted') ||
        text.contains('quota') ||
        text.contains('exceeded your current quota');
  }

  static bool _isAiHighDemandError(int? status, String text) {
    if (status == 502 || status == 503 || status == 504) {
      return text.contains('high demand') ||
          text.contains('timeout') ||
          text.contains('unavailable') ||
          text.contains('invalid json') ||
          text.contains('กำลังใช้งานหนาแน่น') ||
          text.contains('experiencing high demand') ||
          text.contains('ai service error') ||
          text.contains('gemini');
    }

    return text.contains('high demand') ||
        text.contains('invalid json after retries') ||
        text.contains('timeout after') ||
        text.contains('กำลังใช้งานหนาแน่น') ||
        text.contains('experiencing high demand');
  }

  @override
  String toString() => message;
}
