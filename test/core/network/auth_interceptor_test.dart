import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pnestaffapp/core/network/interceptors/auth_interceptor.dart';
import 'package:pnestaffapp/core/network/session_expired_notifier.dart';
import 'package:pnestaffapp/core/storage/token_storage.dart';
import 'package:pnestaffapp/core/tenant/tenant_endpoints.dart';
import 'package:pnestaffapp/core/utils/app_logger.dart';

class _MockTokenStorage extends Mock implements TokenStorage {}

class _MockTenantEndpoints extends Mock implements TenantEndpoints {}

class _MockLogger extends Mock implements AppLogger {}

/// Drives the interceptor's 401 → refresh → replay path against a real local
/// server (its refresh client is internal, so it can't be stubbed directly).
void main() {
  late HttpServer server;
  late _MockTokenStorage tokens;
  late SessionExpiredNotifier sessionExpired;
  late Dio dio;
  late int sessionEndedCount;

  // Per-test behaviour of the fake auth server.
  late int refreshStatus;
  late int replayStatus;

  setUp(() async {
    refreshStatus = 200;
    replayStatus = 200;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final auth = request.headers.value('authorization');
        final res = request.response..headers.contentType = ContentType.json;
        if (request.uri.path.endsWith('/auth/refresh-token')) {
          res
            ..statusCode = refreshStatus
            ..write(
              jsonEncode({
                'data': {'token': 'new'},
              }),
            );
        } else if (auth != 'Bearer new') {
          res
            ..statusCode = 401
            ..write(jsonEncode({'message': 'Unauthenticated.'}));
        } else {
          res
            ..statusCode = replayStatus
            ..write(jsonEncode({'ok': true}));
        }
        await res.close();
      });

    final baseUrl = Uri.parse('http://127.0.0.1:${server.port}/api/v1');
    final endpoints = _MockTenantEndpoints();
    when(() => endpoints.authBaseUrl).thenReturn(baseUrl);
    when(
      () => endpoints.onDomainChanged,
    ).thenAnswer((_) => const Stream.empty());

    tokens = _MockTokenStorage();
    when(tokens.readAccessToken).thenAnswer((_) async => 'old');
    when(
      () => tokens.saveTokens(accessToken: any(named: 'accessToken')),
    ).thenAnswer((_) async {});
    when(tokens.clear).thenAnswer((_) async {});

    sessionEndedCount = 0;
    sessionExpired = SessionExpiredNotifier();
    sessionExpired.onUnauthorized.listen((_) => sessionEndedCount++);

    dio = Dio(BaseOptions(baseUrl: baseUrl.toString()))
      ..interceptors.add(
        AuthInterceptor(tokens, sessionExpired, endpoints, _MockLogger()),
      );
  });

  tearDown(() async {
    await server.close(force: true);
    sessionExpired.dispose();
  });

  Future<DioException> failingGet() async {
    try {
      await dio.get<dynamic>('/data');
    } on DioException catch (e) {
      // Let the broadcast notifier deliver before asserting on it.
      await Future<void>.delayed(Duration.zero);
      return e;
    }
    fail('expected the request to fail');
  }

  test('refresh succeeds and the replay is returned', () async {
    final response = await dio.get<dynamic>('/data');
    expect(response.statusCode, 200);
    verifyNever(tokens.clear);
  });

  for (final status in [503, 429, 500]) {
    test(
      'refresh answered $status keeps the session, surfaces $status',
      () async {
        refreshStatus = status;
        final e = await failingGet();
        expect(e.response?.statusCode, status);
        expect(e.requestOptions.path, '/data');
        verifyNever(tokens.clear);
        expect(sessionEndedCount, 0);
      },
    );
  }

  test('refresh rejected with 401 ends the session', () async {
    refreshStatus = 401;
    final e = await failingGet();
    expect(e.response?.statusCode, 401);
    verify(tokens.clear).called(1);
    expect(sessionEndedCount, 1);
  });

  test('replay rejected with 401 ends the session', () async {
    replayStatus = 401;
    final e = await failingGet();
    expect(e.response?.statusCode, 401);
    verify(tokens.clear).called(1);
    expect(sessionEndedCount, 1);
  });

  for (final status in [503, 429, 404]) {
    test('replay answered $status keeps the session', () async {
      replayStatus = status;
      final e = await failingGet();
      expect(e.response?.statusCode, status);
      verifyNever(tokens.clear);
      expect(sessionEndedCount, 0);
    });
  }
}
