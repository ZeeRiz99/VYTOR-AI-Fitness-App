import 'dart:async';

import 'package:dio/dio.dart';
import 'package:vytor_ai/core/network/retry_interceptor.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';

/// A server error in the API's `{error: {code, message}}` shape, or a
/// network problem (code `offline`).
class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.status});

  final String code;
  final String message;
  final int? status;

  bool get isAuth => status == 401;

  @override
  String toString() => 'ApiException($code, $status)';

  // A factory reads oddly here: it maps any error, not builds from fields.
  // ignore: prefer_constructors_over_static_methods
  static ApiException from(Object e) {
    if (e is ApiException) return e;
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['error'] is Map) {
        final err = data['error'] as Map;
        return ApiException(
          '${err['code']}',
          '${err['message']}',
          status: e.response?.statusCode,
        );
      }
      if (e.response == null) {
        return const ApiException(
          'offline',
          "Can't reach the server. Check your connection and try again.",
        );
      }
      return ApiException(
        'http_${e.response?.statusCode}',
        'The server answered with an error (${e.response?.statusCode}).',
        status: e.response?.statusCode,
      );
    }
    return const ApiException('unknown', 'Something went wrong.');
  }
}

typedef TokenPair = ({String access, String refresh});

/// Talks to the VYTOR API. Adds the access token to each request and, on a
/// 401, refreshes once (single flight) and retries.
class ApiClient {
  ApiClient({required String baseUrl, required this.store, Dio? dio})
    : dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 30),
              sendTimeout: const Duration(seconds: 30),
              contentType: Headers.jsonContentType,
            ),
          ) {
    this.dio.interceptors
      ..add(RetryInterceptor(dio: this.dio))
      ..add(_AuthInterceptor(this));
  }

  final Dio dio;
  final AccountStore store;
  Future<TokenPair?>? _refreshing;

  /// Signs up or in. Returns the session (also saved).
  Future<AccountSession> authenticate(
    String email,
    String password, {
    required bool create,
  }) async {
    try {
      final r = await dio.post<Map<String, dynamic>>(
        create ? '/v1/auth/register' : '/v1/auth/login',
        data: {'email': email.trim(), 'password': password},
        options: Options(extra: {'noAuth': true}),
      );
      final body = r.data!;
      final session = AccountSession(
        email: email.trim().toLowerCase(),
        accessToken: body['access_token'] as String,
        refreshToken: body['refresh_token'] as String,
      );
      await store.saveSession(session);
      return session;
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<void> logout() async {
    final s = await store.session();
    if (s == null) return;
    try {
      await dio.post<void>(
        '/v1/auth/logout',
        data: {'refresh_token': s.refreshToken},
        options: Options(extra: {'noAuth': true}),
      );
    } on Object {
      // Signing out locally must work offline too.
    }
  }

  Future<void> deleteAccount() async {
    try {
      await dio.delete<void>('/v1/users/me');
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<Map<String, dynamic>> post(String path, Object body) async {
    try {
      final r = await dio.post<Map<String, dynamic>>(path, data: body);
      return r.data!;
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final r = await dio.get<Map<String, dynamic>>(
        path,
        queryParameters: query,
      );
      return r.data!;
    } on Object catch (e) {
      throw ApiException.from(e);
    }
  }

  /// One refresh at a time; concurrent 401s share it.
  Future<TokenPair?> refreshTokens() {
    return _refreshing ??= () async {
      try {
        final s = await store.session();
        if (s == null) return null;
        final r = await dio.post<Map<String, dynamic>>(
          '/v1/auth/refresh',
          data: {'refresh_token': s.refreshToken},
          options: Options(extra: {'noAuth': true}),
        );
        final access = r.data!['access_token'] as String;
        final refresh = r.data!['refresh_token'] as String;
        await store.saveTokens(access, refresh);
        return (access: access, refresh: refresh);
      } on DioException catch (e) {
        if (e.response?.statusCode == 401) await store.clear();
        return null;
      } finally {
        _refreshing = null;
      }
    }();
  }
}

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this.client);

  final ApiClient client;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['noAuth'] != true) {
      final s = await client.store.session();
      if (s != null) {
        options.headers['Authorization'] = 'Bearer ${s.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final o = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        o.extra['noAuth'] == true ||
        o.extra['retried'] == true) {
      return handler.next(err);
    }
    final tokens = await client.refreshTokens();
    if (tokens == null) return handler.next(err);
    o
      ..headers['Authorization'] = 'Bearer ${tokens.access}'
      ..extra['retried'] = true;
    try {
      handler.resolve(await client.dio.fetch<dynamic>(o));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
