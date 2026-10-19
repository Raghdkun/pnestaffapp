import 'package:dio/dio.dart';

/// Longest `Retry-After` on a 503 that is still worth retrying inline. Beyond
/// this the server is asking for real breathing room, so the error goes to
/// the caller instead of being retried behind the user's back.
const Duration maxInlineRetryAfter = Duration(seconds: 3);

/// Retry evaluator for `RetryInterceptor`, built to back off under load
/// rather than amplify it:
///  * only idempotent methods (GET/HEAD) are ever retried — a write is never
///    replayed, so a slow or failed POST can't be duplicated;
///  * 429 is never retried — the client is over its rate limit and retrying
///    only burns more of it;
///  * connection errors, timeouts and 502/503/504 are retried, except a 503
///    whose `Retry-After` exceeds [maxInlineRetryAfter] (or isn't a plain
///    number of seconds).
bool shouldRetryRequest(DioException error, int attempt) {
  final method = error.requestOptions.method.toUpperCase();
  if (method != 'GET' && method != 'HEAD') return false;

  switch (error.type) {
    case DioExceptionType.connectionError:
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return true;
    case DioExceptionType.badResponse:
      return _isRetryableResponse(error.response);
    case DioExceptionType.transformTimeout:
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.unknown:
      return false;
  }
}

bool _isRetryableResponse(Response<dynamic>? response) {
  switch (response?.statusCode) {
    case 502:
    case 504:
      return true;
    case 503:
      final retryAfter = response!.headers.value('retry-after');
      if (retryAfter == null) return true;
      final seconds = int.tryParse(retryAfter.trim());
      return seconds != null && seconds <= maxInlineRetryAfter.inSeconds;
    default:
      return false;
  }
}
