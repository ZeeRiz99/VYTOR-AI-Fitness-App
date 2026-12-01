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
    WorkoutPlans,
    WorkoutDays,
    WorkoutExercises,
    WorkoutSessions,
    SetLogs,
    PersonalRecords,
    NutritionPlans,
    Meals,
    FoodLogs,
    CustomFoods,
    GroceryChecks,
    ProgressPhotos,
    Reminders,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'vytor'));

  /// History:
  /// 1. `user_settings` (Phase 3).
  /// 2. Profile, goals, preferences, limitations, consents (Phase 4).
  /// 3. Water and weight logs (Phase 5).
  /// 4. Workout plans, sessions, set logs, personal records (Phase 6).
  /// 5. Nutrition plans, meals, food logs, custom foods, grocery (Phase 7).
  /// 6. Tape measurements on `body_measurements` (Phase 10).
  /// 7. `progress_photos`, `reminders` (device-only, Phase 10).
  @override
  int get schemaVersion => 7;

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
      if (from < 4) {
        await m.createTable(workoutPlans);
        await m.createTable(workoutDays);
        await m.createTable(workoutExercises);
        await m.createTable(workoutSessions);
        await m.createTable(setLogs);
        await m.createTable(personalRecords);
      }
      if (from < 5) {
        await m.createTable(nutritionPlans);
        await m.createTable(meals);
        await m.createTable(foodLogs);
        await m.createTable(customFoods);
        await m.createTable(groceryChecks);
      }
      // A table created above (from < 3) already has these columns.
      if (from >= 3 && from < 6) {
        await m.addColumn(bodyMeasurements, bodyMeasurements.waistCm);
        await m.addColumn(bodyMeasurements, bodyMeasurements.hipCm);
        await m.addColumn(bodyMeasurements, bodyMeasurements.chestCm);
        await m.addColumn(bodyMeasurements, bodyMeasurements.armCm);
        await m.addColumn(bodyMeasurements, bodyMeasurements.thighCm);
      }
      if (from < 7) {
        await m.createTable(progressPhotos);
        await m.createTable(reminders);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
