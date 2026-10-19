import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pnestaffapp/core/error/error_mapper.dart';
import 'package:pnestaffapp/core/error/exceptions.dart';
import 'package:pnestaffapp/core/error/failures.dart';
import 'package:pnestaffapp/core/network/dio_error_mapper.dart';

DioException _status(int status, [Object? data]) {
  final options = RequestOptions(path: '/x');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: options,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: data,
    ),
  );
}

void main() {
  test('429 maps to a clear rate-limit server error, not auth', () {
    final e = mapDioException(_status(429, {'message': 'Too Many Attempts.'}));
    expect(e, isA<ServerException>());
    expect((e as ServerException).statusCode, 429);
    expect(e.message, 'Too many requests, please wait a moment');
    expect(mapExceptionToFailure(e), isNot(isA<AuthFailure>()));
  });

  test('503 maps to a service-busy server error, not auth', () {
    final e = mapDioException(_status(503, {'message': 'Service Unavailable'}));
    expect(e, isA<ServerException>());
    expect((e as ServerException).statusCode, 503);
    expect(e.message, 'Service busy, please try again shortly');
    expect(mapExceptionToFailure(e), isNot(isA<AuthFailure>()));
  });

  test('401 and 403 still map to UnauthorizedException', () {
    expect(mapDioException(_status(401)), isA<UnauthorizedException>());
    expect(mapDioException(_status(403)), isA<UnauthorizedException>());
  });

  test('422 still maps to ValidationException with field errors', () {
    final e = mapDioException(
      _status(422, {
        'message': 'Invalid',
        'errors': {
          'email': ['required'],
        },
      }),
    );
    expect(e, isA<ValidationException>());
    expect((e as ValidationException).errors, {
      'email': ['required'],
    });
  });

  test('other statuses keep the generic server error', () {
    final e = mapDioException(_status(500)) as ServerException;
    expect(e.statusCode, 500);
    expect(e.message, 'Server error (500)');
  });
}
