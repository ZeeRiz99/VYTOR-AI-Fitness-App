import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show StreamProviderFamily;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/utils/id.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/nutrition/data/recipe_seed.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/nutrition/domain/food_models.dart';
import 'package:vytor_ai/features/nutrition/domain/meal_engine.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart'
    show mondayOf;

part 'nutrition_repository.g.dart';

/// Meal preferences from the saved onboarding answers.
MealPreferences mealPrefsFrom(OnboardingDraft d) => MealPreferences(
  restrictions: DietRestrictions(
    dietType: d.dietType,
    allergies: d.allergies,
    intolerances: d.intolerances,
  ),
  mealsPerDay: d.mealsPerDay,
  budget: d.budget,
  maxCookMinutes: d.maxCookMinutes,
  cuisines: d.cuisines,
  highProtein:
      d.dietType == DietType.highProtein ||
      {
        Goal.fatLoss,
        Goal.weightLoss,
        Goal.muscleBuilding,
        Goal.strength,
      }.contains(d.primaryGoal),
);

/// A stored meal with its recipe and derived ingredients.
class MealView {
  MealView(this.row) : recipe = recipeById[row.recipeId]!;

  final MealRow row;
  final Recipe recipe;

  MealSlot get slot => MealSlot.fromDb(row.slot);

  List<PortionItem> get items => scaledItems(recipe, row.scale);

  Macros get macros => Macros(
    kcal: row.kcal,
    proteinG: row.proteinG,
    carbsG: row.carbsG,
    fatG: row.fatG,
  );

  PlannedMeal get planned => PlannedMeal(
    slot: slot,
    recipe: recipe,
    scale: row.scale,
    items: items,
    macros: macros,
  );
}

class NutritionPlanView {
  const NutritionPlanView(this.plan, this.mealsByDay);

  final NutritionPlanRow plan;

  /// `yyyy-mm-dd` → meals in slot order.
  final Map<String, List<MealView>> mealsByDay;

  List<MealView> day(DateTime d) => mealsByDay[dateKey(d)] ?? const [];

  Iterable<MealView> get all => mealsByDay.values.expand((m) => m);
}

class NutritionRepository {
  NutritionRepository(this._db);

  final AppDatabase _db;

  Future<NutritionPlanRow?> _planForWeek(String weekKey) =>
      (_db.select(_db.nutritionPlans)
            ..where((t) => t.deletedAt.isNull() & t.weekStart.equals(weekKey)))
          .getSingleOrNull();

  /// This week's meal plan id, generated from the saved targets and
  /// preferences if needed. Null before onboarding.
  Future<String?> ensureCurrentPlan({DateTime? now}) async {
    final today = now ?? DateTime.now();
    final monday = mondayOf(today);
    final weekKey = dateKey(monday);
    final existing = await _planForWeek(weekKey);
    if (existing != null) return existing.id;

    final profiles = ProfileRepository(_db);
    final profile = await profiles.activeProfile();
    final inputs = await profiles.energyInputs(now: today);
    final draft = await profiles.loadDraft(now: today);
    if (profile == null || inputs == null || draft == null) return null;
    final targets = calculateTargets(inputs);
    final week = generateWeek(
      monday: monday,
      kcalTarget: targets.calories,
      proteinTarget: targets.proteinG,
      prefs: mealPrefsFrom(draft),
      seed: profile.id,
    );

    final planId = newId();
    await _db.transaction(() async {
      await _db
          .into(_db.nutritionPlans)
          .insert(
            NutritionPlansCompanion.insert(
              id: planId,
              weekStart: weekKey,
              targetKcal: targets.calories,
              proteinG: targets.proteinG,
              mealsPerDay: draft.mealsPerDay,
              generatorVersion: mealGeneratorVersion,
            ),
          );
      for (final day in week) {
        for (final m in day.meals) {
          await _db
              .into(_db.meals)
              .insert(
                MealsCompanion.insert(
                  id: newId(),
                  planId: planId,
                  dayDate: dateKey(day.date),
                  slot: m.slot.db,
                  recipeId: m.recipe.id,
                  scale: m.scale,
                  kcal: m.macros.kcal,
                  proteinG: m.macros.proteinG,
                  carbsG: m.macros.carbsG,
                  fatG: m.macros.fatG,
                ),
              );
        }
      }
    });
    return planId;
  }

  /// Rebuilds this week's meals (after "Edit plan" changes targets or
  /// preferences). The diary keeps its own snapshots.
  Future<String?> regenerateCurrent({DateTime? now}) async {
    final today = now ?? DateTime.now();
    final existing = await _planForWeek(dateKey(mondayOf(today)));
    if (existing != null) {
      await (_db.update(
        _db.nutritionPlans,
      )..where((t) => t.id.equals(existing.id))).write(
        NutritionPlansCompanion(deletedAt: Value(DateTime.now().toUtc())),
      );
    }
    return await ensureCurrentPlan(now: today);
  }

  Future<NutritionPlanView?> loadPlan(String planId) async {
    final plan = await (_db.select(
      _db.nutritionPlans,
    )..where((t) => t.id.equals(planId))).getSingleOrNull();
    if (plan == null || plan.deletedAt != null) return null;
    final rows = await (_db.select(
      _db.meals,
    )..where((t) => t.planId.equals(planId) & t.deletedAt.isNull())).get();
    final byDay = <String, List<MealView>>{};
    for (final r in rows) {
      if (!recipeById.containsKey(r.recipeId)) continue;
      byDay.putIfAbsent(r.dayDate, () => []).add(MealView(r));
    }
    for (final list in byDay.values) {
      list.sort((a, b) => a.slot.index.compareTo(b.slot.index));
    }
    return NutritionPlanView(plan, byDay);
  }

  Stream<NutritionPlanView?> watchPlan(String planId) async* {
    yield await loadPlan(planId);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.nutritionPlans, _db.meals]),
    )) {
      yield await loadPlan(planId);
    }
  }

  /// Replaces a meal's recipe with a swap option.
  Future<void> swapMeal(String mealId, PlannedMeal option) async {
    final row = await (_db.select(
      _db.meals,
    )..where((t) => t.id.equals(mealId))).getSingle();
    await (_db.update(_db.meals)..where((t) => t.id.equals(mealId))).write(
      MealsCompanion(
        recipeId: Value(option.recipe.id),
        scale: Value(option.scale),
        kcal: Value(option.macros.kcal),
        proteinG: Value(option.macros.proteinG),
        carbsG: Value(option.macros.carbsG),
        fatG: Value(option.macros.fatG),
        swappedFromRecipeId: Value(row.swappedFromRecipeId ?? row.recipeId),
        updatedAt: Value(DateTime.now().toUtc()),
        syncState: const Value('dirty'),
      ),
    );
  }

  // ── Diary ──────────────────────────────────────────────────────────

  Stream<List<FoodLogRow>> watchLogs(String dayKey) =>
      (_db.select(_db.foodLogs)
            ..where((t) => t.deletedAt.isNull() & t.loggedOn.equals(dayKey))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .watch();

  /// Logs a planned meal as eaten (snapshot of its nutrition).
  Future<void> logMeal(MealView meal) => _db
      .into(_db.foodLogs)
      .insert(
        FoodLogsCompanion.insert(
          id: newId(),
          loggedOn: meal.row.dayDate,
          slot: Value(meal.row.slot),
          mealId: Value(meal.row.id),
          name: meal.recipe.name,
          grams: meal.items.fold(0, (s, i) => s + i.grams),
          kcal: meal.row.kcal,
          proteinG: meal.row.proteinG,
          carbsG: meal.row.carbsG,
          fatG: meal.row.fatG,
        ),
      );

  Future<void> unlogMeal(String mealId) =>
      (_db.update(_db.foodLogs)
            ..where((t) => t.mealId.equals(mealId) & t.deletedAt.isNull()))
          .write(FoodLogsCompanion(deletedAt: Value(DateTime.now().toUtc())));

  Future<void> logFood(
    Food food,
    double grams, {
    required String dayKey,
    MealSlot? slot,
  }) {
    final m = food.forGrams(grams);
    return _db
        .into(_db.foodLogs)
        .insert(
          FoodLogsCompanion.insert(
            id: newId(),
            loggedOn: dayKey,
            slot: Value(slot?.db),
            foodId: Value(food.id),
            name: food.name,
            grams: grams,
            kcal: m.kcal,
            proteinG: m.proteinG,
            carbsG: m.carbsG,
            fatG: m.fatG,
          ),
        );
  }

  Future<void> deleteLog(String id) =>
      (_db.update(_db.foodLogs)..where((t) => t.id.equals(id))).write(
        FoodLogsCompanion(deletedAt: Value(DateTime.now().toUtc())),
      );

  // ── Custom foods ───────────────────────────────────────────────────

  Future<Food> addCustomFood({
    required String name,
    required double kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
    double servingG = 100,
  }) async {
    final id = 'custom_${newId()}';
    await _db
        .into(_db.customFoods)
        .insert(
          CustomFoodsCompanion.insert(
            id: id,
            name: name.trim(),
            kcal: kcal,
            proteinG: proteinG,
            carbsG: carbsG,
            fatG: fatG,
            servingG: Value(servingG),
          ),
        );
    return customFoodFromRow(
      await (_db.select(
        _db.customFoods,
      )..where((t) => t.id.equals(id))).getSingle(),
    );
  }

  Stream<List<Food>> watchCustomFoods() =>
      (_db.select(_db.customFoods)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch()
          .map((rows) => rows.map(customFoodFromRow).toList());

  // ── Grocery ────────────────────────────────────────────────────────

  Stream<Set<String>> watchGroceryChecks(String weekKey) =>
      (_db.select(_db.groceryChecks)..where(
            (t) =>
                t.weekStart.equals(weekKey) &
                t.checked.equals(true) &
                t.deletedAt.isNull(),
          ))
          .watch()
          .map((rows) => {for (final r in rows) r.foodId});

  Future<void> setGroceryChecked(
    String weekKey,
    String foodId, {
    required bool checked,
  }) => _db
      .into(_db.groceryChecks)
      .insertOnConflictUpdate(
        GroceryChecksCompanion.insert(
          weekStart: weekKey,
          foodId: foodId,
          checked: Value(checked),
        ),
      );
}

/// Custom foods are diary-only (never auto-planned), so the safety filters
/// never depend on user-entered allergen data.
Food customFoodFromRow(CustomFoodRow r) => Food(
  id: r.id,
  name: r.name,
  category: FoodCategory.snack,
  kcal: r.kcal,
  proteinG: r.proteinG,
  carbsG: r.carbsG,
  fatG: r.fatG,
  servingG: r.servingG,
  servingLabel: '${r.servingG.round()} g',
  allergens: const {},
  intolerances: const {},
  kind: FoodKind.plant,
  cost: Budget.low,
  source: 'user',
);

@Riverpod(keepAlive: true)
NutritionRepository nutritionRepository(Ref ref) =>
    NutritionRepository(ref.watch(appDatabaseProvider));

/// This week's meal plan, generated on first read. Null before onboarding.
@riverpod
Stream<NutritionPlanView?> currentMealPlan(Ref ref) async* {
  ref.watch(onboardingStatusProvider);
  final repo = ref.watch(nutritionRepositoryProvider);
  final id = await repo.ensureCurrentPlan();
  if (id == null) {
    yield null;
    return;
  }
  yield* repo.watchPlan(id);
}

/// Diary entries for a day (`yyyy-mm-dd`).
final StreamProviderFamily<List<FoodLogRow>, String> foodLogsProvider =
    StreamProvider.autoDispose.family<List<FoodLogRow>, String>(
      (ref, dayKey) => ref.watch(nutritionRepositoryProvider).watchLogs(dayKey),
    );

final StreamProvider<List<Food>> customFoodsProvider =
    StreamProvider.autoDispose<List<Food>>(
      (ref) => ref.watch(nutritionRepositoryProvider).watchCustomFoods(),
    );

@riverpod
Stream<Set<String>> groceryChecks(Ref ref, String weekKey) =>
    ref.watch(nutritionRepositoryProvider).watchGroceryChecks(weekKey);
