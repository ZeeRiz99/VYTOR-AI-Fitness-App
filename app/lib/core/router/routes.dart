/// Route paths (docs/REQUIREMENTS.md §6 route table).
abstract final class Routes {
  static const splash = '/splash';
  static const welcome = '/welcome';
  static const onboarding = '/onboarding';
  static const generating = '/onboarding/generating';
  static const summary = '/onboarding/summary';
  static const home = '/home';
  static const workout = '/workout';
  static const nutrition = '/nutrition';
  static const progress = '/progress';
  static const profile = '/profile';
  static const gallery = '/dev/gallery';
  static const assistant = '/assistant';
  static const exerciseLibrary = '/workout/library';
  static const workoutHistory = '/workout/history';
  static const grocery = '/nutrition/grocery';
  static String mealDetail(String id) => '/meal/$id';
  static String workoutDay(String id) => '/workout/day/$id';
  static String exerciseDetail(String id) => '/exercise/$id';
  static String workoutSession(String id) => '/session/$id';
  static String workoutSummary(String id) => '/session/$id/summary';
  static const consents = '/profile/consents';
  static const reminders = '/profile/reminders';
  static const account = '/profile/account';
  static const about = '/profile/about';
  static const credits = '/profile/credits';
  static const disclaimer = '/profile/disclaimer';

  /// Number of question steps (the plan-generation step comes after).
  static const onboardingSteps = 7;

  static String onboardingStep(int step) => '$onboarding/$step';

  static bool isOnboarding(String location) =>
      location == welcome || location.startsWith(onboarding);
}
