import 'dart:math';

import 'package:dio/dio.dart';

/// Retries idempotent requests on network failures, timeouts and 5xx/429,
/// with exponential backoff + jitter (docs/ARCHITECTURE.md §1.5).
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    this.maxRetries = 3,
    this.baseDelay = const Duration(milliseconds: 500),
    Random? random,
    Future<void> Function(Duration)? sleep,
  }) : _random = random ?? Random(),
       _sleep = sleep ?? Future<void>.delayed;

  final Dio dio;
  final int maxRetries;
  final Duration baseDelay;
  final Random _random;
  final Future<void> Function(Duration) _sleep;

  static const _attemptKey = 'retry_attempt';
  static const _idempotent = {'GET', 'HEAD', 'PUT', 'DELETE', 'OPTIONS'};

  static bool isRetryable(DioException e) {
    if (!_idempotent.contains(e.requestOptions.method.toUpperCase())) {
      return false;
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        return code == 429 || code >= 500;
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.unknown:
        return false;
    }
  }

  /// 0.5 s, 1 s, 2 s … plus up to 25% random jitter.
  Duration delayFor(int attempt) {
    final ms = baseDelay.inMilliseconds * pow(2, attempt - 1);
    final jitter = _random.nextDouble() * 0.25 * ms;
    return Duration(milliseconds: (ms + jitter).round());
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[_attemptKey] as int? ?? 0) + 1;
    if (attempt > maxRetries || !isRetryable(err)) {
      handler.next(err);
      return;
    }
    await _sleep(delayFor(attempt));
    options.extra[_attemptKey] = attempt;
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
