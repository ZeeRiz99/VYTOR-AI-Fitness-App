import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/domain/workout_engine.dart';

/// The program the engine will build, as shown on the plan summary and
/// Home. Uses the same template selection as [generatePlan], so the name
/// always matches the Workout tab.
class SplitRecommendation {
  const SplitRecommendation({
    required this.templateId,
    required this.name,
    required this.environment,
    required this.daysPerWeek,
    required this.sessionMinutes,
    required this.extras,
  });

  final String templateId;
  final String name;
  final TrainingEnvironment environment;
  final int daysPerWeek;
  final int sessionMinutes;

  /// Add-ons such as conditioning or mobility, from secondary goals.
  final List<String> extras;

  /// e.g. "Full-Body Strength (home, 3-day)".
  String get title =>
      '$name (${environment.label.toLowerCase()}, $daysPerWeek-day)';
}

SplitRecommendation recommendSplit({
  required int daysPerWeek,
  required Experience experience,
  required Goal primaryGoal,
  required TrainingEnvironment environment,
  required int sessionMinutes,
  Goal? secondaryGoal,
}) {
  final template = selectTemplate(
    EngineInputs(
      primaryGoal: primaryGoal,
      secondaryGoal: secondaryGoal,
      experience: experience,
      daysPerWeek: daysPerWeek,
      sessionMinutes: sessionMinutes,
      equipment: environment.defaultEquipment,
      limitations: const {},
      seed: '',
    ),
  );
  final goals = {primaryGoal, ?secondaryGoal};
  final extras = <String>[
    if (goals.contains(Goal.endurance) ||
        goals.contains(Goal.weightLoss) ||
        goals.contains(Goal.fatLoss))
      'Conditioning finishers',
    if (goals.contains(Goal.flexibility)) 'Mobility work',
  ];

  return SplitRecommendation(
    templateId: template.id,
    name: template.name,
    environment: environment,
    daysPerWeek: daysPerWeek,
    sessionMinutes: sessionMinutes,
    extras: extras,
  );
}
