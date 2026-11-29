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

NoTransitionPage<void> _tab(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final isDev = ref.watch(envProvider).isDev;
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.home,
    // Onboarding redirect guard (no profile → /welcome) arrives in Phase 4.
    routes: [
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
