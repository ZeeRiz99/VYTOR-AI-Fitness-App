import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Inputs for [calculateTargets]. Metric only.
@immutable
class EnergyInputs {
  const EnergyInputs({
    required this.formula,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.primaryGoal,
    required this.experience,
    this.targetWeightKg,
    this.conservative = false,
  });

  final BmrFormula formula;
  final int age;
  final double heightCm;
  final double weightKg;
  final double? targetWeightKg;
  final ActivityLevel activity;
  final Goal primaryGoal;
  final Experience experience;
  final bool conservative;
}

/// Daily estimates. Every number here is an **estimate** (safety rule 9)
/// and must be labelled as one in the UI.
@immutable
class EnergyTargets {
  const EnergyTargets({
    required this.bmr,
    required this.tdee,
    required this.calories,
    required this.proteinG,
    required this.waterMl,
    required this.deficitPct,
    required this.floorKcal,
    required this.conservative,
    required this.notes,
  });

  final int bmr;

  /// Maintenance calories.
  final int tdee;

  /// Daily calorie target.
  final int calories;
  final int proteinG;
  final int waterMl;

  /// Planned deficit as a % of TDEE (0 when not losing weight). Never > 20.
  final double deficitPct;

  /// The calorie floor for the formula used (1500 male / 1200 female).
  final int floorKcal;
  final bool conservative;

  /// Plain-language reasons for any safety adjustment, shown on the summary.
  final List<String> notes;

  /// Estimated weekly change in kg (negative = loss), from the energy gap.
  double get weeklyChangeKg =>
      (calories - tdee) * 7 / EnergyRules.kcalPerKgBodyWeight;
}

/// Safety rules (docs/REQUIREMENTS.md §4) as named constants.
abstract final class EnergyRules {
  static const maxDeficitPct = 20.0;
  static const fatLossDeficitPct = 15.0;
  static const weightLossDeficitPct = 20.0;
  static const floorMaleKcal = 1500;
  static const floorFemaleKcal = 1200;

  /// Planned loss ≤ ~1% of body weight per week.
  static const maxWeeklyLossFraction = 0.01;
  static const kcalPerKgBodyWeight = 7700.0;

  /// Protein is based on weight at BMI 27 when BMI is above 30, so heavier
  /// users don't get inflated protein targets.
  static const proteinReferenceBmi = 27.0;
  static const proteinCapBmi = 30.0;
}

/// Mifflin-St Jeor BMR.
double bmrMifflin({
  required BmrFormula formula,
  required double weightKg,
  required double heightCm,
  required int age,
}) {
  final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
  return formula == BmrFormula.male ? base + 5 : base - 161;
}

EnergyTargets calculateTargets(EnergyInputs i) {
  final bmr = bmrMifflin(
    formula: i.formula,
    weightKg: i.weightKg,
    heightCm: i.heightCm,
    age: i.age,
  );
  final tdee = bmr * i.activity.factor;
  final floor = i.formula == BmrFormula.male
      ? EnergyRules.floorMaleKcal
      : EnergyRules.floorFemaleKcal;
  final notes = <String>[];

  var calories = tdee;
  var deficitPct = 0.0;

  if (i.conservative) {
    notes.add(
      'Based on your answers, your plan stays at maintenance calories with '
      'no deficit. Please check your plan with a doctor or registered '
      'dietitian.',
    );
  } else if (i.primaryGoal.isLoss) {
    final target = i.targetWeightKg;
    if (target != null && target >= i.weightKg) {
      notes.add(
        'Your target weight is not below your current weight, so calories '
        'stay at maintenance.',
      );
    } else {
      final wantedPct = i.primaryGoal == Goal.weightLoss
          ? EnergyRules.weightLossDeficitPct
          : EnergyRules.fatLossDeficitPct;
      var deficit = tdee * math.min(wantedPct, EnergyRules.maxDeficitPct) / 100;

      final maxWeeklyKcal =
          i.weightKg *
          EnergyRules.maxWeeklyLossFraction *
          EnergyRules.kcalPerKgBodyWeight;
      final maxDaily = maxWeeklyKcal / 7;
      if (deficit > maxDaily) {
        deficit = maxDaily;
        notes.add('Deficit reduced to keep weight loss under 1% a week.');
      }

      calories = tdee - deficit;
      if (calories < floor) {
        if (tdee <= floor) {
          // Can't create a deficit without going under the floor.
          calories = tdee;
          notes.add(
            'Your maintenance is already near the safe minimum, so the plan '
            'focuses on activity and food quality instead of a deficit.',
          );
        } else {
          calories = floor.toDouble();
          notes.add('Calories kept at the safe minimum of $floor kcal.');
        }
      }
      deficitPct = (tdee - calories) / tdee * 100;
    }
  } else if (i.primaryGoal == Goal.muscleBuilding) {
    calories = tdee * (i.experience == Experience.advanced ? 1.05 : 1.10);
  } else if (i.primaryGoal == Goal.strength) {
    calories = tdee * 1.05;
  }

  // Protein (g/kg of reference weight).
  final m = i.heightCm / 100;
  final bmi = i.weightKg / (m * m);
  final refWeight = bmi > EnergyRules.proteinCapBmi
      ? EnergyRules.proteinReferenceBmi * m * m
      : i.weightKg;
  final perKg = i.conservative
      ? 1.2
      : switch (i.primaryGoal) {
          Goal.weightLoss ||
          Goal.fatLoss ||
          Goal.muscleBuilding ||
          Goal.strength => 1.8,
          _ => 1.4,
        };

  final water = (i.weightKg * 35).clamp(1500, 4000);

  return EnergyTargets(
    bmr: bmr.round(),
    tdee: _round(tdee, 10),
    calories: _round(calories, 10),
    proteinG: _round(refWeight * perKg, 5),
    waterMl: _round(water.toDouble(), 100),
    deficitPct: double.parse(deficitPct.toStringAsFixed(1)),
    floorKcal: floor,
    conservative: i.conservative,
    notes: List.unmodifiable(notes),
  );
}

int _round(double v, int step) => (v / step).round() * step;

/// One verified safety rule, shown during plan generation.
typedef SafetyCheck = ({String label, bool passed});

/// Re-checks a finished plan against the safety rules. Generation refuses
/// to save a plan where any check fails.
List<SafetyCheck> safetyChecks(EnergyTargets t, {required double weightKg}) {
  final maxWeeklyLoss = weightKg * EnergyRules.maxWeeklyLossFraction;
  return [
    (
      label: 'Deficit at most 20% of maintenance',
      passed: t.deficitPct <= EnergyRules.maxDeficitPct,
    ),
    (
      label: 'Calories at or above the safe minimum',
      // Maintenance below the floor is allowed: it is not a deficit.
      passed: t.calories >= t.floorKcal || t.calories >= t.tdee,
    ),
    (
      label: 'Weight loss under 1% of body weight a week',
      // Rounding calories to 10 kcal can add up to ~0.005 kg a week.
      passed: -t.weeklyChangeKg <= maxWeeklyLoss + 0.01,
    ),
    (
      label: 'No deficit when the safety screen says so',
      passed: !t.conservative || t.deficitPct == 0,
    ),
  ];
}
