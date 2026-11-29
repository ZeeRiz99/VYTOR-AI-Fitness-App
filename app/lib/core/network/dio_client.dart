import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/retry_interceptor.dart';

part 'dio_client.g.dart';

/// Injected by the entry point (dev / prod).
@Riverpod(keepAlive: true)
Env env(Ref ref) => Env.dev();

/// HTTP client for the VYTOR backend (used from Phase 8).
///
/// The auth interceptor (access token + single-flight refresh) is added in
/// Phase 8. Until then the app runs fully offline and makes no requests.
Dio createDio(Env env) {
  final dio = Dio(
    BaseOptions(
      baseUrl: env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
    ),
  );
  dio.interceptors.add(RetryInterceptor(dio: dio));
  if (env.isDev) dio.interceptors.add(RedactedLogInterceptor());
  return dio;
}

@Riverpod(keepAlive: true)
Dio dio(Ref ref) => createDio(ref.watch(envProvider));

/// Logs method, path, status and timing only. Bodies, headers and query
/// strings are never logged: they can hold tokens or health data.
class RedactedLogInterceptor extends Interceptor {
  static const _startKey = 'log_started_at';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(response.requestOptions, response.statusCode);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(err.requestOptions, err.response?.statusCode, type: err.type.name);
    handler.next(err);
  }

  void _log(RequestOptions o, int? status, {String? type}) {
    final started = o.extra[_startKey] as DateTime?;
    final ms = started == null
        ? '?'
        : DateTime.now().difference(started).inMilliseconds.toString();
    developer.log(
      '${o.method} ${o.uri.path} → ${status ?? type ?? '-'} (${ms}ms)',
      name: 'http',
    );
  }
}
