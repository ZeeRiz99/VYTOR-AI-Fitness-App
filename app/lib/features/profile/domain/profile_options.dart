import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Choice lists used by onboarding, the profile and (later) the plan
/// engines. Each value has a `db` string matching the CHECK constraints in
/// docs/DATABASE.md, so a renamed Dart enum never changes stored data.
mixin DbEnum on Enum {
  String get db;
}

T fromDb<T extends DbEnum>(List<T> values, String db) =>
    values.firstWhere((v) => v.db == db);

enum Goal with DbEnum {
  weightLoss(
    'weight_loss',
    'Weight loss',
    'Lose weight steadily',
    LucideIcons.scale,
  ),
  fatLoss('fat_loss', 'Fat loss', 'Lean out, keep muscle', LucideIcons.flame),
  muscleBuilding(
    'muscle_building',
    'Build muscle',
    'Add size and shape',
    LucideIcons.bicepsFlexed,
  ),
  strength('strength', 'Strength', 'Lift heavier', LucideIcons.dumbbell),
  generalFitness(
    'general_fitness',
    'General fitness',
    'Feel fitter overall',
    LucideIcons.activity,
  ),
  endurance('endurance', 'Endurance', 'Go longer', LucideIcons.heartPulse),
  flexibility(
    'flexibility',
    'Flexibility',
    'Move freely',
    LucideIcons.personStanding,
  ),
  healthyLifestyle(
    'healthy_lifestyle',
    'Healthy lifestyle',
    'Build lasting habits',
    LucideIcons.leaf,
  );

  Goal(this.db, this.label, this.blurb, this.icon);
  @override
  final String db;
  final String label;
  final String blurb;
  final IconData icon;

  bool get isLoss => this == weightLoss || this == fatLoss;
}

enum ActivityLevel with DbEnum {
  sedentary('sedentary', 'Sedentary', 'Desk job, little walking', 1.2),
  light('light', 'Lightly active', 'Light exercise 1–3 days a week', 1.375),
  moderate('moderate', 'Moderately active', 'Exercise 3–5 days a week', 1.55),
  very('very', 'Very active', 'Hard exercise 6–7 days a week', 1.725),
  extra('extra', 'Extra active', 'Physical job plus training', 1.9);

  ActivityLevel(this.db, this.label, this.blurb, this.factor);
  @override
  final String db;
  final String label;
  final String blurb;

  /// Standard TDEE multiplier applied to BMR.
  final double factor;
}

enum Experience with DbEnum {
  beginner('beginner', 'Beginner', 'New or returning after a long break'),
  intermediate(
    'intermediate',
    'Intermediate',
    'Training regularly for 6+ months',
  ),
  advanced('advanced', 'Advanced', 'Years of structured training');

  Experience(this.db, this.label, this.blurb);
  @override
  final String db;
  final String label;
  final String blurb;
}

/// Which BMR equation to use. Defaults from Split Mode, but it is a
/// separate choice: Split Mode is only the app's look.
enum BmrFormula with DbEnum {
  male('male', 'Male'),
  female('female', 'Female');

  BmrFormula(this.db, this.label);
  @override
  final String db;
  final String label;
}

enum TrainingEnvironment with DbEnum {
  gym('gym', 'Gym', LucideIcons.building2),
  home('home', 'Home', LucideIcons.house),
  bodyweight('bodyweight', 'Bodyweight only', LucideIcons.personStanding),
  dumbbells('dumbbells', 'Dumbbells only', LucideIcons.dumbbell),
  bands('bands', 'Resistance bands', LucideIcons.stretchHorizontal),
  mixed('mixed', 'Mixed', LucideIcons.shuffle);

  TrainingEnvironment(this.db, this.label, this.icon);
  @override
  final String db;
  final String label;
  final IconData icon;

  /// Equipment pre-selected when the environment is picked.
  Set<Equipment> get defaultEquipment => switch (this) {
    gym => {...Equipment.values}..remove(Equipment.none),
    home => {Equipment.dumbbell, Equipment.mat},
    bodyweight => {Equipment.none},
    dumbbells => {Equipment.dumbbell},
    bands => {Equipment.band},
    mixed => {Equipment.dumbbell, Equipment.band, Equipment.mat},
  };
}

enum Equipment with DbEnum {
  barbell('barbell', 'Barbell'),
  dumbbell('dumbbell', 'Dumbbells'),
  kettlebell('kettlebell', 'Kettlebell'),
  band('band', 'Bands'),
  bench('bench', 'Bench'),
  pullupBar('pullup_bar', 'Pull-up bar'),
  cable('cable', 'Cable machine'),
  machine('machine', 'Machines'),
  mat('mat', 'Mat'),
  none('none', 'No equipment');

  Equipment(this.db, this.label);
  @override
  final String db;
  final String label;
}

enum LimitationArea with DbEnum {
  knee('knee', 'Knee'),
  lowerBack('lower_back', 'Lower back'),
  shoulder('shoulder', 'Shoulder'),
  wrist('wrist', 'Wrist'),
  hip('hip', 'Hip'),
  neck('neck', 'Neck'),
  ankle('ankle', 'Ankle'),
  elbow('elbow', 'Elbow');

  LimitationArea(this.db, this.label);
  @override
  final String db;
  final String label;
}

enum DietType with DbEnum {
  balanced('balanced', 'Balanced'),
  vegetarian('vegetarian', 'Vegetarian'),
  vegan('vegan', 'Vegan'),
  highProtein('high_protein', 'High protein'),
  mediterranean('mediterranean', 'Mediterranean');

  DietType(this.db, this.label);
  @override
  final String db;
  final String label;
}

enum Allergen with DbEnum {
  gluten('gluten', 'Gluten'),
  dairy('dairy', 'Dairy'),
  egg('egg', 'Egg'),
  peanut('peanut', 'Peanut'),
  treeNut('tree_nut', 'Tree nuts'),
  soy('soy', 'Soy'),
  fish('fish', 'Fish'),
  shellfish('shellfish', 'Shellfish'),
  sesame('sesame', 'Sesame'),
  mustard('mustard', 'Mustard');

  Allergen(this.db, this.label);
  @override
  final String db;
  final String label;
}

enum Intolerance with DbEnum {
  lactose('lactose', 'Lactose'),
  gluten('gluten', 'Gluten'),
  fructose('fructose', 'Fructose'),
  caffeine('caffeine', 'Caffeine');

  Intolerance(this.db, this.label);
  @override
  final String db;
  final String label;
}

enum Budget with DbEnum {
  low('low', 'Low'),
  medium('medium', 'Medium'),
  high('high', 'High');

  Budget(this.db, this.label);
  @override
  final String db;
  final String label;
}

enum Cuisine with DbEnum {
  southAsian('south_asian', 'South Asian'),
  mediterranean('mediterranean', 'Mediterranean'),
  western('western', 'Western'),
  eastAsian('east_asian', 'East Asian'),
  middleEastern('middle_eastern', 'Middle Eastern');

  Cuisine(this.db, this.label);
  @override
  final String db;
  final String label;
}

/// Allowed values (docs/DATABASE.md CHECK constraints).
abstract final class PlanLimits {
  static const daysPerWeek = [2, 3, 4, 5, 6];
  static const sessionMinutes = [20, 30, 45, 60];
  static const mealsPerDay = [3, 4, 5];
  static const cookMinutes = [10, 20, 30, 45, 60];
}
