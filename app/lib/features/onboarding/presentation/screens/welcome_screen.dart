import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/constants/app_images.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_theme_toggle.dart';

/// Welcome (ONB-1): full-bleed photo, headline and Get Started.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final split = ref.watch(themeControllerProvider.select((s) => s.split));
    final c = context.colors;
    final s = context.spacing;
    final gutter = s.gutter(MediaQuery.sizeOf(context).width);
    final onImage = c.onImage;

    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: context.reduceMotion ? Duration.zero : Motion.entrance,
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: Image.asset(
              AppImages.card(split),
              key: ValueKey(split),
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          // Stronger than the card scrim: text runs much taller here.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.3, 0.6, 1],
                colors: [
                  Color(0x66000000),
                  Color(0x14000000),
                  Color(0xC7000000),
                  Color(0xF2000000),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(gutter, s.xs, gutter, s.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'VYTOR',
                            style: context.type.title.copyWith(
                              color: onImage,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'AI',
                            style: context.type.title.copyWith(
                              color: c.isDark ? c.primary : onImage,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          IconTheme.merge(
                            data: IconThemeData(color: onImage),
                            child: const VThemeButton(),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Semantics(
                        header: true,
                        child: Text(
                          'Your Fitness Journey Starts Here.',
                          style: context.type.display.copyWith(
                            color: onImage,
                            fontSize: 38,
                            height: 44 / 38,
                          ),
                        ),
                      ).entrance(context, 0),
                      SizedBox(height: s.sm),
                      Text(
                        'Workouts and meals built around your body, goals '
                        'and schedule.',
                        style: context.type.body.copyWith(color: onImage),
                      ).entrance(context, 1),
                      SizedBox(height: s.xl),
                      VButton(
                        label: 'Get Started',
                        icon: LucideIcons.arrowRight,
                        onPressed: () => unawaited(
                          context.push<void>(Routes.onboardingStep(1)),
                        ),
                      ).entrance(context, 2),
                      SizedBox(height: s.sm),
                      Center(
                        child: Text(
                          'About 3 minutes · Works offline',
                          style: context.type.caption.copyWith(color: onImage),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
