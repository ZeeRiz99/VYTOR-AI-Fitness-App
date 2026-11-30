import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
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
import 'package:vytor_ai/features/profile/data/profile_repository.dart';

/// Home header + hero. The dashboard (rings, macros, water…) is built in
/// Phase 5 from real user data; until then this screen shows no stats.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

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
    final s = context.spacing;
    final c = context.colors;

    return VScreen(
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(greeting(DateTime.now()), style: context.type.caption),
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
        ).entrance(context, 0),
        SizedBox(height: s.lg),
        VPhotoHero(
          image: AppImages.hero(split),
          focus: AppImages.heroFocus(split),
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
                      Icon(LucideIcons.sparkles, color: c.onPrimary, size: 14),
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
        ).entrance(context, 1),
        SizedBox(height: s.lg),
        const _TargetsCard().entrance(context, 2),
        if (isDev) ...[
          SizedBox(height: s.lg),
          VButton.secondary(
            label: 'Open design gallery',
            icon: LucideIcons.palette,
            onPressed: () => context.push(Routes.gallery),
          ).entrance(context, 3),
        ],
      ],
    );
  }
}

/// Today's estimated targets from the saved profile. The full dashboard
/// (rings, logging, today's workout) is built in Phase 5.
class _TargetsCard extends ConsumerWidget {
  const _TargetsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final targets = ref.watch(currentTargetsProvider);
    final s = context.spacing;
    final c = context.colors;

    return switch (targets) {
      AsyncData(value: final t?) => VCard(
        gradient: true,
        semanticLabel:
            "Today's targets, estimates: ${t.calories} kilocalories, "
            '${t.proteinG} grams of protein, '
            '${(t.waterMl / 1000).toStringAsFixed(1)} litres of water',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text("Today's targets", style: context.type.title),
                ),
                Text('Estimates', style: context.type.caption),
              ],
            ),
            SizedBox(height: s.md),
            Row(
              children: [
                _HomeMetric(
                  value: NumberFormat.decimalPattern().format(t.calories),
                  unit: 'kcal',
                ),
                _HomeMetric(value: '${t.proteinG}', unit: 'g protein'),
                _HomeMetric(
                  value: (t.waterMl / 1000).toStringAsFixed(1),
                  unit: 'L water',
                ),
              ],
            ),
            if (t.conservative) ...[
              SizedBox(height: s.sm),
              Text(
                'Maintenance plan. Check it with your doctor or dietitian.',
                style: context.type.caption.copyWith(color: c.text),
              ),
            ],
          ],
        ),
      ),
      AsyncLoading() => const VSkeleton(height: 132),
      _ => const VCard(
        child: VEmptyState(
          icon: LucideIcons.clipboardList,
          title: 'Your plan starts with onboarding',
          message:
              'Your daily targets appear here once your personal plan is '
              'set up.',
        ),
      ),
    };
  }
}

class _HomeMetric extends StatelessWidget {
  const _HomeMetric({required this.value, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: context.type.metric),
          ),
          Text(unit, style: context.type.caption),
        ],
      ),
    );
  }
}
