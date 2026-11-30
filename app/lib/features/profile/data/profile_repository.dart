import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/utils/id.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

part 'profile_repository.g.dart';

/// Version of the disclaimer text accepted on the safety screen.
const disclaimerVersion = '2026-11';

/// Reads and writes the local user's profile and preferences.
class ProfileRepository {
  ProfileRepository(this._db);

  final AppDatabase _db;

  /// True once onboarding has been completed on this device.
  Future<bool> isOnboarded() async {
    final row = await activeProfile();
    return row?.onboardingCompletedAt != null;
  }

  /// Inputs for today's targets from the saved profile, or null before
  /// onboarding. Age is derived from the birth year.
  Future<EnergyInputs?> energyInputs({DateTime? now}) async {
    final p = await activeProfile();
    if (p == null || p.onboardingCompletedAt == null) return null;
    final goal =
        await (_db.select(_db.fitnessGoals)..where(
              (t) =>
                  t.deletedAt.isNull() &
                  t.active.equals(true) &
                  t.priority.equals('primary'),
            ))
            .getSingleOrNull();
    if (goal == null) return null;
    return EnergyInputs(
      formula: fromDb(BmrFormula.values, p.bmrFormula),
      age: (now ?? DateTime.now()).year - p.birthYear,
      heightCm: p.heightCm,
      weightKg: p.weightKg,
      targetWeightKg: p.targetWeightKg,
      activity: fromDb(ActivityLevel.values, p.activityLevel),
      primaryGoal: fromDb(Goal.values, goal.goal),
      experience: fromDb(Experience.values, p.experienceLevel),
      conservative: p.conservativeMode,
    );
  }

  Future<UserProfileRow?> activeProfile() =>
      (_db.select(_db.userProfiles)
            ..where((t) => t.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull();

  /// Writes the whole onboarding result in one transaction, replacing any
  /// earlier (soft-deleted) answers. Safety answers are never stored, only
  /// the resulting `conservative_mode` flag.
  Future<void> saveOnboarding(
    OnboardingDraft d, {
    required int? deficitPct,
    DateTime? now,
  }) async {
    if (!OnboardingValidation.complete(d)) {
      throw ArgumentError('Onboarding draft is incomplete');
    }
    final at = (now ?? DateTime.now()).toUtc();
    final birthYear = at.year - d.age!;

    await _db.transaction(() async {
      // One local user: retire anything from an earlier run.
      for (final table in <TableInfo<Table, dynamic>>[
        _db.userProfiles,
        _db.fitnessGoals,
        _db.fitnessPreferences,
        _db.dietaryPreferences,
        _db.physicalLimitations,
      ]) {
        await _db.customUpdate(
          'UPDATE ${table.actualTableName} SET deleted_at = ?, '
          "updated_at = ?, sync_state = 'dirty' WHERE deleted_at IS NULL",
          variables: [Variable(at), Variable(at)],
          updates: {table},
        );
      }

      await _db
          .into(_db.userProfiles)
          .insert(
            UserProfilesCompanion.insert(
              id: newId(),
              birthYear: birthYear,
              heightCm: d.heightCm!,
              weightKg: d.weightKg!,
              targetWeightKg: Value(d.targetWeightKg),
              activityLevel: d.activity!.db,
              experienceLevel: d.experience!.db,
              bmrFormula: d.bmrFormula!.db,
              conservativeMode: Value(d.conservativeMode),
              onboardingCompletedAt: Value(at),
            ),
          );

      await _db
          .into(_db.fitnessGoals)
          .insert(
            FitnessGoalsCompanion.insert(
              id: newId(),
              goal: d.primaryGoal!.db,
              priority: 'primary',
              deficitPct: Value(deficitPct),
            ),
          );
      if (d.secondaryGoal case final secondary?) {
        await _db
            .into(_db.fitnessGoals)
            .insert(
              FitnessGoalsCompanion.insert(
                id: newId(),
                goal: secondary.db,
                priority: 'secondary',
              ),
            );
      }

      await _db
          .into(_db.fitnessPreferences)
          .insert(
            FitnessPreferencesCompanion.insert(
              id: newId(),
              environment: d.environment!.db,
              equipment: [for (final e in d.equipment) e.db],
              daysPerWeek: d.daysPerWeek,
              sessionMinutes: d.sessionMinutes,
            ),
          );

      await _db
          .into(_db.dietaryPreferences)
          .insert(
            DietaryPreferencesCompanion.insert(
              id: newId(),
              dietType: d.dietType.db,
              allergies: [for (final a in d.allergies) a.db],
              intolerances: [for (final i in d.intolerances) i.db],
              // Picked from the food catalogue once it exists (Phase 7).
              avoidFoodIds: const [],
              mealsPerDay: d.mealsPerDay,
              budget: d.budget.db,
              maxCookMinutes: d.maxCookMinutes,
              cuisines: [for (final c in d.cuisines) c.db],
            ),
          );

      for (final area in d.limitations) {
        await _db
            .into(_db.physicalLimitations)
            .insert(
              PhysicalLimitationsCompanion.insert(id: newId(), area: area.db),
            );
      }

      await _db
          .into(_db.consents)
          .insert(
            ConsentsCompanion.insert(
              id: newId(),
              type: 'terms',
              version: disclaimerVersion,
              grantedAt: at,
            ),
          );

      await _db
          .update(_db.userSettings)
          .write(
            UserSettingsCompanion(
              weightUnit: Value(d.weightUnit.name),
              lengthUnit: Value(d.lengthUnit.dbValue),
              updatedAt: Value(at),
              syncState: const Value('dirty'),
            ),
          );
    });
  }
}

@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) =>
    ProfileRepository(ref.watch(appDatabaseProvider));

/// Today's estimated targets from the saved profile (null before
/// onboarding). Recomputed when onboarding completes.
@riverpod
Future<EnergyTargets?> currentTargets(Ref ref) async {
  ref.watch(onboardingStatusProvider);
  final inputs = await ref.watch(profileRepositoryProvider).energyInputs();
  return inputs == null ? null : calculateTargets(inputs);
}
