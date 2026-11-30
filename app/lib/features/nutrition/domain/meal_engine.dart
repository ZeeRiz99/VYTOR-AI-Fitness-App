import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:vytor_ai/features/nutrition/data/food_seed.dart';
import 'package:vytor_ai/features/nutrition/data/recipe_seed.dart';
import 'package:vytor_ai/features/nutrition/domain/food_models.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/domain/workout_engine.dart'
    show stableHash;

/// Deterministic meal planner (docs/ARCHITECTURE.md §3). Pure, no I/O.

const mealGeneratorVersion = 'nut-1';

final Map<String, Food> seedFoodById = {for (final f in foodSeed) f.id: f};

/// Slot shares of daily calories (ARCHITECTURE §3.3 step 1).
Map<MealSlot, double> slotSplit(int mealsPerDay) => switch (mealsPerDay) {
  3 => {MealSlot.breakfast: .30, MealSlot.lunch: .40, MealSlot.dinner: .30},
  4 => {
    MealSlot.breakfast: .25,
    MealSlot.morningSnack: .10,
    MealSlot.lunch: .35,
    MealSlot.dinner: .30,
  },
  _ => {
    MealSlot.breakfast: .25,
    MealSlot.morningSnack: .10,
    MealSlot.lunch: .30,
    MealSlot.eveningSnack: .10,
    MealSlot.dinner: .25,
  },
};

/// One ingredient at a scale, rounded to a practical portion.
typedef PortionItem = ({Food food, double grams, int? units});

/// Scales [recipe] by [factor]: whole-unit items (roti, egg) round to whole
/// pieces (min 1), small amounts to 1 g, everything else to 5 g.
List<PortionItem> scaledItems(
  Recipe recipe,
  double factor, {
  Map<String, Food>? foods,
}) {
  final byId = foods ?? seedFoodById;
  final out = <PortionItem>[];
  for (final it in recipe.items) {
    final food = byId[it.foodId];
    if (food == null) continue;
    final u = it.unitGrams;
    if (u != null) {
      final count = math.max(1, (it.grams * factor / u).round());
      out.add((food: food, grams: count * u, units: count));
    } else {
      final g = it.grams * factor;
      final rounded = g < 12
          ? math.max(1, g.roundToDouble()).toDouble()
          : math.max(5, (g / 5).round() * 5).toDouble();
      out.add((food: food, grams: rounded, units: null));
    }
  }
  return out;
}

/// "egg" from "1 egg", else "piece".
String unitName(Food f) =>
    f.servingLabel.startsWith('1 ') ? f.servingLabel.substring(2) : 'piece';

Macros macrosOf(List<PortionItem> items) =>
    items.fold(Macros.zero, (sum, p) => sum + p.food.forGrams(p.grams));

/// Nutrition of one base serving.
Macros recipeMacros(Recipe r, {Map<String, Food>? foods}) =>
    macrosOf(scaledItems(r, 1, foods: foods));

/// Cost tier of a recipe: the most expensive ingredient used in a real
/// amount (≥ 30 g).
Budget recipeCost(Recipe r) {
  var tier = Budget.low;
  for (final it in r.items) {
    final f = seedFoodById[it.foodId];
    if (f == null || it.grams < 30) continue;
    if (f.cost.index > tier.index) tier = f.cost;
  }
  return tier;
}

@immutable
class MealPreferences {
  const MealPreferences({
    required this.restrictions,
    required this.mealsPerDay,
    required this.budget,
    required this.maxCookMinutes,
    required this.cuisines,
    required this.highProtein,
  });

  final DietRestrictions restrictions;
  final int mealsPerDay;
  final Budget budget;
  final int maxCookMinutes;
  final Set<Cuisine> cuisines;

  /// Goals that need protein-dense meals (loss, muscle, strength).
  final bool highProtein;
}

/// Hard filters (ARCHITECTURE §3.3 step 2). Every ingredient must pass the
/// diet restrictions; cooking time and budget must fit.
bool recipeAllowed(Recipe r, MealPreferences p) {
  if (r.prepMinutes > p.maxCookMinutes) return false;
  if (recipeCost(r).index > p.budget.index) return false;
  for (final it in r.items) {
    final f = seedFoodById[it.foodId];
    if (f == null || !p.restrictions.allows(f)) return false;
  }
  return true;
}

@immutable
class PlannedMeal {
  const PlannedMeal({
    required this.slot,
    required this.recipe,
    required this.scale,
    required this.items,
    required this.macros,
  });

  final MealSlot slot;
  final Recipe recipe;
  final double scale;
  final List<PortionItem> items;
  final Macros macros;
}

@immutable
class PlannedDayMeals {
  const PlannedDayMeals({
    required this.date,
    required this.meals,
    required this.notes,
  });

  final DateTime date;
  final List<PlannedMeal> meals;
  final List<String> notes;

  Macros get total => meals.fold(Macros.zero, (s, m) => s + m.macros);
}

double _score(Recipe r, MealPreferences p, Set<String> recent, String tieKey) {
  final m = recipeMacros(r);
  var score = 0.0;
  if (r.cuisine != null && p.cuisines.contains(r.cuisine)) score += 2;
  if (p.highProtein && m.kcal > 0) score += m.proteinG * 4 / m.kcal * 10;
  if (recent.contains(r.id)) score -= 6;
  // Deterministic tie-break that still varies by day and slot.
  return score + (stableHash('$tieKey|${r.id}') % 1000) / 1000;
}

/// Scales [r] to [kcal] if the factor stays in [0.5, 2.0].
PlannedMeal? fitRecipe(Recipe r, MealSlot slot, double kcal) {
  final base = recipeMacros(r).kcal;
  if (base <= 0) return null;
  final factor = kcal / base;
  if (factor < 0.5 || factor > 2.0) return null;
  final rounded = (factor * 20).round() / 20;
  final items = scaledItems(r, rounded);
  return PlannedMeal(
    slot: slot,
    recipe: r,
    scale: rounded,
    items: items,
    macros: macrosOf(items),
  );
}

/// Candidates for a slot, best first (hard filters already applied).
List<Recipe> rankedCandidates(
  MealSlot slot,
  MealPreferences p, {
  Set<String> recent = const {},
  String tieKey = '',
}) {
  final list = recipeSeed
      .where((r) => r.slots.contains(slot) && recipeAllowed(r, p))
      .toList();
  final scores = {for (final r in list) r.id: _score(r, p, recent, tieKey)};
  return list..sort((a, b) => scores[b.id]!.compareTo(scores[a.id]!));
}

/// One day of meals hitting [kcalTarget] within ±5 % where possible.
PlannedDayMeals generateDay({
  required DateTime date,
  required int kcalTarget,
  required int proteinTarget,
  required MealPreferences prefs,
  required String seed,
  Set<String> recent = const {},
}) {
  final notes = <String>[];
  final meals = <PlannedMeal>[];
  final used = <String>{};
  final split = slotSplit(prefs.mealsPerDay);
  for (final MapEntry(key: slot, value: share) in split.entries) {
    final kcal = kcalTarget * share;
    final cands = rankedCandidates(
      slot,
      prefs,
      recent: {...recent, ...used},
      tieKey: '$seed|${date.toIso8601String()}|${slot.db}',
    );
    PlannedMeal? pick;
    for (final r in cands) {
      if (used.contains(r.id)) continue;
      pick = fitRecipe(r, slot, kcal);
      if (pick != null) break;
    }
    if (pick == null) {
      notes.add('No ${slot.label.toLowerCase()} fits your restrictions.');
      continue;
    }
    used.add(pick.recipe.id);
    meals.add(pick);
  }

  // Day check: nudge every meal by the same ratio once if kcal is off.
  var day = PlannedDayMeals(date: date, meals: meals, notes: notes);
  final total = day.total.kcal;
  if (meals.isNotEmpty && (total - kcalTarget).abs() > kcalTarget * 0.05) {
    final ratio = kcalTarget / total;
    final adjusted = [
      for (final m in meals)
        fitRecipe(m.recipe, m.slot, m.macros.kcal * ratio) ?? m,
    ];
    day = PlannedDayMeals(date: date, meals: adjusted, notes: notes);
  }

  // Protein check: swap the lowest-protein snack for a denser one.
  if (day.total.proteinG < proteinTarget * 0.9) {
    final snacks = day.meals.where((m) => m.slot.isSnack).toList()
      ..sort((a, b) => a.macros.proteinG.compareTo(b.macros.proteinG));
    if (snacks.isNotEmpty) {
      final weakest = snacks.first;
      final options =
          rankedCandidates(weakest.slot, prefs)
              .where((r) => !used.contains(r.id))
              .map((r) => fitRecipe(r, weakest.slot, weakest.macros.kcal))
              .whereType<PlannedMeal>()
              .toList()
            ..sort((a, b) => b.macros.proteinG.compareTo(a.macros.proteinG));
      if (options.isNotEmpty &&
          options.first.macros.proteinG > weakest.macros.proteinG) {
        day = PlannedDayMeals(
          date: date,
          meals: [
            for (final m in day.meals)
              if (identical(m, weakest)) options.first else m,
          ],
          notes: notes,
        );
      }
    }
    if (day.total.proteinG < proteinTarget * 0.9) {
      notes.add(
        'Protein is a little under target today; a yogurt, egg or dal '
        'side closes the gap.',
      );
    }
  }
  return day;
}

/// A week of meals (Monday first), avoiding repeats within 2 days.
List<PlannedDayMeals> generateWeek({
  required DateTime monday,
  required int kcalTarget,
  required int proteinTarget,
  required MealPreferences prefs,
  required String seed,
}) {
  final days = <PlannedDayMeals>[];
  for (var i = 0; i < 7; i++) {
    final recent = {
      for (final d in days.skip(math.max(0, days.length - 2)))
        ...d.meals.map((m) => m.recipe.id),
    };
    days.add(
      generateDay(
        date: monday.add(Duration(days: i)),
        kcalTarget: kcalTarget,
        proteinTarget: proteinTarget,
        prefs: prefs,
        seed: seed,
        recent: recent,
      ),
    );
  }
  return days;
}

/// Swap options (ARCHITECTURE §3.4): same slot, every hard filter, scaled
/// kcal within ±10 % of the current meal. Up to [limit], best first.
List<PlannedMeal> swapOptions(
  PlannedMeal current,
  MealPreferences prefs, {
  int limit = 5,
}) {
  final target = current.macros.kcal;
  final out = <PlannedMeal>[];
  for (final r in rankedCandidates(current.slot, prefs)) {
    if (r.id == current.recipe.id) continue;
    final m = fitRecipe(r, current.slot, target);
    if (m == null) continue;
    if ((m.macros.kcal - target).abs() > target * 0.10) continue;
    out.add(m);
    if (out.length == limit) break;
  }
  return out;
}

/// One grocery line.
typedef GroceryLine = ({Food food, double grams, String amount});

/// Sums ingredients across [meals], grouped by category (ARCHITECTURE §3.5).
Map<FoodCategory, List<GroceryLine>> groceryList(Iterable<PlannedMeal> meals) {
  final grams = <String, double>{};
  final foods = <String, Food>{};
  for (final m in meals) {
    for (final it in m.items) {
      grams[it.food.id] = (grams[it.food.id] ?? 0) + it.grams;
      foods[it.food.id] = it.food;
    }
  }
  final out = <FoodCategory, List<GroceryLine>>{};
  for (final MapEntry(key: id, value: g) in grams.entries) {
    final f = foods[id]!;
    out.putIfAbsent(f.category, () => []).add((
      food: f,
      grams: g,
      amount: purchaseAmount(f, g),
    ));
  }
  for (final list in out.values) {
    list.sort((a, b) => a.food.name.compareTo(b.food.name));
  }
  return Map.fromEntries(
    FoodCategory.values.where(out.containsKey).map((c) => MapEntry(c, out[c]!)),
  );
}

/// "6 × 1 egg", "1.2 kg", "750 g", "1.5 L".
String purchaseAmount(Food f, double grams) {
  switch (f.purchaseUnit) {
    case PurchaseUnit.count:
      final n = (grams / f.gramsPerUnit!).ceil();
      return '$n × ${unitName(f)}';
    case PurchaseUnit.litre:
      final l = grams / f.gramsPerUnit!;
      return l < 1
          ? '${(l * 1000 / 50).ceil() * 50} ml'
          : '${l.toStringAsFixed(1)} L';
    case PurchaseUnit.kg:
    case null:
      return grams >= 1000
          ? '${(grams / 1000).toStringAsFixed(1)} kg'
          : '${(grams / 10).ceil() * 10} g';
  }
}

/// "2 roti (80 g)" or "150 g".
String portionLabel(PortionItem p) {
  if (p.units case final n?) {
    return '$n ${unitName(p.food)} (${p.grams.round()} g)';
  }
  return '${p.grams.round()} g';
}
