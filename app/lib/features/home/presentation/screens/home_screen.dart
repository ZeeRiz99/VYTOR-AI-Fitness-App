import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/constants/app_images.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_photo_hero.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_split_toggle.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/core/widgets/v_theme_toggle.dart';
import 'package:vytor_ai/features/home/presentation/widgets/home_cards.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';

/// Home dashboard (docs/REQUIREMENTS.md §2.3). Shows only real data:
/// saved targets, logged water and weigh-ins. Workout and meal logging
/// join in Phases 6–7.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.now});

  /// Fixed clock for tests and screenshots.
  final DateTime? now;

  static String greeting(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final split = ref.watch(themeControllerProvider.select((s) => s.split));
    final isDev = ref.watch(envProvider).isDev;
    final name = ref.watch(profileProvider).value?.displayName;
    final plan = ref.watch(savedPlanProvider);
    final clock = now ?? DateTime.now();
    final s = context.spacing;
    final c = context.colors;
    var i = 0;

    return VScreen(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name == null
                        ? greeting(clock)
                        : '${greeting(clock)}, $name',
                    style: context.type.caption,
                  ),
                  SizedBox(height: s.xxs),
                  Semantics(
                    header: true,
                    child: Text('VYTOR AI', style: context.type.h1),
                  ),
                ],
              ),
            ),
            const VThemeButton(),
            SizedBox(width: s.xxs),
            const VSplitToggle(),
          ],
        ).entrance(context, i++),
        SizedBox(height: s.lg),
        VPhotoHero(
          height: 300,
          image: AppImages.hero(split),
          focus: AppImages.heroFocus(split),
          // Large text or narrow screens: shrink to fit, never overflow.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Solid pill: its contrast never depends on the photo.
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: s.sm,
                      vertical: s.xxs + 2,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.sparkles,
                          color: c.onPrimary,
                          size: 14,
                        ),
                        SizedBox(width: s.xxs + 2),
                        Text(
                          split == SplitMode.men
                              ? 'Carbon Volt experience'
                              : 'Coral Bloom experience',
                          style: context.type.caption.copyWith(
                            color: c.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: s.sm),
                Text(
                  'Train Smarter.\nEat Better.\nBecome Stronger.',
                  style: context.type.display.copyWith(color: c.onImage),
                ),
              ],
            ),
          ),
        ).entrance(context, i++),
        SizedBox(height: s.lg),
        ...switch (plan) {
          AsyncData(value: final p?) => [
            DailyRingCard(plan: p).entrance(context, i++),
            SizedBox(height: s.md),
            WaterCard(targetMl: p.targets.waterMl).entrance(context, i++),
            SizedBox(height: s.md),
            TargetsCard(plan: p).entrance(context, i++),
            SizedBox(height: s.md),
            NextMealCard(plan: p, now: clock).entrance(context, i++),
            SizedBox(height: s.md),
            PlanCard(plan: p, now: clock).entrance(context, i++),
            SizedBox(height: s.md),
            WeekCard(plan: p, now: clock).entrance(context, i++),
          ],
          // Local reads take milliseconds: a static gap, not a shimmer.
          AsyncLoading() => [const SizedBox(height: 280)],
          AsyncError() => [
            VCard(
              child: VErrorState(
                message: 'Could not load your plan.',
                onRetry: () => ref.invalidate(savedPlanProvider),
              ),
            ),
          ],
          _ => [
            const VCard(
              child: VEmptyState(
                icon: LucideIcons.clipboardList,
                title: 'Your plan starts with onboarding',
                message:
                    'Your daily targets appear here once your personal plan '
                    'is set up.',
              ),
            ),
          ],
        },
        if (isDev) ...[
          SizedBox(height: s.lg),
          VButton.ghost(
            label: 'Open design gallery',
            icon: LucideIcons.palette,
            onPressed: () => context.push(Routes.gallery),
          ),
        ],
        // Room for the assistant button.
        SizedBox(height: s.xxl),
      ],
    );
  }
}
