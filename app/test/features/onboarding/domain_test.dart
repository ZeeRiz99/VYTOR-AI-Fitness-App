import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/domain/split_recommendation.dart';

import '../../helpers/onboarding_fixtures.dart';

EnergyInputs inputs({
  BmrFormula formula = BmrFormula.female,
  int age = 28,
  double heightCm = 165,
  double weightKg = 68,
  double? targetWeightKg,
  ActivityLevel activity = ActivityLevel.light,
  Goal goal = Goal.fatLoss,
  Experience experience = Experience.beginner,
  bool conservative = false,
}) => EnergyInputs(
  formula: formula,
  age: age,
  heightCm: heightCm,
  weightKg: weightKg,
  targetWeightKg: targetWeightKg,
  activity: activity,
  primaryGoal: goal,
  experience: experience,
  conservative: conservative,
);

void main() {
  group('Units', () {
    test('kg ↔ lb round-trips', () {
      expect(Units.kgToLb(100), closeTo(220.46, 0.01));
      expect(Units.lbToKg(Units.kgToLb(72.5)), closeTo(72.5, 1e-9));
    });

    test('cm ↔ ft/in', () {
      expect(Units.cmToFtIn(180), (5, 11));
      expect(Units.cmToFtIn(182.5), (6, 0)); // 71.85" rounds to 6' 0"
      expect(Units.ftInToCm(5, 11), closeTo(180.34, 0.01));
    });

    test('formatting drops trailing .0', () {
      expect(Units.formatWeight(68, WeightUnit.kg), '68 kg');
      expect(Units.formatWeight(68, WeightUnit.lb), '149.9 lb');
      expect(Units.formatHeight(165, LengthUnit.cm), '165 cm');
      expect(Units.formatHeight(165, LengthUnit.ftIn), '5\' 5"');
    });
  });

  group('Validation', () {
    test('age 16–90', () {
      expect(OnboardingValidation.age(null), isNotNull);
      expect(OnboardingValidation.age(15), contains('16'));
      expect(OnboardingValidation.age(16), isNull);
      expect(OnboardingValidation.age(90), isNull);
      expect(OnboardingValidation.age(91), isNotNull);
    });

    test('height and weight ranges, messages in the chosen unit', () {
      expect(OnboardingValidation.heightCm(99, LengthUnit.cm), isNotNull);
      expect(OnboardingValidation.heightCm(170, LengthUnit.cm), isNull);
      expect(
        OnboardingValidation.weightKg(20, WeightUnit.lb),
        contains('66.1 lb'),
      );
      expect(OnboardingValidation.weightKg(301, WeightUnit.kg), isNotNull);
    });

    test('target weight is optional but never below BMI 18.5', () {
      expect(
        OnboardingValidation.targetWeightKg(
          null,
          heightCm: 165,
          unit: WeightUnit.kg,
        ),
        isNull,
      );
      // BMI 18.5 at 165 cm = 50.4 kg.
      expect(OnboardingValidation.minHealthyWeightKg(165), 50.4);
      expect(
        OnboardingValidation.targetWeightKg(
          48,
          heightCm: 165,
          unit: WeightUnit.kg,
        ),
        contains('healthy weight'),
      );
      expect(
        OnboardingValidation.targetWeightKg(
          55,
          heightCm: 165,
          unit: WeightUnit.kg,
        ),
        isNull,
      );
    });

    test('secondary goal must differ from primary', () {
      expect(OnboardingValidation.goalStep(j1), isTrue);
      expect(
        OnboardingValidation.goalStep(j1.copyWith(secondaryGoal: Goal.fatLoss)),
        isFalse,
      );
    });

    test('safety step needs all answers + the disclaimer', () {
      expect(OnboardingValidation.safetyStep(j1), isTrue);
      expect(
        OnboardingValidation.safetyStep(j1.copyWith(disclaimerAccepted: false)),
        isFalse,
      );
      expect(
        OnboardingValidation.safetyStep(j1.copyWith(pregnant: null)),
        isFalse,
      );
      expect(OnboardingValidation.complete(j1), isTrue);
    });
  });

  group('Safety screen → conservative mode', () {
    test('any "yes" turns it on', () {
      expect(j1.conservativeMode, isFalse);
      expect(j1.copyWith(pregnant: true).conservativeMode, isTrue);
      expect(j1.copyWith(medicalCondition: true).conservativeMode, isTrue);
      expect(j1.copyWith(eatingDisorderHistory: true).conservativeMode, isTrue);
    });

    test('conservative plan = maintenance, no deficit, referral note', () {
      final t = buildPlanPreview(j1.copyWith(eatingDisorderHistory: true))
          .targets;
      expect(t.conservative, isTrue);
      expect(t.calories, t.tdee);
      expect(t.deficitPct, 0);
      expect(t.notes.single, contains('doctor'));
    });
  });

  group('Energy targets', () {
    test('J1 matches the spec: ~1,650 kcal, 120 g protein, 2.4 L', () {
      final t = buildPlanPreview(j1).targets;
      expect(t.bmr, 1410);
      expect(t.calories, 1650);
      expect(t.proteinG, 120);
      expect(t.waterMl, 2400);
      expect(t.deficitPct, lessThanOrEqualTo(EnergyRules.maxDeficitPct));
    });

    test('deficit never exceeds 20 % of TDEE', () {
      for (final w in [50.0, 80.0, 120.0, 200.0]) {
        final t = calculateTargets(
          inputs(goal: Goal.weightLoss, weightKg: w, heightCm: 180),
        );
        expect(t.deficitPct, lessThanOrEqualTo(20), reason: '$w kg');
      }
    });

    test('loss is capped at 1 % of body weight per week', () {
      // Big TDEE, light person: 20 % would exceed 1 %/week.
      final t = calculateTargets(
        inputs(
          formula: BmrFormula.male,
          goal: Goal.weightLoss,
          weightKg: 55,
          heightCm: 190,
          age: 20,
          activity: ActivityLevel.extra,
        ),
      );
      expect(-t.weeklyChangeKg, lessThanOrEqualTo(55 * 0.01 + 0.02));
      expect(t.notes, contains(contains('1% a week')));
    });

    test('calorie floor: 1200 female, 1500 male', () {
      final f = calculateTargets(
        inputs(
          goal: Goal.weightLoss,
          weightKg: 52,
          heightCm: 152,
          age: 60,
          activity: ActivityLevel.moderate,
        ),
      );
      expect(f.calories, greaterThanOrEqualTo(1200));

      final m = calculateTargets(
        inputs(
          formula: BmrFormula.male,
          goal: Goal.weightLoss,
          weightKg: 60,
          heightCm: 160,
          age: 70,
        ),
      );
      expect(m.calories, greaterThanOrEqualTo(1500));
      expect(m.floorKcal, 1500);
    });

    test('maintenance below the floor → no deficit, never under TDEE', () {
      final t = calculateTargets(
        inputs(
          goal: Goal.weightLoss,
          weightKg: 42,
          heightCm: 150,
          age: 80,
          activity: ActivityLevel.sedentary,
        ),
      );
      expect(t.calories, t.tdee);
      expect(t.deficitPct, 0);
    });

    test('target ≥ current weight on a loss goal → maintenance', () {
      final t = calculateTargets(inputs(targetWeightKg: 70));
      expect(t.calories, t.tdee);
    });

    test('muscle building adds a small surplus', () {
      final t = calculateTargets(inputs(goal: Goal.muscleBuilding));
      expect(t.calories, greaterThan(t.tdee));
      expect(t.calories / t.tdee, lessThanOrEqualTo(1.11));
    });

    test('protein uses BMI-27 weight above BMI 30', () {
      // 170 cm, 120 kg (BMI 41.5) → reference 78 kg × 1.8 ≈ 140 g.
      final t = calculateTargets(inputs(weightKg: 120, heightCm: 170));
      expect(t.proteinG, 140);
    });

    test('water is clamped to 1.5–4 L', () {
      expect(calculateTargets(inputs(weightKg: 35)).waterMl, 1500);
      expect(
        calculateTargets(inputs(weightKg: 150, heightCm: 200)).waterMl,
        4000,
      );
    });
  });

  group('Split recommendation', () {
    SplitRecommendation rec(int days, Experience e) => recommendSplit(
      daysPerWeek: days,
      experience: e,
      primaryGoal: Goal.strength,
      environment: TrainingEnvironment.gym,
      sessionMinutes: 45,
    );

    test('J1 → Full-Body Strength (home, 3-day) + mobility', () {
      final s = buildPlanPreview(j1).split;
      expect(s.title, 'Full-Body Strength (home, 3-day)');
      expect(s.extras, contains('Mobility work'));
    });

    test('days and experience pick the split', () {
      expect(rec(2, Experience.advanced).name, 'Full-Body Strength');
      expect(rec(4, Experience.intermediate).name, 'Upper / Lower');
      expect(rec(6, Experience.beginner).name, 'Upper / Lower');
      expect(rec(5, Experience.advanced).name, 'Push / Pull / Legs');
    });
  });

  test('environment pre-selects equipment', () {
    expect(TrainingEnvironment.bodyweight.defaultEquipment, {Equipment.none});
    expect(
      TrainingEnvironment.gym.defaultEquipment,
      isNot(contains(Equipment.none)),
    );
  });
}
