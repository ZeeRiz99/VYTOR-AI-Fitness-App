import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/haptics.dart';

/// Bottom-nav shell: Home · Workout · Nutrition · Progress · Profile.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, required this.children, super.key});

  final StatefulNavigationShell shell;

  /// One navigator per tab, kept alive (each tab keeps its own stack).
  final List<Widget> children;

  static const destinations = [
    NavigationDestination(icon: Icon(LucideIcons.house), label: 'Home'),
    NavigationDestination(icon: Icon(LucideIcons.dumbbell), label: 'Workout'),
    NavigationDestination(icon: Icon(LucideIcons.salad), label: 'Nutrition'),
    NavigationDestination(icon: Icon(LucideIcons.chartLine), label: 'Progress'),
    NavigationDestination(icon: Icon(LucideIcons.circleUser), label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // APP-6: assistant on Home, Workout and Nutrition.
    final showAssistant = shell.currentIndex <= 2;
    return Scaffold(
      body: _FadeThroughStack(index: shell.currentIndex, children: children),
      floatingActionButton: showAssistant
          ? FloatingActionButton(
              tooltip: 'AI assistant',
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              shape: const CircleBorder(),
              elevation: 2,
              onPressed: () {
                Haptics.toggle();
                unawaited(context.push<void>(Routes.assistant));
              },
              child: const Icon(LucideIcons.sparkles),
            )
          : null,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          destinations: destinations,
          onDestinationSelected: (i) {
            Haptics.toggle();
            // Tapping the current tab again pops it back to its root.
            shell.goBranch(i, initialLocation: i == shell.currentIndex);
          },
        ),
      ),
    );
  }
}

/// Keeps every visited tab alive (like IndexedStack) but fades between
/// them. Hidden tabs don't animate, paint or receive taps / semantics.
class _FadeThroughStack extends StatelessWidget {
  const _FadeThroughStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final duration = context.reduceMotion ? Duration.zero : Motion.quick;
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          IgnorePointer(
            ignoring: i != index,
            // The fade must sit OUTSIDE TickerMode: a muted ticker would
            // freeze the fade itself and leave the old tab visible.
            child: AnimatedOpacity(
              opacity: i == index ? 1 : 0,
              duration: duration,
              curve: Motion.enter,
              child: TickerMode(enabled: i == index, child: children[i]),
            ),
          ),
      ],
    );
  }
}
