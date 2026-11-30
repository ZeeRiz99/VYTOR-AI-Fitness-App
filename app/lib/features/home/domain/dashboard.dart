import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';

/// Pure dashboard rules (docs/REQUIREMENTS.md §2.3). No widgets, no I/O.

/// Daily ring (HOME-2): workout 40 %, calories 30 %, water 30 %. Parts the
/// user can't log yet are passed as null and left out; the remaining
/// weights are scaled up, so the ring never counts data that doesn't exist.
double dailyProgress({
  required double water,
  double? workout,
  double? calories,
}) {
  final parts = <(double, double)>[
    if (workout != null) (workout, 0.4),
    if (calories != null) (calories, 0.3),
    (water, 0.3),
  ];
  final total = parts.fold<double>(0, (sum, p) => sum + p.$2);
  final done = parts.fold<double>(0, (sum, p) => sum + p.$1.clamp(0, 1) * p.$2);
  return done / total;
}

/// Grams of each macro for a calorie target.
typedef MacroTargets = ({int proteinG, int carbsG, int fatG});

/// Protein from the targets, fat at 28 % of calories, carbs the rest.
MacroTargets macroTargets(EnergyTargets t) {
  final fat = (t.calories * 0.28 / 9).round();
  final carbs = math.max(
    0,
    ((t.calories - t.proteinG * 4 - fat * 9) / 4).round(),
  );
  return (proteinG: t.proteinG, carbsG: carbs, fatG: fat);
}

typedef MealSlot = ({String name, int hour, int minute});

/// Default meal times for 3–5 meals a day.
List<MealSlot> mealSlots(int mealsPerDay) => [
  (name: 'Breakfast', hour: 8, minute: 0),
  if (mealsPerDay >= 5) (name: 'Morning snack', hour: 10, minute: 30),
  (name: 'Lunch', hour: 13, minute: 0),
  if (mealsPerDay >= 4) (name: 'Afternoon snack', hour: 16, minute: 0),
  (name: 'Dinner', hour: 19, minute: 30),
];

/// The next meal after [now] (HOME-6), or tomorrow's breakfast after dinner.
({MealSlot slot, bool tomorrow}) nextMeal(DateTime now, int mealsPerDay) {
  final slots = mealSlots(mealsPerDay);
  for (final s in slots) {
    if (now.hour < s.hour || (now.hour == s.hour && now.minute < s.minute)) {
      return (slot: s, tomorrow: false);
    }
  }
  return (slot: slots.first, tomorrow: true);
}

/// Calories per meal, split evenly and rounded to 10.
int kcalPerMeal(int calories, int mealsPerDay) =>
    (calories / mealsPerDay / 10).round() * 10;

/// One weigh-in.
typedef WeighIn = ({DateTime date, double kg});

/// One short insight from real data (HOME-7). Rules in priority order:
/// water goal reached → weight trend (≥ 2 weigh-ins over ≥ 7 days) →
/// no weigh-in for 7 days → low water in the afternoon → water so far.
String dashboardInsight({
  required DateTime now,
  required int waterMl,
  required int waterTargetMl,
  required List<WeighIn> weighIns,
  String Function(double kg)? formatKg,
}) {
  String fmtL(int ml) => (ml / 1000).toStringAsFixed(1);
  final kg = formatKg ?? (v) => '${v.toStringAsFixed(1)} kg';

  if (waterMl >= waterTargetMl) {
    return 'Water goal reached today. Nice work.';
  }

  final sorted = [...weighIns]..sort((a, b) => a.date.compareTo(b.date));
  if (sorted.length >= 2) {
    final first = sorted.first;
    final last = sorted.last;
    if (last.date.difference(first.date).inDays >= 7) {
      final diff = last.kg - first.kg;
      final since = DateFormat('d MMM').format(first.date);
      if (diff.abs() < 0.3) return 'Weight steady since $since.';
      return diff < 0
          ? 'Down ${kg(-diff)} since $since.'
          : 'Up ${kg(diff)} since $since.';
    }
  }

  final today = DateTime(now.year, now.month, now.day);
  final lastDate = sorted.isEmpty ? null : sorted.last.date;
  if (lastDate == null || today.difference(lastDate).inDays >= 7) {
    return sorted.isEmpty
        ? 'Log your first weigh-in so your progress has a starting point.'
        : 'No weigh-in this week. A quick one keeps your targets accurate.';
  }

  if (now.hour >= 15 && waterMl < waterTargetMl / 2) {
    return "You're at ${fmtL(waterMl)} of ${fmtL(waterTargetMl)} L water. "
        'A glass now helps.';
  }
  return 'Water so far: ${fmtL(waterMl)} of ${fmtL(waterTargetMl)} L.';
}

/// Local calendar date as `yyyy-mm-dd` (the `measured_on` format).
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
