// Drift's documented CHECK pattern references the column getter inside its
// own definition; the generator reads it statically, it is never recursive
// at runtime.
// ignore_for_file: recursive_getters

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

/// Stores a `TEXT[]` column (docs/DATABASE.md) as a JSON array in SQLite.
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (jsonDecode(fromDb) as List<dynamic>).cast<String>();

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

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

/// `user_profiles` (docs/DATABASE.md §1). The single local user.
@DataClassName('UserProfileRow')
class UserProfiles extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get displayName =>
      text().nullable().check(displayName.length.isSmallerOrEqualValue(40))();

  /// Age is derived; the exact birth date is never stored.
  IntColumn get birthYear =>
      integer().check(birthYear.isBetweenValues(1900, 2100))();
  RealColumn get heightCm => real().check(heightCm.isBetweenValues(100, 250))();
  RealColumn get weightKg => real().check(weightKg.isBetweenValues(30, 300))();
  RealColumn get targetWeightKg =>
      real().nullable().check(targetWeightKg.isBetweenValues(30, 300))();
  TextColumn get activityLevel => text().check(
    activityLevel.isIn(const [
      'sedentary',
      'light',
      'moderate',
      'very',
      'extra',
    ]),
  )();
  TextColumn get experienceLevel => text().check(
    experienceLevel.isIn(const ['beginner', 'intermediate', 'advanced']),
  )();
  TextColumn get bmrFormula =>
      text().check(bmrFormula.isIn(const ['male', 'female']))();

  /// Safety screen result only, never the answers.
  BoolColumn get conservativeMode =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get onboardingCompletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `fitness_goals`: one active primary and at most one active secondary.
@DataClassName('FitnessGoalRow')
class FitnessGoals extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get goal => text().check(
    goal.isIn(const [
      'weight_loss',
      'fat_loss',
      'muscle_building',
      'strength',
      'general_fitness',
      'endurance',
      'flexibility',
      'healthy_lifestyle',
    ]),
  )();
  TextColumn get priority =>
      text().check(priority.isIn(const ['primary', 'secondary']))();
  IntColumn get deficitPct =>
      integer().nullable().check(deficitPct.isBetweenValues(0, 20))();
  BoolColumn get active => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('FitnessPreferencesRow')
class FitnessPreferences extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get environment => text().check(
    environment.isIn(const [
      'gym',
      'home',
      'bodyweight',
      'dumbbells',
      'bands',
      'mixed',
    ]),
  )();
  TextColumn get equipment => text().map(const StringListConverter())();
  IntColumn get daysPerWeek =>
      integer().check(daysPerWeek.isBetweenValues(2, 6))();
  IntColumn get sessionMinutes =>
      integer().check(sessionMinutes.isIn(const [20, 30, 45, 60]))();
  TextColumn get preferredDays =>
      text().map(const StringListConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('DietaryPreferencesRow')
class DietaryPreferences extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get dietType => text().check(
    dietType.isIn(const [
      'balanced',
      'vegetarian',
      'vegan',
      'high_protein',
      'mediterranean',
    ]),
  )();
  TextColumn get allergies => text().map(const StringListConverter())();
  TextColumn get intolerances => text().map(const StringListConverter())();
  TextColumn get avoidFoodIds => text().map(const StringListConverter())();
  IntColumn get mealsPerDay =>
      integer().check(mealsPerDay.isBetweenValues(3, 5))();
  TextColumn get budget =>
      text().check(budget.isIn(const ['low', 'medium', 'high']))();
  IntColumn get maxCookMinutes =>
      integer().check(maxCookMinutes.isIn(const [10, 20, 30, 45, 60]))();
  TextColumn get cuisines => text().map(const StringListConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// No free-text medical notes are stored (privacy by design).
@DataClassName('PhysicalLimitationRow')
class PhysicalLimitations extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get area => text().check(
    area.isIn(const [
      'knee',
      'lower_back',
      'shoulder',
      'wrist',
      'hip',
      'neck',
      'ankle',
      'elbow',
    ]),
  )();
  TextColumn get severity => text()
      .withDefault(const Constant('avoid'))
      .check(severity.isIn(const ['mild', 'avoid']))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ConsentRow')
class Consents extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get type => text().check(
    type.isIn(const [
      'terms',
      'progress_photos',
      'cycle_insights',
      'health_connect',
      'ai_profile_use',
      'cloud_photo_upload',
    ]),
  )();
  TextColumn get version => text()();
  DateTimeColumn get grantedAt => dateTime()();
  DateTimeColumn get revokedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `water_logs`: one row per tap (250 ml by default).
@DataClassName('WaterLogRow')
class WaterLogs extends Table with SyncColumns {
  TextColumn get id => text()();
  DateTimeColumn get loggedAt => dateTime()();
  IntColumn get ml => integer().check(ml.isBetweenValues(50, 2000))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `body_measurements`: weigh-ins (other measurements arrive later).
/// One row per day; logging again the same day replaces it.
@DataClassName('BodyMeasurementRow')
class BodyMeasurements extends Table with SyncColumns {
  TextColumn get id => text()();

  /// Local calendar date, stored as `yyyy-mm-dd`.
  TextColumn get measuredOn => text()();
  RealColumn get weightKg =>
      real().nullable().check(weightKg.isBetweenValues(30, 300))();

  /// Tape measurements in cm (schema v6), all optional.
  RealColumn get waistCm =>
      real().nullable().check(waistCm.isBetweenValues(30, 250))();
  RealColumn get hipCm =>
      real().nullable().check(hipCm.isBetweenValues(30, 250))();
  RealColumn get chestCm =>
      real().nullable().check(chestCm.isBetweenValues(30, 250))();
  RealColumn get armCm =>
      real().nullable().check(armCm.isBetweenValues(10, 100))();
  RealColumn get thighCm =>
      real().nullable().check(thighCm.isBetweenValues(20, 150))();
  TextColumn get source => text()
      .withDefault(const Constant('manual'))
      .check(source.isIn(const ['manual', 'health_connect', 'apple_health']))();

  @override
  Set<Column> get primaryKey => {id};
}

/// `workout_plans`: one per week (Monday `week_start`, `yyyy-mm-dd`).
@DataClassName('WorkoutPlanRow')
class WorkoutPlans extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get templateId => text()();
  TextColumn get weekStart => text()();
  IntColumn get weekIndex => integer()();
  TextColumn get status => text()
      .withDefault(const Constant('active'))
      .check(status.isIn(const ['active', 'completed', 'archived']))();
  TextColumn get generatorVersion => text()();

  /// Why slots were dropped or changed.
  TextColumn get notes => text().map(const StringListConverter())();

  /// True when the user picked this program instead of the recommended one.
  BoolColumn get userChoseTemplate =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WorkoutDayRow')
class WorkoutDays extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  IntColumn get weekday => integer().check(weekday.isBetweenValues(1, 7))();
  TextColumn get kind =>
      text().check(kind.isIn(const ['training', 'rest', 'recovery']))();
  TextColumn get focus => text()();
  IntColumn get estMinutes => integer()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('WorkoutExerciseRow')
class WorkoutExercises extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get dayId => text()();
  TextColumn get exerciseId => text()();
  TextColumn get slotId => text()();
  IntColumn get orderIndex => integer()();
  IntColumn get priority => integer()();
  IntColumn get sets => integer()();
  IntColumn get repsMin => integer()();
  IntColumn get repsMax => integer()();
  RealColumn get targetWeightKg => real().nullable()();
  IntColumn get restS => integer()();
  IntColumn get missedWeeks => integer().withDefault(const Constant(0))();
  TextColumn get swappedFromExerciseId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A workout in progress or finished. `ended_at` null = in progress (it is
/// restored after the app is killed).
@DataClassName('WorkoutSessionRow')
class WorkoutSessions extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get dayId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get pausedSeconds => integer().withDefault(const Constant(0))();
  DateTimeColumn get pausedAt => dateTime().nullable()();
  IntColumn get currentIndex => integer().withDefault(const Constant(0))();
  IntColumn get totalSets => integer().withDefault(const Constant(0))();
  RealColumn get totalVolumeKg => real().withDefault(const Constant(0))();
  TextColumn get rating =>
      text().nullable().check(rating.isIn(const ['easy', 'right', 'hard']))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SetLogRow')
class SetLogs extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get sessionId => text()();
  TextColumn get exerciseId => text()();

  /// The planned exercise row (for overload), when logged from a plan.
  TextColumn get workoutExerciseId => text().nullable()();
  IntColumn get setIndex => integer()();
  IntColumn get reps => integer()();
  RealColumn get weightKg => real().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(true))();
  BoolColumn get painFlag => boolean().withDefault(const Constant(false))();
  DateTimeColumn get loggedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PersonalRecordRow')
class PersonalRecords extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get exerciseId => text()();
  TextColumn get type => text().check(
    type.isIn(const ['max_weight', 'max_reps', 'est_1rm', 'max_volume']),
  )();
  RealColumn get value => real()();
  TextColumn get sessionId => text().nullable()();
  DateTimeColumn get achievedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `nutrition_plans`: one per week, with the targets it was built for.
@DataClassName('NutritionPlanRow')
class NutritionPlans extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get weekStart => text()();
  IntColumn get targetKcal => integer()();
  IntColumn get proteinG => integer()();
  IntColumn get mealsPerDay => integer()();
  TextColumn get generatorVersion => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `meals`: a recipe at a scale for one slot of one day. Ingredients are
/// derived from recipe × scale (deterministic), so they aren't stored.
@DataClassName('MealRow')
class Meals extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get dayDate => text()();
  TextColumn get slot => text().check(
    slot.isIn(const [
      'breakfast',
      'morning_snack',
      'lunch',
      'evening_snack',
      'dinner',
    ]),
  )();
  TextColumn get recipeId => text()();
  RealColumn get scale => real()();
  RealColumn get kcal => real()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();
  TextColumn get swappedFromRecipeId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// `food_logs`: what was eaten. Nutrition is a snapshot at log time.
@DataClassName('FoodLogRow')
class FoodLogs extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get loggedOn => text()();
  TextColumn get slot => text().nullable()();
  TextColumn get mealId => text().nullable()();
  TextColumn get foodId => text().nullable()();
  TextColumn get name => text()();
  RealColumn get grams => real()();
  RealColumn get kcal => real()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();

  @override
  Set<Column> get primaryKey => {id};
}

/// User-created foods (per 100 g), `foods` rows with a user.
@DataClassName('CustomFoodRow')
class CustomFoods extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get name => text().check(name.length.isBetweenValues(1, 60))();
  RealColumn get kcal => real().check(kcal.isBetweenValues(0, 900))();
  RealColumn get proteinG => real().check(proteinG.isBetweenValues(0, 100))();
  RealColumn get carbsG => real().check(carbsG.isBetweenValues(0, 100))();
  RealColumn get fatG => real().check(fatG.isBetweenValues(0, 100))();
  RealColumn get servingG => real().withDefault(const Constant(100))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Grocery checkboxes, per week and food.
@DataClassName('GroceryCheckRow')
class GroceryChecks extends Table with SyncColumns {
  TextColumn get weekStart => text()();
  TextColumn get foodId => text()();
  BoolColumn get checked => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {weekStart, foodId};
}

/// Progress photos (schema v7). The image file stays in the app's private
/// folder on this phone; only the row's metadata is here. Not synced:
/// cloud upload needs its own consent (`cloud_photo_upload`), not built yet.
@DataClassName('ProgressPhotoRow')
class ProgressPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get takenOn => text()();
  TextColumn get pose =>
      text().check(pose.isIn(const ['front', 'side', 'back']))();

  /// File name inside the private photos folder (never a full path).
  TextColumn get fileName => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Reminder settings (schema v7), one row per kind. Device-only: the
/// schedule belongs to this phone.
@DataClassName('ReminderRow')
class Reminders extends Table {
  TextColumn get kind => text().check(
    kind.isIn(const ['workout', 'water', 'breakfast', 'lunch', 'dinner']),
  )();
  BoolColumn get enabled => boolean().withDefault(const Constant(false))();

  /// Minutes after midnight, local time.
  IntColumn get minuteOfDay =>
      integer().check(minuteOfDay.isBetweenValues(0, 1439))();

  @override
  Set<Column> get primaryKey => {kind};
}
