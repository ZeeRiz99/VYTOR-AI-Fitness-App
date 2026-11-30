// Long interpolated UI strings read better unsplit.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/nutrition/presentation/widgets/food_search_sheet.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart'
    show mondayOf;
import 'package:vytor_ai/features/workout/presentation/widgets/workout_widgets.dart'
    show weekdayLong, weekdayShort;

/// Nutrition tab: the day's plan, what's eaten, and the diary (NUT-3..9).
class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  late final DateTime _today = DateUtils.dateOnly(widget.now ?? DateTime.now());
  late DateTime _day = _today;

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(currentMealPlanProvider);
    final targets = ref.watch(savedPlanProvider).value?.targets;
    final logs = ref.watch(foodLogsProvider(dateKey(_day))).value ?? const [];
    final s = context.spacing;
    final monday = mondayOf(_today);

    return VScreen(
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Nutrition', style: context.type.h1),
              ),
            ),
            IconButton(
              tooltip: 'Grocery list',
              icon: const Icon(LucideIcons.shoppingCart),
              onPressed: () => unawaited(context.push<void>(Routes.grocery)),
            ),
          ],
        ).entrance(context, 0),
        SizedBox(height: s.md),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: _DayChip(
                  label: weekdayShort[i],
                  date: monday.add(Duration(days: i)),
                  selected: DateUtils.isSameDay(
                    monday.add(Duration(days: i)),
                    _day,
                  ),
                  isToday: DateUtils.isSameDay(
                    monday.add(Duration(days: i)),
                    _today,
                  ),
                  onTap: () =>
                      setState(() => _day = monday.add(Duration(days: i))),
                ),
              ),
          ],
        ).entrance(context, 1),
        SizedBox(height: s.md),
        ...switch (plan) {
          AsyncData(value: final p?) when targets != null => [
            _TotalsCard(
              targetKcal: targets.calories,
              proteinTarget: targets.proteinG,
              macros: macroTargets(targets),
              logs: logs,
              isToday: DateUtils.isSameDay(_day, _today),
              dayName: weekdayLong[_day.weekday - 1],
            ),
            SizedBox(height: s.md),
            if (DateUtils.isSameDay(_day, _today)) ...[
              _WaterRow(targetMl: targets.waterMl),
              SizedBox(height: s.md),
            ],
            Text('Meals', style: context.type.title),
            SizedBox(height: s.xs),
            for (final m in p.day(_day)) ...[
              _MealTile(meal: m, eaten: logs.any((l) => l.mealId == m.row.id)),
              SizedBox(height: s.xs),
            ],
            if (p.day(_day).isEmpty)
              Text(
                'No meals planned for this day.',
                style: context.type.caption,
              ),
            SizedBox(height: s.md),
            Row(
              children: [
                Expanded(child: Text('Also eaten', style: context.type.title)),
                TextButton.icon(
                  onPressed: () => unawaited(
                    showFoodSearchSheet(context, dayKey: dateKey(_day)),
                  ),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text('Add food'),
                ),
              ],
            ),
            for (final l in logs.where((l) => l.mealId == null))
              _LogTile(log: l),
            if (!logs.any((l) => l.mealId == null))
              Text(
                'Snacks or meals outside your plan. Search 165 foods or add your own.',
                style: context.type.caption,
              ),
          ],
          AsyncError() => [
            VCard(
              child: VErrorState(
                message: 'Could not build your meal plan.',
                onRetry: () => ref.invalidate(currentMealPlanProvider),
              ),
            ),
          ],
          AsyncData() => [
            const VCard(
              child: VEmptyState(
                icon: LucideIcons.salad,
                title: 'No meal plan yet',
                message: 'Finish onboarding to get your weekly meal plan.',
              ),
            ),
          ],
          _ => [const SizedBox(height: 300)],
        },
        SizedBox(height: s.xxl),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.label,
    required this.date,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: weekdayLong[date.weekday - 1],
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          Haptics.toggle();
          onTap();
        },
        child: AnimatedContainer(
          duration: context.reduceMotion ? Duration.zero : Motion.quick,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.primary : c.surface,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            border: Border.all(
              color: isToday && !selected ? c.primary : c.border,
              width: isToday && !selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: context.type.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? c.onPrimary : c.text,
                ),
              ),
              Text(
                '${date.day}',
                style: context.type.bodyStrong.copyWith(
                  color: selected ? c.onPrimary : c.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({
    required this.targetKcal,
    required this.proteinTarget,
    required this.macros,
    required this.logs,
    required this.isToday,
    required this.dayName,
  });

  final int targetKcal;
  final int proteinTarget;
  final MacroTargets macros;
  final List<FoodLogRow> logs;
  final bool isToday;
  final String dayName;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final c = context.colors;
    final kcal = logs.fold<double>(0, (a, l) => a + l.kcal);
    final protein = logs.fold<double>(0, (a, l) => a + l.proteinG);
    final carbs = logs.fold<double>(0, (a, l) => a + l.carbsG);
    final fat = logs.fold<double>(0, (a, l) => a + l.fatG);
    final left = targetKcal - kcal;

    Widget bar(String label, double value, int target) => Padding(
      padding: EdgeInsets.only(top: s.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: context.type.caption)),
              Text(
                '${value.round()} / $target g',
                style: context.type.caption.copyWith(color: c.text),
              ),
            ],
          ),
          SizedBox(height: s.xxs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: target == 0 ? 0 : (value / target).clamp(0, 1).toDouble(),
              minHeight: 6,
              color: c.primary,
              backgroundColor: c.track,
            ),
          ),
        ],
      ),
    );

    return VCard(
      gradient: true,
      semanticLabel:
          '${isToday ? 'Today' : dayName}: ${kcal.round()} of $targetKcal kilocalories eaten, estimates',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isToday ? 'Today' : dayName,
                  style: context.type.title,
                ),
              ),
              Text('Estimates', style: context.type.caption),
            ],
          ),
          SizedBox(height: s.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${kcal.round()}', style: context.type.metric),
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 6),
                child: Text('/ $targetKcal kcal', style: context.type.caption),
              ),
              const Spacer(),
              Text(
                left >= 0 ? '${left.round()} left' : '${(-left).round()} over',
                style: context.type.bodyStrong,
              ),
            ],
          ),
          SizedBox(height: s.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: (kcal / targetKcal).clamp(0, 1).toDouble(),
              minHeight: 10,
              color: c.primary,
              backgroundColor: c.track,
            ),
          ),
          bar('Protein', protein, macros.proteinG),
          bar('Carbs', carbs, macros.carbsG),
          bar('Fat', fat, macros.fatG),
        ],
      ),
    );
  }
}

class _WaterRow extends ConsumerWidget {
  const _WaterRow({required this.targetMl});

  final int targetMl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final water = ref.watch(waterTodayProvider).value ?? 0;
    final s = context.spacing;
    return VCard(
      child: Row(
        children: [
          Icon(LucideIcons.glassWater, color: context.colors.primary),
          SizedBox(width: s.sm),
          Expanded(
            child: Text(
              'Water ${(water / 1000).toStringAsFixed(1)} of ${(targetMl / 1000).toStringAsFixed(1)} L',
              style: context.type.bodyStrong,
            ),
          ),
          IconButton(
            tooltip: 'Remove a glass',
            icon: const Icon(LucideIcons.minus),
            onPressed: water == 0
                ? null
                : () => unawaited(
                    ref.read(trackingRepositoryProvider).undoLastWater(),
                  ),
          ),
          IconButton(
            tooltip: 'Add a glass',
            icon: const Icon(LucideIcons.plus),
            onPressed: () {
              Haptics.setDone();
              unawaited(ref.read(trackingRepositoryProvider).addWater());
            },
          ),
        ],
      ),
    );
  }
}

class _MealTile extends ConsumerWidget {
  const _MealTile({required this.meal, required this.eaten});

  final MealView meal;
  final bool eaten;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = context.spacing;
    final repo = ref.read(nutritionRepositoryProvider);
    return VCard(
      onTap: () =>
          unawaited(context.push<void>(Routes.mealDetail(meal.row.id))),
      padding: EdgeInsets.fromLTRB(s.md, s.sm, s.xs, s.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.slot.label, style: context.type.caption),
                Text(meal.recipe.name, style: context.type.bodyStrong),
                Text(
                  '${meal.row.kcal.round()} kcal · ${meal.row.proteinG.round()} g protein',
                  style: context.type.caption,
                ),
              ],
            ),
          ),
          Semantics(
            label: eaten ? 'Eaten. Double tap to undo' : 'Mark as eaten',
            button: true,
            excludeSemantics: true,
            child: IconButton(
              icon: Icon(
                eaten ? LucideIcons.circleCheck : LucideIcons.circle,
                color: eaten ? c.primary : c.muted,
                size: 28,
              ),
              onPressed: () {
                Haptics.toggle();
                unawaited(
                  eaten ? repo.unlogMeal(meal.row.id) : repo.logMeal(meal),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LogTile extends ConsumerWidget {
  const _LogTile({required this.log});

  final FoodLogRow log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(log.name, style: context.type.body),
      subtitle: Text(
        '${log.grams.round()} g · ${log.kcal.round()} kcal · ${log.proteinG.round()} g protein',
        style: context.type.caption,
      ),
      trailing: IconButton(
        tooltip: 'Remove ${log.name}',
        icon: const Icon(LucideIcons.trash2),
        onPressed: () =>
            unawaited(ref.read(nutritionRepositoryProvider).deleteLog(log.id)),
      ),
    );
  }
}
