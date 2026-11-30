import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Journey J1 from docs/REQUIREMENTS.md §5.
const j1 = OnboardingDraft(
  primaryGoal: Goal.fatLoss,
  secondaryGoal: Goal.flexibility,
  age: 28,
  heightCm: 165,
  weightKg: 68,
  targetWeightKg: 62,
  activity: ActivityLevel.light,
  experience: Experience.beginner,
  bmrFormula: BmrFormula.female,
  environment: TrainingEnvironment.home,
  equipment: {Equipment.dumbbell, Equipment.band},
  limitations: {LimitationArea.knee},
  intolerances: {Intolerance.lactose},
  cuisines: {Cuisine.southAsian},
  maxCookMinutes: 20,
  pregnant: false,
  medicalCondition: false,
  eatingDisorderHistory: false,
  disclaimerAccepted: true,
);
