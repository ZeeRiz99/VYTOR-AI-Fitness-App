import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';

/// Input rules for onboarding (docs/DATABASE.md ranges + safety rules).
/// Each validator returns a user-facing message, or null when valid.
abstract final class OnboardingValidation {
  static const minAge = 16;
  static const maxAge = 90;
  static const minHeightCm = 100.0;
  static const maxHeightCm = 250.0;
  static const minWeightKg = 30.0;
  static const maxWeightKg = 300.0;

  /// Lowest target allowed: BMI 18.5 for the user's height.
  static const minTargetBmi = 18.5;

  static String? age(int? value) {
    if (value == null) return 'Enter your age';
    if (value < minAge) return 'VYTOR AI is designed for ages $minAge and up';
    if (value > maxAge) return 'Enter an age up to $maxAge';
    return null;
  }

  static String? heightCm(double? value, LengthUnit unit) {
    if (value == null) return 'Enter your height';
    if (value < minHeightCm || value > maxHeightCm) {
      return 'Enter a height between '
          '${Units.formatHeight(minHeightCm, unit)} and '
          '${Units.formatHeight(maxHeightCm, unit)}';
    }
    return null;
  }

  static String? weightKg(double? value, WeightUnit unit) {
    if (value == null) return 'Enter your weight';
    return _weightRange(value, unit);
  }

  /// Optional. Must be in range and not below a healthy weight (BMI 18.5)
  /// for the given height.
  static String? targetWeightKg(
    double? value, {
    required double? heightCm,
    required WeightUnit unit,
  }) {
    if (value == null) return null;
    final range = _weightRange(value, unit);
    if (range != null) return range;
    if (heightCm != null) {
      final floor = minHealthyWeightKg(heightCm);
      if (value < floor - 0.05) {
        return 'That is below a healthy weight for your height '
            '(minimum ${Units.formatWeight(floor, unit)})';
      }
    }
    return null;
  }

  static double minHealthyWeightKg(double heightCm) {
    final m = heightCm / 100;
    return (minTargetBmi * m * m * 10).ceil() / 10;
  }

  static String? _weightRange(double kg, WeightUnit unit) {
    if (kg < minWeightKg || kg > maxWeightKg) {
      return 'Enter a weight between '
          '${Units.formatWeight(minWeightKg, unit)} and '
          '${Units.formatWeight(maxWeightKg, unit)}';
    }
    return null;
  }

  // Whole-step checks used to enable "Continue".

  static bool goalStep(OnboardingDraft d) =>
      d.primaryGoal != null && d.secondaryGoal != d.primaryGoal;

  static bool bodyStep(OnboardingDraft d) =>
      age(d.age) == null &&
      heightCm(d.heightCm, d.lengthUnit) == null &&
      weightKg(d.weightKg, d.weightUnit) == null &&
      targetWeightKg(
            d.targetWeightKg,
            heightCm: d.heightCm,
            unit: d.weightUnit,
          ) ==
          null &&
      d.activity != null &&
      d.experience != null &&
      d.bmrFormula != null;

  static bool trainingStep(OnboardingDraft d) =>
      d.environment != null && d.equipment.isNotEmpty;

  static bool safetyStep(OnboardingDraft d) =>
      d.safetyAnswered && d.disclaimerAccepted;

  /// True when every required step is valid (gate for plan generation).
  static bool complete(OnboardingDraft d) =>
      goalStep(d) && bodyStep(d) && trainingStep(d) && safetyStep(d);
}
