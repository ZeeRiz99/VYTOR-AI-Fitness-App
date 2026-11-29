import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/app_router.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_reveal.dart';

class VytorApp extends ConsumerWidget {
  const VytorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeControllerProvider);
    final router = ref.watch(appRouterProvider);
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
          child: ThemeRevealHost(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
