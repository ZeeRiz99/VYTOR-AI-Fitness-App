import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/features/onboarding/presentation/steps/body_step.dart';
import 'package:vytor_ai/features/onboarding/presentation/steps/experience_step.dart';
import 'package:vytor_ai/features/onboarding/presentation/steps/goal_step.dart';
import 'package:vytor_ai/features/onboarding/presentation/steps/limitations_step.dart';
import 'package:vytor_ai/features/onboarding/presentation/steps/nutrition_step.dart';
import 'package:vytor_ai/features/onboarding/presentation/steps/safety_step.dart';
import 'package:vytor_ai/features/onboarding/presentation/steps/training_step.dart';

/// `/onboarding/:step` (1–7).
class OnboardingStepScreen extends StatelessWidget {
  const OnboardingStepScreen({required this.step, super.key});

  final int step;

  @override
  Widget build(BuildContext context) => switch (step) {
    1 => const ExperienceStep(),
    2 => const GoalStep(),
    3 => const BodyStep(),
    4 => const TrainingStep(),
    5 => const LimitationsStep(),
    6 => const NutritionStep(),
    _ => const SafetyStep(),
  };
}

/// Moves forward: the next question, or plan generation after step 7.
/// Generation replaces the stack, so Back can't re-enter a finished flow.
void goToNextStep(BuildContext context, int step) {
  if (step < Routes.onboardingSteps) {
    unawaited(context.push<void>(Routes.onboardingStep(step + 1)));
  } else {
    context.go(Routes.generating);
  }
}
