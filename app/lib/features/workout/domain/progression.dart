import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;

/// Progressive overload and personal records (ARCHITECTURE §2.6, WK-8/9).
/// Pure functions, unit-tested.

enum SessionRating { easy, right, hard }

/// One completed set.
typedef LoggedSet = ({int reps, double? weightKg, bool pain});

@immutable
class Prescription {
  const Prescription({
    required this.repsMin,
    required this.repsMax,
    this.targetWeightKg,
    this.missedWeeks = 0,
  });

  final int repsMin;
  final int repsMax;
  final double? targetWeightKg;

  /// Consecutive weeks with missed reps (for the −10 % rule).
  final int missedWeeks;
}

/// Next week's prescription for one exercise (double progression):
/// - all sets at the top of the range and rating ≠ hard → +2.5 kg upper /
///   +5 kg lower, reps back to the bottom; bodyweight → +2 reps
/// - rating easy, reps not maxed → +1 rep (both ends)
/// - hard or missed reps → keep; missed 2 weeks in a row → −10 % load
/// - never increase after a pain flag; at most one increase per week.
Prescription nextPrescription({
  required Prescription current,
  required List<LoggedSet> sets,
  required SessionRating? rating,
  required bool isLowerBody,
  required bool isBodyweight,
  required int plannedSets,
}) {
  if (sets.isEmpty) return current;
  final pain = sets.any((s) => s.pain);
  final done = sets.where((s) => !s.pain).toList();
  final allTop =
      done.length >= plannedSets &&
      done.every((s) => s.reps >= current.repsMax);
  final missed =
      done.length < plannedSets || done.any((s) => s.reps < current.repsMin);

  if (pain) {
    return Prescription(
      repsMin: current.repsMin,
      repsMax: current.repsMax,
      targetWeightKg: current.targetWeightKg,
    );
  }

  if (allTop && rating != SessionRating.hard) {
    if (isBodyweight) {
      return Prescription(
        repsMin: math.min(current.repsMin + 2, 30),
        repsMax: math.min(current.repsMax + 2, 30),
      );
    }
    final base = current.targetWeightKg ?? _heaviest(done) ?? 0;
    return Prescription(
      repsMin: current.repsMin,
      repsMax: current.repsMax,
      targetWeightKg: base + (isLowerBody ? 5 : 2.5),
    );
  }

  if (missed || rating == SessionRating.hard) {
    final weeks = missed ? current.missedWeeks + 1 : 0;
    final w = current.targetWeightKg;
    if (weeks >= 2 && w != null) {
      return Prescription(
        repsMin: current.repsMin,
        repsMax: current.repsMax,
        targetWeightKg: _round25(w * 0.9),
      );
    }
    return Prescription(
      repsMin: current.repsMin,
      repsMax: current.repsMax,
      targetWeightKg: w,
      missedWeeks: weeks,
    );
  }

  if (rating == SessionRating.easy) {
    return Prescription(
      repsMin: current.repsMin + 1,
      repsMax: current.repsMax + 1,
      targetWeightKg: current.targetWeightKg,
    );
  }
  return Prescription(
    repsMin: current.repsMin,
    repsMax: current.repsMax,
    targetWeightKg: current.targetWeightKg ?? _heaviest(done),
  );
}

double? _heaviest(List<LoggedSet> sets) {
  final ws = sets.map((s) => s.weightKg).whereType<double>();
  return ws.isEmpty ? null : ws.reduce(math.max);
}

double _round25(double v) => (v / 2.5).round() * 2.5;

enum PrType {
  maxWeight('Heaviest weight'),
  maxReps('Most reps'),
  est1rm('Estimated 1-rep max'),
  maxVolume('Most volume');

  PrType(this.label);
  final String label;

  String get db => switch (this) {
    maxWeight => 'max_weight',
    maxReps => 'max_reps',
    est1rm => 'est_1rm',
    maxVolume => 'max_volume',
  };
}

/// Epley estimate, only for 1–10 reps (labelled as an estimate in the UI).
double? estimatedOneRepMax(double weightKg, int reps) =>
    reps < 1 || reps > 10 ? null : weightKg * (1 + reps / 30);

/// New records in [sets] for one exercise, compared with [best] (the
/// previous bests by type). Weighted exercises track weight, e1RM and
/// volume; bodyweight ones track reps.
Map<PrType, double> detectPrs({
  required List<LoggedSet> sets,
  required Map<PrType, double> best,
}) {
  final done = sets.where((s) => !s.pain && s.reps > 0).toList();
  if (done.isEmpty) return const {};
  final out = <PrType, double>{};
  void check(PrType t, double? v) {
    if (v == null || v <= 0) return;
    if (v > (best[t] ?? 0) + 1e-9) out[t] = double.parse(v.toStringAsFixed(2));
  }

  final weighted = done.where((s) => (s.weightKg ?? 0) > 0).toList();
  if (weighted.isEmpty) {
    check(PrType.maxReps, done.map((s) => s.reps).reduce(math.max).toDouble());
    return out;
  }
  check(PrType.maxWeight, weighted.map((s) => s.weightKg!).reduce(math.max));
  check(
    PrType.est1rm,
    weighted
        .map((s) => estimatedOneRepMax(s.weightKg!, s.reps))
        .whereType<double>()
        .fold<double?>(null, (m, v) => m == null || v > m ? v : m),
  );
  check(
    PrType.maxVolume,
    weighted.fold<double>(0, (sum, s) => sum + s.weightKg! * s.reps),
  );
  return out;
}
