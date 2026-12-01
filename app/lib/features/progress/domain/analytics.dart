import 'dart:math' as math;

import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/workout/domain/progression.dart';

/// Pure progress analytics over logged data only. Nothing here guesses:
/// a chart with no data says so instead of drawing zeros as facts.

/// A finished workout session.
typedef SessionStat = ({
  DateTime startedAt,
  int minutes,
  double volumeKg,
  int sets,
});

/// One logged set, for strength trends.
typedef SetStat = ({
  String exerciseId,
  DateTime loggedAt,
  int reps,
  double? weightKg,
});

/// A planned training day and whether it was done.
typedef PlannedDay = ({DateTime date, bool training, bool done});

/// A day's eaten calories against that week's target.
typedef IntakeDay = ({DateTime date, double kcal, int targetKcal});

/// Training per week (Monday start), oldest first.
typedef WeekStat = ({
  DateTime weekStart,
  int sessions,
  int minutes,
  double volumeKg,
});

DateTime mondayOf(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - 1));
}

/// The last [weeks] weeks up to and including this week, empty weeks too
/// (a gap in training is real information).
List<WeekStat> weeklyTraining(
  List<SessionStat> sessions, {
  required DateTime now,
  int weeks = 8,
}) {
  final thisWeek = mondayOf(now);
  final starts = [
    for (var i = weeks - 1; i >= 0; i--)
      DateTime(thisWeek.year, thisWeek.month, thisWeek.day - 7 * i),
  ];
  return [
    for (final start in starts)
      () {
        final end = DateTime(start.year, start.month, start.day + 7);
        final inWeek = sessions.where(
          (s) => !s.startedAt.isBefore(start) && s.startedAt.isBefore(end),
        );
        return (
          weekStart: start,
          sessions: inWeek.length,
          minutes: inWeek.fold(0, (sum, s) => sum + s.minutes),
          volumeKg: inWeek.fold<double>(0, (sum, s) => sum + s.volumeKg),
        );
      }(),
  ];
}

/// Trailing average over the previous [days] calendar days of weigh-ins,
/// one point per weigh-in. Smooths daily water swings.
List<WeighIn> weightTrend(List<WeighIn> weighIns, {int days = 7}) {
  final sorted = [...weighIns]..sort((a, b) => a.date.compareTo(b.date));
  return [
    for (final w in sorted)
      () {
        final from = w.date.subtract(Duration(days: days - 1));
        final window = sorted.where(
          (x) => !x.date.isBefore(from) && !x.date.isAfter(w.date),
        );
        final avg =
            window.fold<double>(0, (sum, x) => sum + x.kg) / window.length;
        return (date: w.date, kg: double.parse(avg.toStringAsFixed(2)));
      }(),
  ];
}

/// Best estimated 1RM per session day for [exerciseId] (weighted sets of
/// 1–10 reps only), oldest first. An estimate, labelled in the UI.
List<({DateTime date, double e1rm})> strengthTrend(
  List<SetStat> sets,
  String exerciseId,
) {
  final byDay = <DateTime, double>{};
  for (final s in sets) {
    if (s.exerciseId != exerciseId || s.weightKg == null) continue;
    final e = estimatedOneRepMax(s.weightKg!, s.reps);
    if (e == null) continue;
    final day = DateTime(s.loggedAt.year, s.loggedAt.month, s.loggedAt.day);
    byDay[day] = math.max(byDay[day] ?? 0, e);
  }
  final days = byDay.keys.toList()..sort();
  return [
    for (final d in days)
      (date: d, e1rm: double.parse(byDay[d]!.toStringAsFixed(1))),
  ];
}

/// Exercises with weighted sets on at least two days, most logged first:
/// the ones a strength chart can say something about.
List<String> chartableExercises(List<SetStat> sets) {
  final days = <String, Set<DateTime>>{};
  for (final s in sets) {
    if (s.weightKg == null || s.weightKg! <= 0) continue;
    days
        .putIfAbsent(s.exerciseId, () => {})
        .add(DateTime(s.loggedAt.year, s.loggedAt.month, s.loggedAt.day));
  }
  final ids = days.keys.where((id) => days[id]!.length >= 2).toList()
    ..sort((a, b) {
      final c = days[b]!.length.compareTo(days[a]!.length);
      return c != 0 ? c : a.compareTo(b);
    });
  return ids;
}

/// Share of planned training days done, over days up to [now].
/// Null when nothing was planned yet (no fake 0 %).
double? workoutAdherence(List<PlannedDay> days, {required DateTime now}) {
  final due = days.where((d) => d.training && !d.date.isAfter(now)).toList();
  if (due.isEmpty) return null;
  return due.where((d) => d.done).length / due.length;
}

/// Share of logged days within ±10 % of the calorie target. Days with no
/// food logged are left out (not logging isn't the same as over-eating).
double? nutritionAdherence(List<IntakeDay> days) {
  final logged = days.where((d) => d.kcal > 0 && d.targetKcal > 0).toList();
  if (logged.isEmpty) return null;
  final hit = logged.where(
    (d) => (d.kcal - d.targetKcal).abs() <= d.targetKcal * 0.10,
  );
  return hit.length / logged.length;
}

/// Consecutive weeks (ending this week or last) with at least one session.
int weekStreak(List<SessionStat> sessions, {required DateTime now}) {
  final weeks = {for (final s in sessions) mondayOf(s.startedAt)};
  var cursor = mondayOf(now);
  if (!weeks.contains(cursor)) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 7);
  }
  var streak = 0;
  while (weeks.contains(cursor)) {
    streak++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 7);
  }
  return streak;
}
