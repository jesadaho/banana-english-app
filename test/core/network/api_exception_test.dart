import 'package:banana_english/core/network/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _dio({
  Object? data,
  Object? nestedError,
  String message = 'AUTH_SESSION_REPLACED',
  int status = 401,
}) {
  return DioException(
    requestOptions: RequestOptions(path: '/users/me/auth'),
    response: Response<dynamic>(
      requestOptions: RequestOptions(path: '/users/me/auth'),
      statusCode: status,
      data: data,
    ),
    type: DioExceptionType.badResponse,
    error: nestedError,
    message: message,
  );
}

void main() {
  group('AUTH_SESSION_REPLACED', () {
    test('maps Nest 401 body to a friendly Thai message', () {
      final error = ApiException.fromDio(
        _dio(
          data: {
            'statusCode': 401,
            'message': 'AUTH_SESSION_REPLACED',
            'error': 'Unauthorized',
          },
        ),
      );
      expect(error.message, authSessionReplacedMessage);
      expect(isAuthSessionReplacedError(error), isTrue);
    });

    test('detects the raw DioException the account screen used to dump', () {
      final error = _dio(data: 'AUTH_SESSION_REPLACED');
      expect(isAuthSessionReplacedError(error), isTrue);
      expect(userFacingNetworkMessage(error), authSessionReplacedMessage);
      expect(looksLikeTechnicalErrorText(error.toString()), isTrue);
    });

    test('does not dump DioException to the user', () {
      final wrapped = _dio(
        data: {
          'statusCode': 401,
          'message': 'AUTH_SESSION_REPLACED',
        },
        nestedError: ApiException(authSessionReplacedMessage, statusCode: 401),
        message: authSessionReplacedMessage,
      );
      expect(userFacingNetworkMessage(wrapped), authSessionReplacedMessage);
      expect(
        userFacingNetworkMessage(wrapped).toLowerCase(),
        isNot(contains('dioexception')),
      );
    });
  });
}
