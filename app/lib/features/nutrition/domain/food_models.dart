import 'package:flutter/foundation.dart' show immutable;
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

enum FoodCategory {
  grain('Grains and bread'),
  protein('Meat, fish and eggs'),
  dairy('Dairy'),
  vegetable('Vegetables'),
  fruit('Fruit'),
  legume('Beans and lentils'),
  fat('Nuts, seeds and oils'),
  beverage('Drinks'),
  snack('Snacks'),
  condiment('Spices and condiments');

  FoodCategory(this.label);
  final String label;
}

/// Where a food comes from; drives vegan / vegetarian.
enum FoodKind { plant, dairy, egg, meat, fish, honey }

enum PurchaseUnit { count, kg, litre }

/// Nutrition for an amount of food (or a meal).
@immutable
class Macros {
  const Macros({
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  static const zero = Macros(kcal: 0, proteinG: 0, carbsG: 0, fatG: 0);

  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  Macros operator +(Macros o) => Macros(
    kcal: kcal + o.kcal,
    proteinG: proteinG + o.proteinG,
    carbsG: carbsG + o.carbsG,
    fatG: fatG + o.fatG,
  );

  Macros scale(double f) => Macros(
    kcal: kcal * f,
    proteinG: proteinG * f,
    carbsG: carbsG * f,
    fatG: fatG * f,
  );
}

/// One food, values per 100 g (docs/DATABASE.md `foods`).
@immutable
class Food {
  const Food({
    required this.id,
    required this.name,
    required this.category,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.servingG,
    required this.servingLabel,
    required this.allergens,
    required this.intolerances,
    required this.kind,
    required this.cost,
    required this.source,
    this.fibreG = 0,
    this.sourceId,
    this.sourceName,
    this.purchaseUnit,
    this.gramsPerUnit,
  });

  final String id;
  final String name;
  final FoodCategory category;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fibreG;
  final double servingG;
  final String servingLabel;
  final Set<Allergen> allergens;
  final Set<Intolerance> intolerances;
  final FoodKind kind;
  final Budget cost;

  /// 'usda_fdc' or 'user'.
  final String source;
  final String? sourceId;
  final String? sourceName;
  final PurchaseUnit? purchaseUnit;
  final double? gramsPerUnit;

  bool get isVegan => kind == FoodKind.plant;
  bool get isVegetarian =>
      kind == FoodKind.plant ||
      kind == FoodKind.dairy ||
      kind == FoodKind.egg ||
      kind == FoodKind.honey;

  Macros forGrams(double g) => Macros(
    kcal: kcal * g / 100,
    proteinG: proteinG * g / 100,
    carbsG: carbsG * g / 100,
    fatG: fatG * g / 100,
  );
}

/// What the user can eat: the hard filters (safety rule 5).
@immutable
class DietRestrictions {
  const DietRestrictions({
    this.dietType = DietType.balanced,
    this.allergies = const {},
    this.intolerances = const {},
    this.avoidFoodIds = const {},
  });

  final DietType dietType;
  final Set<Allergen> allergies;
  final Set<Intolerance> intolerances;
  final Set<String> avoidFoodIds;

  /// True when [food] may appear in this user's plan, swaps or suggestions.
  bool allows(Food food) {
    if (food.allergens.any(allergies.contains)) return false;
    if (food.intolerances.any(intolerances.contains)) return false;
    // A gluten intolerance excludes gluten-allergen foods too.
    if (intolerances.contains(Intolerance.gluten) &&
        food.allergens.contains(Allergen.gluten)) {
      return false;
    }
    if (intolerances.contains(Intolerance.lactose) &&
        food.intolerances.contains(Intolerance.lactose)) {
      return false;
    }
    if (avoidFoodIds.contains(food.id)) return false;
    return switch (dietType) {
      DietType.vegan => food.isVegan,
      DietType.vegetarian => food.isVegetarian,
      _ => true,
    };
  }
}

enum MealSlot {
  breakfast('Breakfast'),
  morningSnack('Morning snack'),
  lunch('Lunch'),
  eveningSnack('Afternoon snack'),
  dinner('Dinner');

  MealSlot(this.label);
  final String label;

  String get db => switch (this) {
    breakfast => 'breakfast',
    morningSnack => 'morning_snack',
    lunch => 'lunch',
    eveningSnack => 'evening_snack',
    dinner => 'dinner',
  };

  static MealSlot fromDb(String v) =>
      MealSlot.values.firstWhere((s) => s.db == v);

  bool get isSnack => this == morningSnack || this == eveningSnack;
}

/// One ingredient of a recipe. [unitGrams] marks foods counted in whole
/// units (1 roti, 1 egg) so scaling rounds to whole pieces.
@immutable
class RecipeItem {
  const RecipeItem(this.foodId, this.grams, {this.unitGrams});

  final String foodId;
  final double grams;
  final double? unitGrams;
}

@immutable
class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.slots,
    required this.cuisine,
    required this.prepMinutes,
    required this.items,
    required this.steps,
  });

  final String id;
  final String name;

  /// Slots it suits. Snacks are tagged with both snack slots.
  final Set<MealSlot> slots;
  final Cuisine? cuisine;
  final int prepMinutes;
  final List<RecipeItem> items;
  final List<String> steps;
}
