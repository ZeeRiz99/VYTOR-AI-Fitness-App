import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/features/nutrition/data/food_seed.dart';
import 'package:vytor_ai/features/nutrition/data/recipe_seed.dart';
import 'package:vytor_ai/features/nutrition/domain/food_models.dart';
import 'package:vytor_ai/features/nutrition/domain/meal_engine.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

MealPreferences prefs({
  DietType diet = DietType.balanced,
  Set<Allergen> allergies = const {},
  Set<Intolerance> intolerances = const {},
  int meals = 4,
  Budget budget = Budget.high,
  int cook = 60,
  Set<Cuisine> cuisines = const {},
  bool highProtein = true,
}) => MealPreferences(
  restrictions: DietRestrictions(
    dietType: diet,
    allergies: allergies,
    intolerances: intolerances,
  ),
  mealsPerDay: meals,
  budget: budget,
  maxCookMinutes: cook,
  cuisines: cuisines,
  highProtein: highProtein,
);

void main() {
  group('seed', () {
    test('≥ 150 foods with USDA source ids; ≥ 60 recipes', () {
      expect(foodSeed.length, greaterThanOrEqualTo(150));
      expect(seedFoodById.length, foodSeed.length, reason: 'unique ids');
      for (final f in foodSeed) {
        expect(f.source, 'usda_fdc');
        expect(f.sourceId, isNotEmpty, reason: f.id);
      }
      expect(recipeSeed.length, greaterThanOrEqualTo(60));
      expect(recipeById.length, recipeSeed.length, reason: 'unique ids');
    });

    test('energy sanity: kcal ≈ Atwater (fibre at 2 kcal/g) within 15 %', () {
      for (final f in foodSeed.where((f) => f.kcal >= 25)) {
        final est =
            4 * f.proteinG +
            4 * (f.carbsG - f.fibreG) +
            2 * f.fibreG +
            9 * f.fatG;
        expect(
          (f.kcal - est).abs(),
          lessThanOrEqualTo(f.kcal * 0.15 + 5),
          reason: f.id,
        );
      }
    });

    test('every recipe ingredient exists and every recipe has steps', () {
      for (final r in recipeSeed) {
        expect(r.steps, isNotEmpty, reason: r.id);
        for (final it in r.items) {
          expect(
            seedFoodById,
            contains(it.foodId),
            reason: '${r.id}: ${it.foodId}',
          );
        }
        expect(recipeMacros(r).kcal, greaterThan(50), reason: r.id);
      }
    });

    test('South Asian foods and recipes are included', () {
      expect(
        seedFoodById.keys,
        containsAll(['chapati', 'lentils', 'bottle_gourd', 'ghee']),
      );
      expect(
        recipeSeed.where((r) => r.cuisine == Cuisine.southAsian).length,
        greaterThanOrEqualTo(20),
      );
    });
  });

  group('hard filters', () {
    test('no violations across every restriction × all seeds', () {
      final combos = <MealPreferences>[
        for (final diet in DietType.values)
          for (final a in [
            <Allergen>{},
            ...Allergen.values.map((a) => {a}),
          ])
            prefs(diet: diet, allergies: a),
        for (final i in Intolerance.values) prefs(intolerances: {i}),
        prefs(diet: DietType.vegan, allergies: {Allergen.soy, Allergen.peanut}),
      ];
      for (final p in combos) {
        final week = generateWeek(
          monday: DateTime(2026, 11, 30),
          kcalTarget: 2000,
          proteinTarget: 120,
          prefs: p,
          seed: 'u',
        );
        for (final day in week) {
          for (final meal in day.meals) {
            for (final it in meal.items) {
              expect(
                p.restrictions.allows(it.food),
                isTrue,
                reason:
                    '${p.restrictions.dietType} ${p.restrictions.allergies} '
                    '${p.restrictions.intolerances}: ${meal.recipe.id} '
                    'has ${it.food.id}',
              );
            }
            expect(
              meal.recipe.prepMinutes,
              lessThanOrEqualTo(p.maxCookMinutes),
            );
          }
        }
      }
    });

    test('diet flags: vegan excludes animal foods; vegetarian keeps egg', () {
      const vegan = DietRestrictions(dietType: DietType.vegan);
      const veg = DietRestrictions(dietType: DietType.vegetarian);
      expect(vegan.allows(seedFoodById['egg']!), isFalse);
      expect(vegan.allows(seedFoodById['honey']!), isFalse);
      expect(veg.allows(seedFoodById['egg']!), isTrue);
      expect(veg.allows(seedFoodById['chicken_breast']!), isFalse);
      const lactose = DietRestrictions(intolerances: {Intolerance.lactose});
      expect(lactose.allows(seedFoodById['milk']!), isFalse);
      expect(lactose.allows(seedFoodById['ghee']!), isTrue);
    });

    test('cooking time and budget limits are respected', () {
      final p = prefs(cook: 10, budget: Budget.low, meals: 3);
      for (final r in recipeSeed.where((r) => recipeAllowed(r, p))) {
        expect(r.prepMinutes, lessThanOrEqualTo(10));
        expect(recipeCost(r), Budget.low);
      }
    });
  });

  group('scaling and day targets', () {
    test('scale stays within 0.5–2.0 and whole units stay whole', () {
      final week = generateWeek(
        monday: DateTime(2026, 11, 30),
        kcalTarget: 2600,
        proteinTarget: 150,
        prefs: prefs(),
        seed: 's',
      );
      for (final d in week) {
        for (final m in d.meals) {
          expect(m.scale, inInclusiveRange(0.5, 2.0), reason: m.recipe.id);
          for (final it in m.items) {
            if (it.units != null) expect(it.units, greaterThanOrEqualTo(1));
          }
        }
      }
    });

    test('day calories land within ±5 % for typical targets', () {
      var within = 0;
      var total = 0;
      for (final kcal in [1400, 1650, 2000, 2400, 2900]) {
        for (final meals in [3, 4, 5]) {
          final week = generateWeek(
            monday: DateTime(2026, 11, 30),
            kcalTarget: kcal,
            proteinTarget: 110,
            prefs: prefs(meals: meals),
            seed: 'x',
          );
          for (final d in week) {
            total++;
            if ((d.total.kcal - kcal).abs() <= kcal * 0.05) within++;
          }
        }
      }
      // Whole-unit rounding (rotis, eggs) can push an odd day past 5 %.
      expect(
        within / total,
        greaterThanOrEqualTo(0.9),
        reason: '$within/$total',
      );
    });

    test('slot split sums to 100 % for 3, 4 and 5 meals', () {
      for (final n in [3, 4, 5]) {
        final split = slotSplit(n);
        expect(split.length, n);
        expect(split.values.fold<double>(0, (a, b) => a + b), closeTo(1, 1e-9));
      }
    });

    test('no recipe repeats on consecutive days', () {
      final week = generateWeek(
        monday: DateTime(2026, 11, 30),
        kcalTarget: 2000,
        proteinTarget: 110,
        prefs: prefs(),
        seed: 'v',
      );
      for (var i = 1; i < week.length; i++) {
        final today = week[i].meals.map((m) => m.recipe.id).toSet();
        final yesterday = week[i - 1].meals.map((m) => m.recipe.id).toSet();
        expect(today.intersection(yesterday), isEmpty, reason: 'day $i');
      }
    });
  });

  test('swap options stay within ±10 % kcal and pass every filter', () {
    final p = prefs(
      diet: DietType.vegetarian,
      intolerances: {Intolerance.lactose},
    );
    final day = generateDay(
      date: DateTime(2026, 11, 30),
      kcalTarget: 1800,
      proteinTarget: 100,
      prefs: p,
      seed: 'w',
    );
    for (final meal in day.meals) {
      final opts = swapOptions(meal, p);
      expect(opts.length, lessThanOrEqualTo(5));
      for (final o in opts) {
        expect(
          (o.macros.kcal - meal.macros.kcal).abs(),
          lessThanOrEqualTo(meal.macros.kcal * 0.10),
          reason: o.recipe.id,
        );
        expect(o.slot, meal.slot);
        expect(o.recipe.id, isNot(meal.recipe.id));
        expect(o.items.every((it) => p.restrictions.allows(it.food)), isTrue);
      }
    }
  });

  test('grocery list sums grams and converts purchase units', () {
    final r = recipeById['egg_bhurji_roti']!;
    final m = fitRecipe(r, MealSlot.breakfast, recipeMacros(r).kcal)!;
    final list = groceryList([m, m]);
    final eggs = list[FoodCategory.protein]!.firstWhere(
      (l) => l.food.id == 'egg',
    );
    expect(eggs.grams, 200);
    expect(eggs.amount, '4 × egg');
    expect(purchaseAmount(seedFoodById['milk']!, 2060), '2.0 L');
    expect(purchaseAmount(seedFoodById['white_rice']!, 450), '450 g');
    expect(
      portionLabel(m.items.firstWhere((i) => i.food.id == 'chapati')),
      '2 roti (80 g)',
    );
  });
}
