import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';

/// Animated splash (APP-1): the wordmark, then onboarding or Home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const duration = Duration(milliseconds: 1300);
  static const reducedDuration = Duration(milliseconds: 400);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer ??= Timer(
      context.reduceMotion
          ? SplashScreen.reducedDuration
          : SplashScreen.duration,
      () {
        if (!mounted) return;
        final onboarded = ref.read(onboardingStatusProvider);
        context.go(onboarded ? Routes.home : Routes.welcome);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final reduce = context.reduceMotion;
    final word = context.type.display.copyWith(fontSize: 44, letterSpacing: 2);

    Widget logo = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('VYTOR', style: word),
        const SizedBox(width: 10),
        Text('AI', style: word.copyWith(color: c.primary)),
      ],
    );
    if (!reduce) {
      logo = logo
          .animate()
          .fadeIn(duration: 500.ms, curve: Motion.enter)
          .scaleXY(begin: 0.92, end: 1, duration: 700.ms, curve: Motion.enter);
    }

    Widget bar = Container(
      width: 64,
      height: 4,
      decoration: BoxDecoration(
        color: c.primary,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    if (!reduce) {
      bar = bar
          .animate(delay: 350.ms)
          .scaleX(begin: 0, end: 1, duration: 600.ms, curve: Motion.reveal);
    }

    return Scaffold(
      body: Semantics(
        label: 'VYTOR AI',
        excludeSemantics: true,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [logo, const SizedBox(height: 16), bar],
          ),
        ),
      ),
    );
  }
}
