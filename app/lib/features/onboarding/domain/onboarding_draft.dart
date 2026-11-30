import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

part 'onboarding_draft.freezed.dart';

/// Everything the user enters during onboarding. Held in memory until the
/// final step, then written to Drift in one transaction. Stored values are
/// metric; [weightUnit] / [lengthUnit] only affect display and input.
@freezed
abstract class OnboardingDraft with _$OnboardingDraft {
  const factory OnboardingDraft({
    // Step 2
    Goal? primaryGoal,
    Goal? secondaryGoal,
    // Step 3
    int? age,
    double? heightCm,
    double? weightKg,
    double? targetWeightKg,
    ActivityLevel? activity,
    Experience? experience,
    BmrFormula? bmrFormula,
    @Default(WeightUnit.kg) WeightUnit weightUnit,
    @Default(LengthUnit.cm) LengthUnit lengthUnit,
    // Step 4
    TrainingEnvironment? environment,
    @Default(<Equipment>{}) Set<Equipment> equipment,
    @Default(3) int daysPerWeek,
    @Default(45) int sessionMinutes,
    // Step 5 (optional)
    @Default(<LimitationArea>{}) Set<LimitationArea> limitations,
    // Step 6
    @Default(DietType.balanced) DietType dietType,
    @Default(<Allergen>{}) Set<Allergen> allergies,
    @Default(<Intolerance>{}) Set<Intolerance> intolerances,
    @Default(4) int mealsPerDay,
    @Default(Budget.medium) Budget budget,
    @Default(30) int maxCookMinutes,
    @Default(<Cuisine>{}) Set<Cuisine> cuisines,
    // Step 7. The answers are never persisted, only the resulting flag.
    bool? pregnant,
    bool? medicalCondition,
    bool? eatingDisorderHistory,
    @Default(false) bool disclaimerAccepted,
  }) = _OnboardingDraft;

  const OnboardingDraft._();

  /// Any "yes" on the safety screen switches the plan to conservative mode:
  /// maintenance calories, no deficit, plus a professional-referral notice.
  bool get conservativeMode =>
      pregnant == true ||
      medicalCondition == true ||
      eatingDisorderHistory == true;

  bool get safetyAnswered =>
      pregnant != null &&
      medicalCondition != null &&
      eatingDisorderHistory != null;
}
