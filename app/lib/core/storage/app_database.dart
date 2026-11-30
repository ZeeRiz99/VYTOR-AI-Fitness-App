import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:vytor_ai/core/storage/tables.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

part 'app_database.g.dart';

/// On-device source of truth (offline-first). The UI reads from Drift
/// streams; the network only ever syncs into it (Phase 8).
@DriftDatabase(
  tables: [
    UserSettings,
    UserProfiles,
    FitnessGoals,
    FitnessPreferences,
    DietaryPreferences,
    PhysicalLimitations,
    Consents,
    WaterLogs,
    BodyMeasurements,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'vytor'));

  /// History:
  /// 1. `user_settings` (Phase 3).
  /// 2. Profile, goals, preferences, limitations, consents (Phase 4).
  /// 3. Water and weight logs (Phase 5).
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(userProfiles);
        await m.createTable(fitnessGoals);
        await m.createTable(fitnessPreferences);
        await m.createTable(dietaryPreferences);
        await m.createTable(physicalLimitations);
        await m.createTable(consents);
      }
      if (from < 3) {
        await m.createTable(waterLogs);
        await m.createTable(bodyMeasurements);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
