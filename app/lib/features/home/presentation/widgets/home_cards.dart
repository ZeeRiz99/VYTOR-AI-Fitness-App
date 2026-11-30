import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_progress_ring.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';
import 'package:vytor_ai/features/tracking/presentation/log_weight_sheet.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';

String _litres(int ml) => (ml / 1000).toStringAsFixed(1);

/// Card title row with an optional trailing caption.
class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title, {this.icon, this.trailing});

  final String title;
  final IconData? icon;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: context.colors.primary),
          SizedBox(width: s.xs),
        ],
        Expanded(child: Text(title, style: context.type.title)),
        if (trailing != null) Text(trailing!, style: context.type.caption),
      ],
    );
  }
}

/// HOME-2: the daily ring. Only parts with real data are counted (water
/// now; workouts and meals join when they can be logged).
class DailyRingCard extends ConsumerWidget {
  const DailyRingCard({required this.plan, super.key});

  final SavedPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final water = ref.watch(waterTodayProvider).value ?? 0;
    final target = plan.targets.waterMl;
    // Today's workout counts on training days; rest days leave it out.
    final today = ref
        .watch(currentPlanProvider)
        .value
        ?.day(DateTime.now().weekday);
    final workout = today == null || !today.isTraining
        ? null
        : (today.isDone ? 1.0 : 0.0);
    final eaten =
        (ref.watch(foodLogsProvider(dateKey(DateTime.now()))).value ?? const [])
            .fold<double>(0, (a, l) => a + l.kcal);
    final progress = dailyProgress(
      water: water / target,
      workout: workout,
      calories: eaten / plan.targets.calories,
    );
    final pct = (progress * 100).round();
    final s = context.spacing;

    return VCard(
      child: Row(
        children: [
          VProgressRing(
            value: progress,
            size: 96,
            stroke: 10,
            semanticLabel: 'Daily progress $pct percent',
            child: Text('$pct%', style: context.type.h2),
          ),
          SizedBox(width: s.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily progress', style: context.type.title),
                SizedBox(height: s.xxs),
                Text(
                  'Water ${_litres(water)} of ${_litres(target)} L',
                  style: context.type.body,
                ),
                SizedBox(height: s.xxs),
                Text(
                  '${eaten.round()} of ${plan.targets.calories} kcal eaten'
                  ' · ${switch (workout) {
                    null => 'rest day',
                    1.0 => 'workout done',
                    _ => 'workout to do',
                  }}',
                  style: context.type.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// HOME-5: tap = +1 glass (250 ml), long-press = undo the last glass.
class WaterCard extends ConsumerWidget {
  const WaterCard({required this.targetMl, super.key});

  final int targetMl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final water = ref.watch(waterTodayProvider).value ?? 0;
    final repo = ref.read(trackingRepositoryProvider);
    final c = context.colors;
    final s = context.spacing;
    const glass = TrackingRepository.glassMl;
    final goalGlasses = (targetMl / glass).ceil();
    final drunk = water ~/ glass;

    Future<void> undo() async {
      final undone = await repo.undoLastWater();
      if (!context.mounted) return;
      Haptics.toggle();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              undone ? 'Removed one glass' : 'Nothing to undo today',
            ),
          ),
        );
    }

    return Semantics(
      label:
          'Water: ${_litres(water)} of ${_litres(targetMl)} litres. '
          'Double tap to add a glass, long press to undo.',
      button: true,
      excludeSemantics: true,
      child: VCard(
        onTap: () {
          Haptics.setDone();
          unawaited(repo.addWater());
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: () => unawaited(undo()),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(
                'Water',
                icon: LucideIcons.glassWater,
                trailing: '${_litres(water)} / ${_litres(targetMl)} L',
              ),
              SizedBox(height: s.md),
              // One row of glasses, sized to fit the goal.
              LayoutBuilder(
                builder: (context, box) {
                  final gap = s.xxs;
                  final w =
                      ((box.maxWidth - gap * (goalGlasses - 1)) / goalGlasses)
                          .clamp(8.0, 26.0);
                  return Row(
                    children: [
                      for (var i = 0; i < goalGlasses; i++) ...[
                        if (i > 0) SizedBox(width: gap),
                        AnimatedContainer(
                          duration: context.reduceMotion
                              ? Duration.zero
                              : Motion.quick,
                          width: w,
                          height: 34,
                          decoration: BoxDecoration(
                            color: i < drunk ? c.primary : c.track,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                              bottom: Radius.circular(9),
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              SizedBox(height: s.sm),
              Text(
                'Tap to add a glass (250 ml). Long-press to undo.',
                style: context.type.caption,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// HOME-4: calories eaten vs target, protein and macro targets (estimates).
class TargetsCard extends ConsumerWidget {
  const TargetsCard({required this.plan, super.key});

  final SavedPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = plan.targets;
    final logs =
        ref.watch(foodLogsProvider(dateKey(DateTime.now()))).value ?? const [];
    final eatenKcal = logs.fold<double>(0, (a, l) => a + l.kcal);
    final eatenProtein = logs.fold<double>(0, (a, l) => a + l.proteinG);
    final m = macroTargets(t);
    final s = context.spacing;
    final n = NumberFormat.decimalPattern();

    Widget metric(String value, String unit) => Expanded(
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

    Widget macro(String label, int g) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$g g', style: context.type.bodyStrong),
          Text(label, style: context.type.caption),
        ],
      ),
    );

    return VCard(
      gradient: true,
      semanticLabel:
          "Today's targets, estimates: ${t.calories} kilocalories, "
          '${t.proteinG} grams of protein, ${m.carbsG} grams of carbs, '
          '${m.fatG} grams of fat, ${_litres(t.waterMl)} litres of water',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _CardTitle("Today's targets", trailing: 'Estimates'),
          SizedBox(height: s.md),
          Row(
            children: [
              metric(
                n.format(eatenKcal.round()),
                'of ${n.format(t.calories)} kcal',
              ),
              metric('${eatenProtein.round()}', 'of ${t.proteinG} g protein'),
              metric(_litres(t.waterMl), 'L water'),
            ],
          ),
          SizedBox(height: s.md),
          Divider(color: context.colors.border),
          SizedBox(height: s.sm),
          Row(
            children: [
              macro('Protein', m.proteinG),
              macro('Carbs', m.carbsG),
              macro('Fat', m.fatG),
            ],
          ),
          if (t.conservative) ...[
            SizedBox(height: s.sm),
            Text(
              'Maintenance plan. Check it with your doctor or dietitian.',
              style: context.type.caption.copyWith(color: context.colors.text),
            ),
          ],
        ],
      ),
    );
  }
}

/// HOME-3: the training plan. Session details and "Start Workout" arrive
/// with the workout engine.
class PlanCard extends ConsumerWidget {
  const PlanCard({required this.plan, required this.now, super.key});

  final SavedPlan plan;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.spacing;
    final c = context.colors;
    final week = ref.watch(currentPlanProvider).value;
    final today = week?.day(now.weekday);
    final repo = ref.read(workoutRepositoryProvider);

    if (today == null || !today.isTraining) {
      return VCard(
        child: Row(
          children: [
            Icon(LucideIcons.moon, color: c.primary),
            SizedBox(width: s.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rest day', style: context.type.title),
                  Text(
                    'Recovery is part of the plan. An easy walk or light '
                    'stretching helps.',
                    style: context.type.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final names = today.exercises
        .take(3)
        .map((e) => exerciseById[e.exerciseId]!.name)
        .join(', ');
    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(
            "Today's workout",
            icon: LucideIcons.dumbbell,
            trailing: '~${today.row.estMinutes} min',
          ),
          SizedBox(height: s.sm),
          Text(today.row.focus, style: context.type.bodyStrong),
          SizedBox(height: s.xxs),
          Text(
            '${today.exercises.length} exercises: $names'
            '${today.exercises.length > 3 ? '…' : ''}',
            style: context.type.body.copyWith(color: c.muted),
          ),
          SizedBox(height: s.md),
          if (today.isDone)
            Row(
              children: [
                Icon(LucideIcons.circleCheck, color: c.success),
                SizedBox(width: s.xs),
                Text('Done for today', style: context.type.bodyStrong),
              ],
            )
          else
            VButton(
              label: 'Start workout',
              icon: LucideIcons.play,
              onPressed: () async {
                final id = await repo.startSession(
                  dayId: today.row.id,
                  title: today.row.focus,
                );
                if (context.mounted) {
                  unawaited(context.push<void>(Routes.workoutSession(id)));
                }
              },
            ),
        ],
      ),
    );
  }
}

/// HOME-6: next meal with its calorie share.
class NextMealCard extends ConsumerWidget {
  const NextMealCard({required this.plan, required this.now, super.key});

  final SavedPlan plan;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = plan.draft.mealsPerDay;
    final next = nextMeal(now, meals);
    final time = slotTime(next.slot);
    final at = TimeOfDay(hour: time.hour, minute: time.minute).format(context);
    final day = next.tomorrow ? now.add(const Duration(days: 1)) : now;
    final planned = ref
        .watch(currentMealPlanProvider)
        .value
        ?.day(day)
        .where((m) => m.slot == next.slot)
        .firstOrNull;
    final kcal =
        planned?.row.kcal.round() ?? kcalPerMeal(plan.targets.calories, meals);
    final s = context.spacing;
    return VCard(
      onTap: () => context.go(Routes.nutrition),
      child: Row(
        children: [
          Icon(LucideIcons.utensils, color: context.colors.primary),
          SizedBox(width: s.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  next.tomorrow ? 'Next meal · tomorrow' : 'Next meal',
                  style: context.type.caption,
                ),
                Text(
                  planned?.recipe.name ?? '${next.slot.label} at $at',
                  style: context.type.bodyStrong,
                ),
                if (planned != null)
                  Text(
                    '${next.slot.label} at $at',
                    style: context.type.caption,
                  ),
              ],
            ),
          ),
          Text('≈ $kcal kcal', style: context.type.bodyStrong),
        ],
      ),
    );
  }
}

/// HOME-6/7: weekly goal + one rule-based insight, plus quick weigh-in.
class WeekCard extends ConsumerWidget {
  const WeekCard({required this.plan, required this.now, super.key});

  final SavedPlan plan;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.spacing;
    final c = context.colors;
    final water = ref.watch(waterTodayProvider).value ?? 0;
    final weighIns = ref.watch(weighInsProvider).value ?? const [];
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final goal = plan.split.daysPerWeek;
    final done = ref.watch(sessionsThisWeekProvider).value ?? 0;

    final insight = dashboardInsight(
      now: now,
      waterMl: water,
      waterTargetMl: plan.targets.waterMl,
      weighIns: weighIns,
      formatKg: (kg) => Units.formatWeight(kg, unit),
    );

    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle('This week', trailing: '$done of $goal sessions'),
          SizedBox(height: s.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: (done / goal).clamp(0, 1).toDouble(),
              minHeight: 8,
              color: c.primary,
              backgroundColor: c.track,
            ),
          ),
          SizedBox(height: s.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.lightbulb, size: 20, color: c.primary),
              SizedBox(width: s.xs),
              Expanded(child: Text(insight, style: context.type.body)),
            ],
          ),
          SizedBox(height: s.md),
          VButton.secondary(
            label: 'Log weight',
            icon: LucideIcons.scale,
            onPressed: () => unawaited(showLogWeightSheet(context)),
          ),
        ],
      ),
    );
  }
}
