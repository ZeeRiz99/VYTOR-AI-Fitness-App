import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/tables.dart' show StringListConverter;
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';

/// Result of one sync run, shown in the Account screen.
class SyncReport {
  const SyncReport({
    required this.pushed,
    required this.pulled,
    required this.rejected,
    required this.at,
  });

  final int pushed;
  final int pulled;

  /// Rows the server refused as invalid (kept locally, retried next time).
  final int rejected;
  final DateTime at;
}

/// Two-way sync between Drift and `/v1/sync` (last-write-wins).
///
/// Works generically on every user-owned table: rows are read with raw SQL
/// (column names are already the API's snake_case) and converted by column
/// type, so a new synced table only needs an entry in [syncedTables].
class SyncService {
  SyncService(this.db, this.api, this.store);

  final AppDatabase db;
  final ApiClient api;
  final AccountStore store;

  static const pushBatch = 500;

  /// Server table name → Drift table. Grocery checks have a composite key;
  /// the API id is `week_start|food_id`.
  List<TableInfo<Table, dynamic>> get syncedTables => [
    db.userSettings,
    db.userProfiles,
    db.fitnessGoals,
    db.fitnessPreferences,
    db.dietaryPreferences,
    db.physicalLimitations,
    db.consents,
    db.waterLogs,
    db.bodyMeasurements,
    db.workoutPlans,
    db.workoutDays,
    db.workoutExercises,
    db.workoutSessions,
    db.setLogs,
    db.personalRecords,
    db.nutritionPlans,
    db.meals,
    db.foodLogs,
    db.customFoods,
    db.groceryChecks,
  ];

  TableInfo<Table, dynamic>? _table(String name) =>
      syncedTables.where((t) => t.actualTableName == name).firstOrNull;

  bool _isGrocery(TableInfo<Table, dynamic> t) =>
      t.actualTableName == db.groceryChecks.actualTableName;

  /// Before the first sync with a different account than this phone's data
  /// came from: [keepLocal] uploads this phone's data to the new account
  /// (every row marked to send); otherwise the synced data on this phone
  /// is removed and the new account's data is downloaded.
  Future<void> prepareForNewAccount({required bool keepLocal}) async {
    await db.transaction(() async {
      for (final t in syncedTables) {
        if (keepLocal) {
          await db.customUpdate(
            "UPDATE ${t.actualTableName} SET sync_state = 'dirty'",
            updates: {t},
          );
        } else {
          await db.delete(t).go();
        }
      }
    });
    await store.setCursor('0');
  }

  /// Pull first (so another device's newer rows land), then push.
  Future<SyncReport> run() async {
    final pulled = await _pull();
    final (pushed, rejected) = await _push();
    final at = DateTime.now();
    await store.setLastSync(at);
    return SyncReport(
      pushed: pushed,
      pulled: pulled,
      rejected: rejected,
      at: at,
    );
  }

  // ── Converting rows ───────────────────────────────────────────────

  /// Raw SQL row → API JSON (UTC ISO dates, bools, JSON lists).
  Map<String, Object?> toWire(
    TableInfo<Table, dynamic> table,
    Map<String, Object?> raw,
  ) {
    final out = <String, Object?>{};
    for (final c in table.$columns) {
      final name = c.name;
      if (name == 'sync_state') continue;
      final v = raw[name];
      if (v == null) {
        out[name] = null;
        continue;
      }
      out[name] = switch (c.type) {
        DriftSqlType.dateTime => _parseDate(v).toUtc().toIso8601String(),
        DriftSqlType.bool => v == true || v == 1,
        // JSON-array columns only; enum columns are plain text.
        _
            when c is GeneratedColumnWithTypeConverter &&
                c.converter is StringListConverter =>
          jsonDecode(v as String),
        _ => v,
      };
    }
    if (_isGrocery(table)) {
      out['id'] = '${out['week_start']}|${out['food_id']}';
    }
    return out;
  }

  /// API JSON → typed SQL parameters for an upsert (marked clean).
  Map<String, Variable<Object>> fromWire(
    TableInfo<Table, dynamic> table,
    Map<String, dynamic> json,
  ) {
    final out = <String, Variable<Object>>{};
    for (final c in table.$columns) {
      final name = c.name;
      if (name == 'sync_state') {
        out[name] = const Variable<String>('clean');
        continue;
      }
      if (!json.containsKey(name)) continue;
      final v = json[name];
      out[name] = switch (v) {
        null => const Variable<Object>(null),
        _ when c.type == DriftSqlType.dateTime => Variable<DateTime>(
          _parseDate(v as Object),
        ),
        _ when c.type == DriftSqlType.bool => Variable<bool>(v as bool),
        _ when c.type == DriftSqlType.int => Variable<int>((v as num).toInt()),
        _ when c.type == DriftSqlType.double => Variable<double>(
          (v as num).toDouble(),
        ),
        List<dynamic>() => Variable<String>(jsonEncode(v)),
        _ => Variable<String>('$v'),
      };
    }
    return out;
  }

  DateTime _parseDate(Object v) => switch (v) {
    DateTime() => v,
    int() => DateTime.fromMillisecondsSinceEpoch(v * 1000, isUtc: true),
    _ => DateTime.parse('$v'),
  };

  // ── Pull ──────────────────────────────────────────────────────────

  Future<int> _pull() async {
    var cursor = await store.cursor();
    var applied = 0;
    while (true) {
      final page = await api.get('/v1/sync/pull', query: {'since': cursor});
      final changes = (page['changes'] as Map).cast<String, dynamic>();
      await db.transaction(() async {
        for (final MapEntry(key: name, value: rows) in changes.entries) {
          final table = _table(name);
          if (table == null) continue;
          for (final row in (rows as List).cast<Map<String, dynamic>>()) {
            if (await applyServerRow(table, row)) applied++;
          }
        }
      });
      cursor = page['cursor'] as String;
      await store.setCursor(cursor);
      if (page['has_more'] != true) break;
    }
    return applied;
  }

  /// Writes a server row unless the local copy is newer and unsynced.
  Future<bool> applyServerRow(
    TableInfo<Table, dynamic> table,
    Map<String, dynamic> row,
  ) async {
    final grocery = _isGrocery(table);
    final where = grocery ? 'week_start = ? AND food_id = ?' : 'id = ?';
    final args = grocery
        ? [
            Variable<String>(row['week_start'] as String),
            Variable<String>(row['food_id'] as String),
          ]
        : [Variable<String>(row['id'] as String)];
    final local = await db
        .customSelect(
          'SELECT updated_at, sync_state FROM ${table.actualTableName} '
          'WHERE $where',
          variables: args,
        )
        .getSingleOrNull();
    if (local != null && local.read<String>('sync_state') == 'dirty') {
      final localAt = _parseDate(local.data['updated_at'] as Object);
      final serverAt = _parseDate(row['updated_at'] as Object);
      if (localAt.isAfter(serverAt)) return false; // ours wins; push later
    }
    // Plain SQL upsert: generic over every table (the typed insert API
    // needs the concrete row class).
    final values = fromWire(table, row);
    final cols = values.keys.toList();
    final conflict = grocery ? 'week_start, food_id' : 'id';
    await db.customUpdate(
      'INSERT INTO ${table.actualTableName} (${cols.join(', ')}) '
      'VALUES (${List.filled(cols.length, '?').join(', ')}) '
      'ON CONFLICT($conflict) DO UPDATE SET '
      '${cols.map((c) => '$c = excluded.$c').join(', ')}',
      variables: [for (final c in cols) values[c]!],
      updates: {table},
    );
    return true;
  }

  // ── Push ──────────────────────────────────────────────────────────

  Future<(int, int)> _push() async {
    var accepted = 0;
    var rejected = 0;
    for (final table in syncedTables) {
      final rows = await db
          .customSelect(
            "SELECT * FROM ${table.actualTableName} WHERE sync_state = 'dirty'",
            readsFrom: {table},
          )
          .get();
      for (var i = 0; i < rows.length; i += pushBatch) {
        final batch = rows.skip(i).take(pushBatch).toList();
        final wire = [for (final r in batch) toWire(table, r.data)];
        final sentAt = {
          for (final r in batch) _key(table, r.data): r.data['updated_at'],
        };
        final res = await api.post('/v1/sync/push', {
          'changes': {table.actualTableName: wire},
        });
        await db.transaction(() async {
          for (final a
              in (res['accepted'] as List).cast<Map<String, dynamic>>()) {
            accepted++;
            await _markClean(table, a['id'] as String, sentAt[a['id']]);
          }
          for (final r
              in (res['rejected'] as List).cast<Map<String, dynamic>>()) {
            if (r['reason'] == 'stale' && r['server_row'] is Map) {
              // The server copy is newer: take it.
              await applyServerRow(
                table,
                (r['server_row'] as Map).cast<String, dynamic>(),
              );
            } else {
              rejected++;
            }
          }
        });
      }
    }
    return (accepted, rejected);
  }

  String _key(TableInfo<Table, dynamic> table, Map<String, Object?> raw) =>
      _isGrocery(table)
      ? '${raw['week_start']}|${raw['food_id']}'
      : '${raw['id']}';

  /// Only if the row wasn't edited again while the push was in flight.
  Future<void> _markClean(
    TableInfo<Table, dynamic> table,
    String id,
    Object? sentUpdatedAt,
  ) async {
    final grocery = _isGrocery(table);
    final parts = id.split('|');
    await db.customUpdate(
      "UPDATE ${table.actualTableName} SET sync_state = 'clean' "
      'WHERE ${grocery ? 'week_start = ? AND food_id = ?' : 'id = ?'} '
      'AND updated_at = ?',
      variables: [
        if (grocery) ...[
          Variable<String>(parts[0]),
          Variable<String>(parts[1]),
        ] else
          Variable<String>(id),
        Variable<Object>(sentUpdatedAt),
      ],
      updates: {table},
    );
  }
}
