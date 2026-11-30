import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/utils/id.dart';
import 'package:vytor_ai/core/utils/units.dart';

part 'settings_repository.g.dart';

/// Reads and writes the single local `user_settings` row.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<UserSettingsRow?> _row() =>
      (_db.select(_db.userSettings)
            ..where((t) => t.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

  /// Loads the saved theme settings, creating the row on first launch.
  Future<ThemeSettings> loadThemeSettings() async {
    final row = await _row();
    if (row != null) {
      return ThemeSettings(split: row.splitMode, pref: row.themeMode);
    }
    const defaults = ThemeSettings.defaults;
    await _db
        .into(_db.userSettings)
        .insert(
          UserSettingsCompanion.insert(
            id: newId(),
            splitMode: defaults.split,
            themeMode: defaults.pref,
          ),
        );
    return defaults;
  }

  /// Display units, live.
  Stream<(WeightUnit, LengthUnit)> watchUnits() =>
      (_db.select(_db.userSettings)
            ..where((t) => t.deletedAt.isNull())
            ..limit(1))
          .watchSingleOrNull()
          .map(
            (r) => (
              r?.weightUnit == 'lb' ? WeightUnit.lb : WeightUnit.kg,
              LengthUnit.fromDb(r?.lengthUnit ?? 'cm'),
            ),
          );

  Future<void> setUnits({WeightUnit? weight, LengthUnit? length}) =>
      (_db.update(_db.userSettings)..where((t) => t.deletedAt.isNull())).write(
        UserSettingsCompanion(
          weightUnit: weight == null
              ? const Value.absent()
              : Value(weight.name),
          lengthUnit: length == null
              ? const Value.absent()
              : Value(length.dbValue),
          updatedAt: Value(DateTime.now().toUtc()),
          syncState: const Value('dirty'),
        ),
      );

  Future<void> saveThemeSettings(ThemeSettings settings) async {
    final row = await _row();
    if (row == null) {
      await _db
          .into(_db.userSettings)
          .insert(
            UserSettingsCompanion.insert(
              id: newId(),
              splitMode: settings.split,
              themeMode: settings.pref,
            ),
          );
      return;
    }
    await (_db.update(
      _db.userSettings,
    )..where((t) => t.id.equals(row.id))).write(
      UserSettingsCompanion(
        splitMode: Value(settings.split),
        themeMode: Value(settings.pref),
        updatedAt: Value(DateTime.now().toUtc()),
        syncState: const Value('dirty'),
      ),
    );
  }
}

@Riverpod(keepAlive: true)
SettingsRepository settingsRepository(Ref ref) =>
    SettingsRepository(ref.watch(appDatabaseProvider));

@riverpod
Stream<(WeightUnit, LengthUnit)> units(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchUnits();
