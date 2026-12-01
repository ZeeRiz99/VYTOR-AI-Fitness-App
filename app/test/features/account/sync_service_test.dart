import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';
import 'package:vytor_ai/features/account/data/sync_service.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';

import '../../helpers/onboarding_fixtures.dart';

/// In-process stand-in for /v1 (auth + sync, last-write-wins), so sync is
/// tested in CI without a server. The real API is covered by test/e2e.
class FakeServer implements HttpClientAdapter {
  final rows = <String, Map<String, dynamic>>{}; // "table|id" → row
  final seqOf = <String, int>{};
  int seq = 0;
  int pushes = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = o.data is Map ? o.data as Map : const <String, dynamic>{};
    Object res;
    switch (o.path) {
      case '/v1/auth/register' || '/v1/auth/login':
        res = {'access_token': 'a', 'refresh_token': 'r-long-enough'};
      case '/v1/sync/push':
        pushes++;
        final accepted = <Map<String, dynamic>>[];
        final rejected = <Map<String, dynamic>>[];
        for (final MapEntry(key: table, value: list)
            in (body['changes'] as Map).entries) {
          for (final row in (list as List).cast<Map<String, dynamic>>()) {
            final key = '$table|${row['id']}';
            final existing = rows[key];
            final incoming = DateTime.parse(row['updated_at'] as String);
            if (existing != null &&
                DateTime.parse(existing['updated_at'] as String)
                    .isAfter(incoming)) {
              rejected.add({
                'table': table,
                'id': row['id'],
                'reason': 'stale',
                'server_row': existing,
              });
              continue;
            }
            // Same shape rules as the server: snake_case, no sync_state.
            expect(
              row.keys.any((k) => k.contains(RegExp('[A-Z]'))),
              isFalse,
              reason: key,
            );
            expect(row.containsKey('sync_state'), isFalse);
            rows[key] = row;
            seqOf[key] = ++seq;
            accepted.add({
              'table': table,
              'id': row['id'],
              'updated_at': row['updated_at'],
            });
          }
        }
        res = {'accepted': accepted, 'rejected': rejected};
      case '/v1/sync/pull':
        final since = int.parse(o.queryParameters['since'] as String);
        final changes = <String, List<Map<String, dynamic>>>{};
        for (final MapEntry(:key, value: row) in rows.entries) {
          if (seqOf[key]! <= since) continue;
          changes.putIfAbsent(key.split('|').first, () => []).add(row);
        }
        res = {
          'changes': changes,
          'deleted': <String, dynamic>{},
          'cursor': '$seq',
          'has_more': false,
        };
      default:
        return ResponseBody.fromString('{}', 404);
    }
    return ResponseBody.fromString(
      jsonEncode(res),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(AppDatabase, SyncService)> device(FakeServer server) async {
  final db = AppDatabase(NativeDatabase.memory());
  final store = AccountStore(MemoryKeyValueStore());
  final dio = Dio(BaseOptions(baseUrl: 'http://fake'))
    ..httpClientAdapter = server;
  final api = ApiClient(baseUrl: 'http://fake', store: store, dio: dio);
  await api.authenticate('a@example.com', 'x' * 12, create: true);
  return (db, SyncService(db, api, store));
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('every table round-trips between two devices', () async {
    final server = FakeServer();
    final (a, syncA) = await device(server);
    addTearDown(a.close);
    await SettingsRepository(a).loadThemeSettings();
    await ProfileRepository(a).saveOnboarding(j1, deficitPct: 15);
    await TrackingRepository(a).logWeight(67.5);
    await WorkoutRepository(a).ensureCurrentPlan();
    final reportA = await syncA.run();
    expect(reportA.rejected, 0);
    expect(reportA.pushed, greaterThan(25));

    final (b, syncB) = await device(server);
    addTearDown(b.close);
    final reportB = await syncB.run();
    expect(reportB.pulled, reportA.pushed);
    final draft = (await ProfileRepository(b).loadDraft())!;
    expect(draft.weightKg, 67.5);
    expect(draft.equipment, j1.equipment, reason: 'JSON list columns');
    expect(draft.dietType, j1.dietType, reason: 'enum columns');
    expect((await b.select(b.userSettings).getSingle()).splitMode, isNotNull);
    final pulledEx = await b.select(b.workoutExercises).get();
    expect(pulledEx, isNotEmpty);
  });

  test('pushed rows are marked clean; a second sync sends nothing', () async {
    final server = FakeServer();
    final (a, sync) = await device(server);
    addTearDown(a.close);
    await TrackingRepository(a).addWater();
    final first = await sync.run();
    expect(first.pushed, 1);
    final second = await sync.run();
    expect(second.pushed, 0);
  });

  test(
    'local edits newer than the server survive a pull (last write wins)',
    () async {
      final server = FakeServer();
      final (a, syncA) = await device(server);
      final (b, syncB) = await device(server);
      addTearDown(a.close);
      addTearDown(b.close);
      await SettingsRepository(a).loadThemeSettings();
      await ProfileRepository(a).saveOnboarding(j1, deficitPct: 15);
      await syncA.run();
      await syncB.run();

      // B renames first, A renames later; both sync: the later edit wins.
      await ProfileRepository(b).setDisplayName('From B');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await ProfileRepository(a).setDisplayName('From A');
      await syncB.run();
      await syncA.run();
      await syncB.run();
      expect(
        (await ProfileRepository(a).activeProfile())!.displayName,
        'From A',
      );
      expect(
        (await ProfileRepository(b).activeProfile())!.displayName,
        'From A',
      );
    },
  );
}

/// The same phone ([db], [store]) talking to another account's server.
SyncService sameDeviceOn(AppDatabase db, AccountStore store, FakeServer s) {
  final dio = Dio(BaseOptions(baseUrl: 'http://fake'))..httpClientAdapter = s;
  return SyncService(
    db,
    ApiClient(baseUrl: 'http://fake', store: store, dio: dio),
    store,
  );
}
