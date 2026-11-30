import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/nutrition/domain/meal_engine.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

import '../../helpers/onboarding_fixtures.dart';

void main() {
  late AppDatabase db;
  late NutritionRepository repo;
  final monday = DateTime(2026, 11, 30, 9);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = NutritionRepository(db);
    await SettingsRepository(db).loadThemeSettings();
    await ProfileRepository(db).saveOnboarding(j1, deficitPct: 15);
  });
  tearDown(() => db.close());

  test('no plan before onboarding', () async {
    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    expect(await NutritionRepository(empty).ensureCurrentPlan(), isNull);
  });

  test('J1 week: 7 days × 4 meals, lactose-free, near 1,650 kcal', () async {
    final id = (await repo.ensureCurrentPlan(now: monday))!;
    expect(
      await repo.ensureCurrentPlan(now: monday),
      id,
      reason: 'once a week',
    );
    final plan = (await repo.loadPlan(id))!;
    expect(plan.plan.targetKcal, 1650);
    expect(plan.mealsByDay, hasLength(7));
    final prefs = mealPrefsFrom(j1);
    for (var i = 0; i < 7; i++) {
      final day = plan.day(monday.add(Duration(days: i)));
      expect(day, hasLength(4));
      for (final meal in day) {
        for (final it in meal.items) {
          expect(
            prefs.restrictions.allows(it.food),
            isTrue,
            reason: '${meal.recipe.id}: ${it.food.id}',
          );
        }
        expect(meal.recipe.prepMinutes, lessThanOrEqualTo(20));
      }
      final kcal = day.fold<double>(0, (a, m) => a + m.row.kcal);
      expect(kcal, closeTo(1650, 1650 * 0.08), reason: 'day $i');
    }
  });

  test('log and unlog a planned meal; diary food; totals', () async {
    final plan = (await repo.loadPlan(
      (await repo.ensureCurrentPlan(now: monday))!,
    ))!;
    final meal = plan.day(monday).first;
    final key = dateKey(monday);
    await repo.logMeal(meal);
    await repo.logFood(seedFoodById['banana']!, 118, dayKey: key);
    var logs = await repo.watchLogs(key).first;
    expect(logs, hasLength(2));
    expect(logs.first.kcal, meal.row.kcal, reason: 'snapshot');
    expect(logs.last.kcal, closeTo(89 * 1.18, 0.5), reason: 'USDA banana');
    await repo.unlogMeal(meal.row.id);
    logs = await repo.watchLogs(key).first;
    expect(logs.map((l) => l.name), ['Banana']);
  });

  test('swap keeps the slot and records the original', () async {
    final plan = (await repo.loadPlan(
      (await repo.ensureCurrentPlan(now: monday))!,
    ))!;
    final meal = plan.day(monday).firstWhere((m) => !m.slot.isSnack);
    final options = swapOptions(meal.planned, mealPrefsFrom(j1));
    expect(options, isNotEmpty);
    await repo.swapMeal(meal.row.id, options.first);
    final after = (await repo.loadPlan(plan.plan.id))!.all
        .firstWhere((m) => m.row.id == meal.row.id);
    expect(after.recipe.id, options.first.recipe.id);
    expect(after.row.swappedFromRecipeId, meal.recipe.id);
    expect(after.slot, meal.slot);
  });

  test('custom food: created, listed and loggable', () async {
    final f = await repo.addCustomFood(
      name: 'Homemade halwa',
      kcal: 380,
      proteinG: 6,
      carbsG: 50,
      fatG: 17,
    );
    expect(f.source, 'user');
    expect((await repo.watchCustomFoods().first).map((x) => x.name), [
      'Homemade halwa',
    ]);
    await repo.logFood(f, 80, dayKey: dateKey(monday));
    final logs = await repo.watchLogs(dateKey(monday)).first;
    expect(logs.single.kcal, closeTo(304, 0.1));
  });

  test('grocery checks persist per week', () async {
    await repo.setGroceryChecked('2026-11-30', 'onion', checked: true);
    await repo.setGroceryChecked('2026-11-30', 'tomato', checked: true);
    await repo.setGroceryChecked('2026-11-30', 'tomato', checked: false);
    expect(await repo.watchGroceryChecks('2026-11-30').first, {'onion'});
    expect(await repo.watchGroceryChecks('2026-12-07').first, isEmpty);
  });

  test('regenerate builds a fresh plan for the week', () async {
    final a = (await repo.ensureCurrentPlan(now: monday))!;
    final b = (await repo.regenerateCurrent(now: monday))!;
    expect(b, isNot(a));
    expect(await repo.loadPlan(a), isNull);
  });
}
