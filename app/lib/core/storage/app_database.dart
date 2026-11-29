import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:vytor_ai/core/storage/tables.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

part 'app_database.g.dart';

/// On-device source of truth (offline-first). The UI reads from Drift
/// streams; the network only ever syncs into it (Phase 8).
@DriftDatabase(tables: [UserSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'vytor'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
