import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/utils/id.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/domain/split_recommendation.dart';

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

  Stream<UserProfileRow?> watchProfile() =>
      (_db.select(_db.userProfiles)
            ..where((t) => t.deletedAt.isNull())
            ..limit(1))
          .watchSingleOrNull();

  Future<void> _updateProfile(UserProfilesCompanion c) =>
      (_db.update(_db.userProfiles)..where((t) => t.deletedAt.isNull())).write(
        c.copyWith(
          updatedAt: Value(DateTime.now().toUtc()),
          syncState: const Value('dirty'),
        ),
      );

  /// Empty or blank clears the name. Longer than 40 characters is cut.
  Future<void> setDisplayName(String? name) {
    final n = name?.trim() ?? '';
    return _updateProfile(
      UserProfilesCompanion(
        displayName: Value(
          n.isEmpty ? null : n.substring(0, n.length.clamp(0, 40)),
        ),
      ),
    );
  }

  Future<void> setBmrFormula(BmrFormula f) =>
      _updateProfile(UserProfilesCompanion(bmrFormula: Value(f.db)));

  /// The saved answers as a draft, for "Edit plan" (re-runs steps 2–7).
  /// Safety answers are never stored, so they are asked again.
  Future<OnboardingDraft?> loadDraft({DateTime? now}) async {
    final p = await activeProfile();
    if (p == null) return null;
    final goals = await (_db.select(
      _db.fitnessGoals,
    )..where((t) => t.deletedAt.isNull() & t.active.equals(true))).get();
    final prefs = await (_db.select(
      _db.fitnessPreferences,
    )..where((t) => t.deletedAt.isNull())).getSingleOrNull();
    final diet = await (_db.select(
      _db.dietaryPreferences,
    )..where((t) => t.deletedAt.isNull())).getSingleOrNull();
    final limits = await (_db.select(
      _db.physicalLimitations,
    )..where((t) => t.deletedAt.isNull())).get();
    final settings = await (_db.select(
      _db.userSettings,
    )..where((t) => t.deletedAt.isNull())).getSingleOrNull();

    Goal? goal(String priority) {
      final g = goals.where((g) => g.priority == priority).firstOrNull;
      return g == null ? null : fromDb(Goal.values, g.goal);
    }

    Set<T> set<T extends DbEnum>(List<T> values, List<String>? dbs) => {
      for (final v in dbs ?? const <String>[])
        if (values.any((e) => e.db == v)) fromDb(values, v),
    };

    var draft = OnboardingDraft(
      primaryGoal: goal('primary'),
      secondaryGoal: goal('secondary'),
      age: (now ?? DateTime.now()).year - p.birthYear,
      heightCm: p.heightCm,
      weightKg: p.weightKg,
      targetWeightKg: p.targetWeightKg,
      activity: fromDb(ActivityLevel.values, p.activityLevel),
      experience: fromDb(Experience.values, p.experienceLevel),
      bmrFormula: fromDb(BmrFormula.values, p.bmrFormula),
      weightUnit: settings?.weightUnit == 'lb' ? WeightUnit.lb : WeightUnit.kg,
      lengthUnit: LengthUnit.fromDb(settings?.lengthUnit ?? 'cm'),
      limitations: {
        for (final l in limits) fromDb(LimitationArea.values, l.area),
      },
    );
    if (prefs != null) {
      draft = draft.copyWith(
        environment: fromDb(TrainingEnvironment.values, prefs.environment),
        equipment: set(Equipment.values, prefs.equipment),
        daysPerWeek: prefs.daysPerWeek,
        sessionMinutes: prefs.sessionMinutes,
      );
    }
    if (diet != null) {
      draft = draft.copyWith(
        dietType: fromDb(DietType.values, diet.dietType),
        allergies: set(Allergen.values, diet.allergies),
        intolerances: set(Intolerance.values, diet.intolerances),
        mealsPerDay: diet.mealsPerDay,
        budget: fromDb(Budget.values, diet.budget),
        maxCookMinutes: diet.maxCookMinutes,
        cuisines: set(Cuisine.values, diet.cuisines),
      );
    }
    return draft;
  }

  /// Consent types currently granted (latest row per type, not revoked).
  Stream<Set<String>> watchConsents() =>
      (_db.select(_db.consents)
            ..where((t) => t.deletedAt.isNull() & t.revokedAt.isNull()))
          .watch()
          .map((rows) => {for (final r in rows) r.type});

  /// Grants (new row) or revokes (sets `revoked_at`) a consent (SET-4).
  Future<void> setConsent(String type, {required bool granted}) async {
    final now = DateTime.now().toUtc();
    if (granted) {
      await _db
          .into(_db.consents)
          .insert(
            ConsentsCompanion.insert(
              id: newId(),
              type: type,
              version: disclaimerVersion,
              grantedAt: now,
            ),
          );
    } else {
      await (_db.update(_db.consents)..where(
            (t) =>
                t.type.equals(type) &
                t.deletedAt.isNull() &
                t.revokedAt.isNull(),
          ))
          .write(
            ConsentsCompanion(
              revokedAt: Value(now),
              updatedAt: Value(now),
              syncState: const Value('dirty'),
            ),
          );
    }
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

/// The saved profile, live. Declared by hand: the generator can't resolve
/// Drift's generated row type in the same build step.
final StreamProvider<UserProfileRow?> profileProvider =
    StreamProvider.autoDispose<UserProfileRow?>((ref) {
      ref.watch(onboardingStatusProvider);
      return ref.watch(profileRepositoryProvider).watchProfile();
    });

/// The saved plan: targets, split and meal count. Recomputed whenever the
/// profile changes (weigh-in, formula, edited plan). Null before onboarding.
typedef SavedPlan = ({
  EnergyTargets targets,
  SplitRecommendation split,
  OnboardingDraft draft,
});

@riverpod
Future<SavedPlan?> savedPlan(Ref ref) async {
  final p = await ref.watch(profileProvider.future);
  if (p == null || p.onboardingCompletedAt == null) return null;
  final repo = ref.watch(profileRepositoryProvider);
  final inputs = await repo.energyInputs();
  final draft = await repo.loadDraft();
  if (inputs == null || draft == null || draft.environment == null) {
    return null;
  }
  return (
    targets: calculateTargets(inputs),
    split: recommendSplit(
      daysPerWeek: draft.daysPerWeek,
      experience: draft.experience!,
      primaryGoal: draft.primaryGoal!,
      secondaryGoal: draft.secondaryGoal,
      environment: draft.environment!,
      sessionMinutes: draft.sessionMinutes,
    ),
    draft: draft,
  );
}

/// Today's estimated targets (null before onboarding).
@riverpod
Future<EnergyTargets?> currentTargets(Ref ref) async =>
    (await ref.watch(savedPlanProvider.future))?.targets;
