import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/constants/app_images.dart';
import 'package:vytor_ai/core/router/app_router.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_reveal.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/reminders/data/reminder_repository.dart';

class VytorApp extends ConsumerWidget {
  const VytorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeControllerProvider);
    final router = ref.watch(appRouterProvider);
    // Starts optional account sync (no-op when signed out), and re-plans
    // reminders (a new week may have new training days).
    ref
      ..read(accountControllerProvider)
      ..read(reminderStartupProvider);
    return MaterialApp.router(
      title: 'VYTOR AI',
      debugShowCheckedModeBanner: false,
      theme: themeFor(settings.split, Brightness.light),
      darkTheme: themeFor(settings.split, Brightness.dark),
      themeMode: settings.themeMode,
      themeAnimationDuration: Motion.themeCrossFade,
      themeAnimationCurve: Curves.easeOut,
      routerConfig: router,
      builder: (context, child) {
        final isDark = context.colors.isDark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value:
              (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                  .copyWith(
                    statusBarColor: context.colors.bg.withValues(alpha: 0),
                    systemNavigationBarColor: context.colors.surface,
                  ),
          child: _PrecacheImages(
            child: ThemeRevealHost(child: child ?? const SizedBox.shrink()),
          ),
        );
      },
    );
  }
}

/// Decodes the Split hero photos once at start-up, so switching Men/Women
/// never shows an empty frame while a photo loads.
class _PrecacheImages extends StatefulWidget {
  const _PrecacheImages({required this.child});

  final Widget child;

  @override
  State<_PrecacheImages> createState() => _PrecacheImagesState();
}

class _PrecacheImagesState extends State<_PrecacheImages> {
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_done) return;
    _done = true;
    unawaited(AppImages.precacheHeroes(context));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
