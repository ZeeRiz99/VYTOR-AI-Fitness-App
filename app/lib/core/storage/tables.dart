// Drift's documented CHECK pattern references the column getter inside its
// own definition; the generator reads it statically, it is never recursive
// at runtime.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

/// Sync bookkeeping shared by every user-owned table (docs/ARCHITECTURE.md
/// §1.3): soft delete + dirty flag for last-write-wins sync in Phase 8.
mixin SyncColumns on Table {
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncState => text()
      .withDefault(const Constant('dirty'))
      .check(syncState.isIn(const ['clean', 'dirty']))();
}

/// `user_settings` (docs/DATABASE.md §1). One row per local user.
@DataClassName('UserSettingsRow')
class UserSettings extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get splitMode => textEnum<SplitMode>()();
  TextColumn get themeMode => textEnum<ThemePref>()();
  TextColumn get weightUnit => text()
      .withDefault(const Constant('kg'))
      .check(weightUnit.isIn(const ['kg', 'lb']))();
  TextColumn get lengthUnit => text()
      .withDefault(const Constant('cm'))
      .check(lengthUnit.isIn(const ['cm', 'ft_in']))();
  TextColumn get locale => text().withDefault(const Constant('en'))();

  @override
  Set<Column> get primaryKey => {id};
}
