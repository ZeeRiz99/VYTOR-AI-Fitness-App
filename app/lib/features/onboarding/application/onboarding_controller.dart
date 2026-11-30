import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/domain/split_recommendation.dart';

part 'onboarding_controller.g.dart';

/// The in-progress onboarding answers. Kept alive across the step routes.
@Riverpod(keepAlive: true)
class OnboardingController extends _$OnboardingController {
  @override
  OnboardingDraft build() => const OnboardingDraft();

  void update(OnboardingDraft Function(OnboardingDraft d) change) =>
      state = change(state);

  /// Picking an environment pre-selects its typical equipment.
  void setEnvironment(TrainingEnvironment env) =>
      state = state.copyWith(environment: env, equipment: env.defaultEquipment);

  void reset() => state = const OnboardingDraft();
}

/// What the user gets at the end of onboarding: targets + training split.
class PlanPreview {
  const PlanPreview({required this.targets, required this.split});

  final EnergyTargets targets;
  final SplitRecommendation split;
}

/// The plan for the current draft, or null while the draft is incomplete.
@riverpod
PlanPreview? planPreview(Ref ref) {
  final d = ref.watch(onboardingControllerProvider);
  return OnboardingValidation.complete(d) ? buildPlanPreview(d) : null;
}

/// Builds the plan from a complete draft. Pure, so it is unit-tested.
PlanPreview buildPlanPreview(OnboardingDraft d) {
  assert(OnboardingValidation.complete(d), 'draft must be complete');
  final targets = calculateTargets(
    EnergyInputs(
      formula: d.bmrFormula!,
      age: d.age!,
      heightCm: d.heightCm!,
      weightKg: d.weightKg!,
      targetWeightKg: d.targetWeightKg,
      activity: d.activity!,
      primaryGoal: d.primaryGoal!,
      experience: d.experience!,
      conservative: d.conservativeMode,
    ),
  );
  final split = recommendSplit(
    daysPerWeek: d.daysPerWeek,
    experience: d.experience!,
    primaryGoal: d.primaryGoal!,
    secondaryGoal: d.secondaryGoal,
    environment: d.environment!,
    sessionMinutes: d.sessionMinutes,
  );
  return PlanPreview(targets: targets, split: split);
}

/// BMR formula default from Split Mode (overridable on step 3).
BmrFormula defaultFormula(SplitMode split) =>
    split == SplitMode.men ? BmrFormula.male : BmrFormula.female;
