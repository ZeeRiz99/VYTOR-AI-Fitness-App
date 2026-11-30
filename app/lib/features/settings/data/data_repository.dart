import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';

part 'data_repository.g.dart';

/// "Export my data" (SET-5) and "Delete my data" (SET-6), local only until
/// the server arrives in Phase 8.
class DataRepository {
  DataRepository(this._db);

  final AppDatabase _db;

  static const _serializer = ValueSerializer.defaults(
    serializeDateTimeValuesAsString: true,
  );

  /// Every live row of every table, as JSON-ready maps.
  Future<Map<String, Object?>> exportData({DateTime? now}) async {
    final tables = <String, Object?>{};
    for (final table in _db.allTables) {
      final rows = await _db.select(table).get();
      tables[table.actualTableName] = [
        for (final row in rows)
          if (row is DataClass) row.toJson(serializer: _serializer),
      ];
    }
    return {
      'app': 'VYTOR AI',
      'format': 1,
      'schemaVersion': _db.schemaVersion,
      'exportedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'note':
          'Safety-screen answers are never stored, so they are not in this '
          'file.',
      'tables': tables,
    };
  }

  /// Writes the export to a temp file and opens the share sheet.
  Future<void> shareExport() async {
    final data = await exportData();
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/vytor-export-${dateKey(DateTime.now())}.json',
    );
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'My VYTOR AI data'),
    );
  }

  /// Permanently deletes every row on this device.
  Future<void> wipeAll() => _db.transaction(() async {
    for (final table in _db.allTables) {
      await _db.delete(table).go();
    }
  });
}

@Riverpod(keepAlive: true)
DataRepository dataRepository(Ref ref) =>
    DataRepository(ref.watch(appDatabaseProvider));
