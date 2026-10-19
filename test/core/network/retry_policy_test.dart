import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pnestaffapp/core/network/retry_policy.dart';

DioException _response(
  String method,
  int status, {
  Map<String, List<String>> headers = const {},
}) {
  final options = RequestOptions(path: '/x', method: method);
  return DioException.badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      headers: Headers.fromMap(headers),
    ),
  );
}

DioException _transport(String method, DioExceptionType type) => DioException(
  requestOptions: RequestOptions(path: '/x', method: method),
  type: type,
);

void main() {
  const idempotent = ['GET', 'HEAD', 'get'];
  const writes = ['POST', 'PUT', 'PATCH', 'DELETE'];
  const retryableStatuses = [502, 503, 504];
  const nonRetryableStatuses = [400, 401, 403, 404, 408, 422, 429, 500];
  const retryableTransport = [
    DioExceptionType.connectionError,
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
  ];
  const nonRetryableTransport = [
    DioExceptionType.cancel,
    DioExceptionType.badCertificate,
    DioExceptionType.transformTimeout,
    DioExceptionType.unknown,
  ];

  group('idempotent methods', () {
    for (final method in idempotent) {
      for (final status in retryableStatuses) {
        test('$method $status is retried', () {
          expect(shouldRetryRequest(_response(method, status), 1), isTrue);
        });
      }
      for (final status in nonRetryableStatuses) {
        test('$method $status is not retried', () {
          expect(shouldRetryRequest(_response(method, status), 1), isFalse);
        });
      }
      for (final type in retryableTransport) {
        test('$method ${type.name} is retried', () {
          expect(shouldRetryRequest(_transport(method, type), 1), isTrue);
        });
      }
      for (final type in nonRetryableTransport) {
        test('$method ${type.name} is not retried', () {
          expect(shouldRetryRequest(_transport(method, type), 1), isFalse);
        });
      }
    }
  });

  group('writes are never retried', () {
    for (final method in writes) {
      for (final status in [...retryableStatuses, ...nonRetryableStatuses]) {
        test('$method $status', () {
          expect(shouldRetryRequest(_response(method, status), 1), isFalse);
        });
      }
      for (final type in retryableTransport) {
        test('$method ${type.name}', () {
          expect(shouldRetryRequest(_transport(method, type), 1), isFalse);
        });
      }
    }
  });

  group('503 Retry-After', () {
    bool retries(String retryAfter) => shouldRetryRequest(
      _response(
        'GET',
        503,
        headers: {
          'retry-after': [retryAfter],
        },
      ),
      1,
    );

    test('short wait is retried inline', () {
      expect(retries('1'), isTrue);
      expect(retries('${maxInlineRetryAfter.inSeconds}'), isTrue);
    });

    test('longer wait is left to the caller', () {
      expect(retries('${maxInlineRetryAfter.inSeconds + 1}'), isFalse);
      expect(retries('60'), isFalse);
    });

    test('HTTP-date or garbage is treated as a long wait', () {
      expect(retries('Wed, 21 Oct 2026 07:28:00 GMT'), isFalse);
      expect(retries('soon'), isFalse);
    });

    test('429 is not retried even with a short Retry-After', () {
      final error = _response(
        'GET',
        429,
        headers: {
          'retry-after': ['1'],
        },
      );
      expect(shouldRetryRequest(error, 1), isFalse);
    });
  });
}
