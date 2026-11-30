import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/app_shell.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/features/home/presentation/screens/home_screen.dart';
import 'package:vytor_ai/features/home/presentation/screens/upcoming_tab_screen.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/generating_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/plan_summary_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:vytor_ai/features/profile/presentation/screens/profile_screen.dart';
import 'package:vytor_ai/features/settings/presentation/screens/gallery_screen.dart';

part 'app_router.g.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Shared-axis (horizontal) push transition; none under reduce motion.
CustomTransitionPage<void> sharedAxisPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondary, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Motion.enter,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Plain cross-fade, for screens that replace the whole context.
CustomTransitionPage<void> fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: Motion.entrance,
    transitionsBuilder: (context, animation, secondary, child) =>
        MediaQuery.disableAnimationsOf(context)
        ? child
        : FadeTransition(opacity: animation, child: child),
  );
}

NoTransitionPage<void> _tab(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

/// First route on launch. Tests override it to skip the splash.
@Riverpod(keepAlive: true)
String initialRoute(Ref ref) => Routes.splash;

/// Onboarding guard: without a completed profile every route except the
/// splash (and the dev gallery) leads to /welcome; once onboarded, the
/// onboarding routes lead to Home.
String? onboardingRedirect({
  required String location,
  required bool onboarded,
}) {
  if (location == Routes.splash || location == Routes.gallery) return null;
  final inOnboarding = Routes.isOnboarding(location);
  if (!onboarded && !inOnboarding) return Routes.welcome;
  if (onboarded && inOnboarding) return Routes.home;
  return null;
}

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final isDev = ref.watch(envProvider).isDev;
  // Listen instead of watch: the router must not be rebuilt, only refreshed.
  final onboarded = ValueNotifier<bool>(ref.read(onboardingStatusProvider));
  ref
    ..listen(onboardingStatusProvider, (_, next) => onboarded.value = next)
    ..onDispose(onboarded.dispose);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: ref.read(initialRouteProvider),
    refreshListenable: onboarded,
    redirect: (context, state) => onboardingRedirect(
      location: state.matchedLocation,
      onboarded: onboarded.value,
    ),
    routes: [
      GoRoute(
        path: Routes.splash,
        pageBuilder: (c, s) =>
            NoTransitionPage<void>(key: s.pageKey, child: const SplashScreen()),
      ),
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (c, s) => fadePage(s, const WelcomeScreen()),
      ),
      GoRoute(
        path: Routes.generating,
        pageBuilder: (c, s) => fadePage(s, const GeneratingScreen()),
      ),
      GoRoute(
        path: Routes.summary,
        pageBuilder: (c, s) => fadePage(s, const PlanSummaryScreen()),
      ),
      GoRoute(
        path: '${Routes.onboarding}/:step',
        redirect: (c, s) {
          final step = int.tryParse(s.pathParameters['step'] ?? '');
          final valid =
              step != null && step >= 1 && step <= Routes.onboardingSteps;
          return valid ? null : Routes.onboardingStep(1);
        },
        pageBuilder: (c, s) => sharedAxisPage(
          s,
          OnboardingStepScreen(step: int.parse(s.pathParameters['step']!)),
        ),
      ),
      StatefulShellRoute(
        builder: (context, state, shell) => shell,
        navigatorContainerBuilder: (context, shell, children) =>
            AppShell(shell: shell, children: children),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                pageBuilder: (c, s) => _tab(s, const HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.workout,
                pageBuilder: (c, s) => _tab(
                  s,
                  const UpcomingTabScreen(
                    title: 'Workout',
                    icon: LucideIcons.dumbbell,
                    message:
                        'Your weekly program, exercise library and live '
                        'workout tracking are built in Phase 6.',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.nutrition,
                pageBuilder: (c, s) => _tab(
                  s,
                  const UpcomingTabScreen(
                    title: 'Nutrition',
                    icon: LucideIcons.salad,
                    message:
                        'Daily targets, meal plans, swaps and your grocery '
                        'list are built in Phase 7.',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.progress,
                pageBuilder: (c, s) => _tab(
                  s,
                  const UpcomingTabScreen(
                    title: 'Progress',
                    icon: LucideIcons.chartLine,
                    message:
                        'Weight, strength and consistency charts appear here '
                        'as you log workouts and weigh-ins.',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                pageBuilder: (c, s) => _tab(s, const ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
      if (isDev)
        GoRoute(
          path: Routes.gallery,
          parentNavigatorKey: rootNavigatorKey,
          pageBuilder: (c, s) => sharedAxisPage(s, const GalleryScreen()),
        ),
    ],
  );
}
