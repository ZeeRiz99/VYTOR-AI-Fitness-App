import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/network/retry_interceptor.dart';

/// Returns the queued status codes in order, then 200.
class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this.statuses);

  final List<int> statuses;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final status = calls < statuses.length ? statuses[calls] : 200;
    calls++;
    return ResponseBody.fromString(
      jsonEncode({'ok': status == 200}),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late List<Duration> sleeps;

  (Dio, _QueueAdapter) build(List<int> statuses) {
    final dio = Dio(BaseOptions(baseUrl: 'https://test.local'));
    final adapter = _QueueAdapter(statuses);
    dio
      ..httpClientAdapter = adapter
      ..interceptors.add(
        RetryInterceptor(dio: dio, sleep: (d) async => sleeps.add(d)),
      );
    return (dio, adapter);
  }

  setUp(() => sleeps = []);

  test('GET retries 5xx and succeeds', () async {
    final (dio, adapter) = build([503, 502]);
    final res = await dio.get<dynamic>('/health');
    expect(res.statusCode, 200);
    expect(adapter.calls, 3);
    expect(sleeps, hasLength(2));
  });

  test('backoff grows exponentially (0.5 s → 1 s) with ≤ 25% jitter', () async {
    final (dio, _) = build([500, 500]);
    await dio.get<dynamic>('/x');
    expect(sleeps[0].inMilliseconds, inInclusiveRange(500, 625));
    expect(sleeps[1].inMilliseconds, inInclusiveRange(1000, 1250));
  });

  test('gives up after 3 retries', () async {
    final (dio, adapter) = build([500, 500, 500, 500, 500]);
    await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
    expect(adapter.calls, 4, reason: '1 attempt + 3 retries');
  });

  test('POST is never retried (not idempotent)', () async {
    final (dio, adapter) = build([503]);
    await expectLater(dio.post<dynamic>('/x'), throwsA(isA<DioException>()));
    expect(adapter.calls, 1);
  });

  test('4xx client errors are not retried, 429 is', () async {
    final (dio, adapter) = build([404]);
    await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
    expect(adapter.calls, 1);

    final (dio2, adapter2) = build([429]);
    final res = await dio2.get<dynamic>('/x');
    expect(res.statusCode, 200);
    expect(adapter2.calls, 2);
  });
}
