import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';

/// Scripted server: handlers by path; counts calls.
class ScriptedServer implements HttpClientAdapter {
  ScriptedServer(this.handle);

  final FutureOr<(int, Object)> Function(RequestOptions o) handle;
  final calls = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${o.method} ${o.path} ${o.headers['Authorization'] ?? '-'}');
    final (status, body) = await handle(o);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(ApiClient, AccountStore, ScriptedServer)> client(
  FutureOr<(int, Object)> Function(RequestOptions o) handle,
) async {
  final store = AccountStore(MemoryKeyValueStore());
  await store.saveSession(
    const AccountSession(
      email: 'a@b.co',
      accessToken: 'old',
      refreshToken: 'r1',
    ),
  );
  final server = ScriptedServer(handle);
  final dio = Dio(BaseOptions(baseUrl: 'http://api.test'))
    ..httpClientAdapter = server;
  return (
    ApiClient(baseUrl: 'http://api.test', store: store, dio: dio),
    store,
    server,
  );
}

void main() {
  test(
    'expired token: concurrent requests share ONE refresh, then retry',
    () async {
      var refreshes = 0;
      final (api, store, server) = await client((o) async {
        if (o.path == '/v1/auth/refresh') {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 30));
          return (200, {'access_token': 'new', 'refresh_token': 'r2'});
        }
        final auth = o.headers['Authorization'];
        return auth == 'Bearer new'
            ? (200, {'ok': o.path})
            : (
                401,
                {
                  'error': {'code': 'unauthorized', 'message': 'expired'},
                },
              );
      });

      final results = await Future.wait([
        api.get('/v1/users/me'),
        api.get('/v1/sync/pull'),
        api.get('/v1/content/version'),
      ]);
      expect(results.map((r) => r['ok']), [
        '/v1/users/me',
        '/v1/sync/pull',
        '/v1/content/version',
      ]);
      expect(refreshes, 1, reason: 'single flight');
      final s = await store.session();
      expect(
        (s!.accessToken, s.refreshToken),
        ('new', 'r2'),
        reason: 'rotated tokens saved',
      );
      expect(server.calls.where((c) => c.contains('Bearer new')), hasLength(3));
    },
  );

  test('refresh refused: session cleared, caller gets an auth error', () async {
    final (api, store, _) = await client(
      (o) => (
        401,
        {
          'error': {'code': 'unauthorized', 'message': 'no'},
        },
      ),
    );
    await expectLater(
      api.get('/v1/users/me'),
      throwsA(isA<ApiException>().having((e) => e.isAuth, 'isAuth', isTrue)),
    );
    expect(await store.session(), isNull, reason: 'signed out locally');
  });

  test('server error body is mapped to its code and message', () async {
    final (api, _, _) = await client(
      (o) => (
        413,
        {
          'error': {'code': 'payload_too_large', 'message': 'Too many rows'},
        },
      ),
    );
    await expectLater(
      api.post('/v1/sync/push', {'changes': <String, Object>{}}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'payload_too_large')
            .having((e) => e.message, 'message', 'Too many rows'),
      ),
    );
  });

  test('POST is not retried on a 5xx (not idempotent)', () async {
    final (api, _, server) = await client(
      (o) => (
        503,
        {
          'error': {'code': 'unavailable', 'message': 'down'},
        },
      ),
    );
    await expectLater(
      api.post('/v1/ai/chat', {'message': 'hi'}),
      throwsA(isA<ApiException>()),
    );
    expect(server.calls.where((c) => c.startsWith('POST')), hasLength(1));
  });

  test('no connection: friendly offline error, nothing stored', () {
    final e = ApiException.from(
      DioException(
        requestOptions: RequestOptions(path: '/v1/users/me'),
        type: DioExceptionType.connectionError,
      ),
    );
    expect(e.code, 'offline');
    expect(e.message, contains("Can't reach the server"));
  });
}
