// Long interpolated UI strings read better unsplit.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/nutrition/domain/meal_engine.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';

/// Meal detail (NUT-4) with swap (NUT-5).
class MealDetailScreen extends ConsumerWidget {
  const MealDetailScreen({required this.mealId, super.key});

  final String mealId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(currentMealPlanProvider).value;
    final meal = plan?.all.where((m) => m.row.id == mealId).firstOrNull;
    final s = context.spacing;
    final c = context.colors;
    if (meal == null) return Scaffold(appBar: AppBar());
    final logs =
        ref.watch(foodLogsProvider(meal.row.dayDate)).value ?? const [];
    final eaten = logs.any((l) => l.mealId == meal.row.id);
    final repo = ref.read(nutritionRepositoryProvider);

    Widget stat(String v, String label) => Expanded(
      child: Column(
        children: [
          Text(v, style: context.type.title),
          Text(label, style: context.type.caption),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(meal.slot.label)),
      body: VScreen(
        children: [
          Text(meal.recipe.name, style: context.type.h1),
          SizedBox(height: s.xxs),
          Text(
            '${meal.recipe.prepMinutes} min'
            '${meal.recipe.cuisine != null ? ' · ${meal.recipe.cuisine!.label}' : ''}'
            '${meal.row.swappedFromRecipeId != null ? ' · swapped' : ''}',
            style: context.type.caption,
          ),
          SizedBox(height: s.md),
          VCard(
            gradient: true,
            child: Column(
              children: [
                Row(
                  children: [
                    stat('${meal.row.kcal.round()}', 'kcal'),
                    stat('${meal.row.proteinG.round()} g', 'protein'),
                    stat('${meal.row.carbsG.round()} g', 'carbs'),
                    stat('${meal.row.fatG.round()} g', 'fat'),
                  ],
                ),
                SizedBox(height: s.xs),
                Text(
                  'Estimates, computed from USDA values for each ingredient.',
                  style: context.type.caption,
                ),
              ],
            ),
          ),
          SizedBox(height: s.lg),
          Text('Ingredients', style: context.type.title),
          SizedBox(height: s.xs),
          for (final it in meal.items)
            Padding(
              padding: EdgeInsets.symmetric(vertical: s.xxs),
              child: Row(
                children: [
                  Expanded(child: Text(it.food.name, style: context.type.body)),
                  Text(portionLabel(it), style: context.type.bodyStrong),
                ],
              ),
            ),
          SizedBox(height: s.lg),
          Text('Steps', style: context.type.title),
          SizedBox(height: s.xs),
          for (final (i, step) in meal.recipe.steps.indexed)
            Padding(
              padding: EdgeInsets.only(bottom: s.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text('${i + 1}.', style: context.type.bodyStrong),
                  ),
                  Expanded(child: Text(step, style: context.type.body)),
                ],
              ),
            ),
          SizedBox(height: s.lg),
          VButton(
            label: eaten ? 'Eaten ✓ (tap to undo)' : 'Mark as eaten',
            icon: eaten ? LucideIcons.undo2 : LucideIcons.check,
            onPressed: () {
              Haptics.toggle();
              unawaited(
                eaten ? repo.unlogMeal(meal.row.id) : repo.logMeal(meal),
              );
            },
          ),
          SizedBox(height: s.xs),
          VButton.secondary(
            label: 'Swap meal',
            icon: LucideIcons.repeat,
            onPressed: () => unawaited(_swap(context, ref, meal)),
          ),
          SizedBox(height: s.sm),
          Row(
            children: [
              Icon(LucideIcons.shieldCheck, size: 16, color: c.muted),
              SizedBox(width: s.xs),
              Expanded(
                child: Text(
                  'Swaps keep calories within 10 % and never include your allergies, intolerances or excluded foods.',
                  style: context.type.caption,
                ),
              ),
            ],
          ),
          SizedBox(height: s.xl),
        ],
      ),
    );
  }

  Future<void> _swap(BuildContext context, WidgetRef ref, MealView meal) async {
    final draft = await ref.read(profileRepositoryProvider).loadDraft();
    if (draft == null || !context.mounted) return;
    final options = swapOptions(meal.planned, mealPrefsFrom(draft));
    final picked = await showModalBottomSheet<PlannedMeal>(
      context: context,
      builder: (context) {
        final s = context.spacing;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.fromLTRB(s.md, 0, s.md, s.lg),
            children: [
              Text(
                'Swap ${meal.slot.label.toLowerCase()}',
                style: context.type.h2,
              ),
              SizedBox(height: s.sm),
              if (options.isEmpty)
                Text(
                  'No other meal fits this slot within 10 % and your restrictions.',
                  style: context.type.body,
                ),
              for (final o in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(o.recipe.name, style: context.type.bodyStrong),
                  subtitle: Text(
                    '${o.macros.kcal.round()} kcal · ${o.macros.proteinG.round()} g protein · ${o.recipe.prepMinutes} min',
                    style: context.type.caption,
                  ),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => Navigator.of(context).pop(o),
                ),
            ],
          ),
        );
      },
    );
    if (picked != null) {
      await ref.read(nutritionRepositoryProvider).swapMeal(meal.row.id, picked);
    }
  }
}

/// Grocery list for this week (NUT-7).
class GroceryScreen extends ConsumerWidget {
  const GroceryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(currentMealPlanProvider);
    final plan = async.value;
    final s = context.spacing;
    final c = context.colors;
    if (async.isLoading && plan == null) {
      return Scaffold(appBar: AppBar(title: const Text('Grocery list')));
    }
    if (plan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Grocery list')),
        body: const VScreen(
          children: [
            VCard(
              child: VEmptyState(
                icon: LucideIcons.shoppingCart,
                title: 'No meal plan yet',
                message: 'Your grocery list is built from your weekly meals.',
              ),
            ),
          ],
        ),
      );
    }
    final weekKey = plan.plan.weekStart;
    final checked = ref.watch(groceryChecksProvider(weekKey)).value ?? const {};
    final list = groceryList(plan.all.map((m) => m.planned));
    final repo = ref.read(nutritionRepositoryProvider);
    final total = list.values.fold<int>(0, (a, l) => a + l.length);

    return Scaffold(
      appBar: AppBar(title: const Text('Grocery list')),
      body: VScreen(
        children: [
          Text(
            'Everything for this week’s meals · ${checked.length} of $total ticked',
            style: context.type.caption,
          ),
          SizedBox(height: s.md),
          for (final MapEntry(key: cat, value: lines) in list.entries) ...[
            Text(cat.label, style: context.type.title),
            SizedBox(height: s.xxs),
            VCard(
              padding: EdgeInsets.symmetric(horizontal: s.xs, vertical: s.xxs),
              // List tiles need a Material to paint their ink on the card.
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  children: [
                    for (final l in lines)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: s.xs),
                        value: checked.contains(l.food.id),
                        activeColor: c.primary,
                        checkColor: c.onPrimary,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          l.food.name,
                          style: context.type.body.copyWith(
                            decoration: checked.contains(l.food.id)
                                ? TextDecoration.lineThrough
                                : null,
                            color: checked.contains(l.food.id)
                                ? c.muted
                                : c.text,
                          ),
                        ),
                        secondary: Text(
                          l.amount,
                          style: context.type.bodyStrong,
                        ),
                        onChanged: (v) => unawaited(
                          repo.setGroceryChecked(
                            weekKey,
                            l.food.id,
                            checked: v ?? false,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: s.md),
          ],
          Text(
            'Amounts are estimates for planned portions; round up to pack sizes.',
            style: context.type.caption,
          ),
          SizedBox(height: s.xl),
        ],
      ),
    );
  }
}
