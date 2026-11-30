import 'package:flutter/foundation.dart' show immutable;
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/program_seed.dart';
import 'package:vytor_ai/features/workout/domain/workout_models.dart';

/// Deterministic weekly program generator (docs/ARCHITECTURE.md §2).
/// Pure: same inputs → same plan. No I/O.

const generatorVersion = 'wk-1';

@immutable
class EngineInputs {
  const EngineInputs({
    required this.primaryGoal,
    required this.experience,
    required this.daysPerWeek,
    required this.sessionMinutes,
    required this.equipment,
    required this.limitations,
    required this.seed,
    this.secondaryGoal,
    this.weekIndex = 0,
    this.templateId,
  });

  final Goal primaryGoal;
  final Goal? secondaryGoal;
  final Experience experience;
  final int daysPerWeek;
  final int sessionMinutes;
  final Set<Equipment> equipment;
  final Set<LimitationArea> limitations;

  /// Stable per user (profile id): varies picks between users and weeks
  /// without reshuffling on every launch.
  final String seed;
  final int weekIndex;

  /// Force a template (user picked another program).
  final String? templateId;
}

@immutable
class PlannedExercise {
  const PlannedExercise({
    required this.exerciseId,
    required this.slotId,
    required this.priority,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restS,
    this.targetWeightKg,
    this.light = false,
  });

  final String exerciseId;
  final String slotId;
  final int priority;
  final int sets;
  final int repsMin;
  final int repsMax;
  final int restS;
  final double? targetWeightKg;

  /// Demoted by the consecutive-day validator.
  final bool light;

  Exercise get exercise => exerciseById[exerciseId]!;

  PlannedExercise copyWith({int? sets, double? targetWeightKg, int? repsMin}) =>
      PlannedExercise(
        exerciseId: exerciseId,
        slotId: slotId,
        priority: priority,
        sets: sets ?? this.sets,
        repsMin: repsMin ?? this.repsMin,
        repsMax: repsMax,
        restS: restS,
        targetWeightKg: targetWeightKg ?? this.targetWeightKg,
        light: light,
      );
}

enum DayKind { training, rest }

@immutable
class PlannedDay {
  const PlannedDay({
    required this.weekday,
    required this.kind,
    required this.focus,
    required this.exercises,
    this.heavy = const {},
  });

  /// ISO weekday, 1 = Monday.
  final int weekday;
  final DayKind kind;
  final String focus;
  final List<PlannedExercise> exercises;
  final Set<Muscle> heavy;

  int get estMinutes => estimateMinutes(exercises);
}

@immutable
class GeneratedPlan {
  const GeneratedPlan({
    required this.template,
    required this.days,
    required this.notes,
  });

  final ProgramTemplate template;

  /// Always 7 entries, Monday first.
  final List<PlannedDay> days;

  /// Why slots were dropped or changed (shown on the plan screen).
  final List<String> notes;

  List<PlannedDay> get trainingDays =>
      days.where((d) => d.kind == DayKind.training).toList();
}

int _rank(Experience e) => Experience.values.indexOf(e);

/// Template score: goal fit × 3 + secondary goal fit + experience fit × 2
/// + preferred day count. Split Mode never changes the score; it only
/// orders equal options in [rankTemplates].
double scoreTemplate(ProgramTemplate t, EngineInputs i) {
  final goal = t.goals.contains(i.primaryGoal) ? 1 : 0;
  final second = i.secondaryGoal != null && t.goals.contains(i.secondaryGoal)
      ? 1
      : 0;
  final r = _rank(i.experience);
  final exp = r >= _rank(t.experienceMin) && r <= _rank(t.experienceMax)
      ? 1
      : 0;
  final days = t.prefersDays(i.daysPerWeek) ? 1 : 0;
  return goal * 3.0 + second + exp * 2.0 + days;
}

/// Templates that support the day count, best first. Ties: priority, then
/// templates featured for [split] ('men' / 'women').
List<ProgramTemplate> rankTemplates(EngineInputs i, {String? split}) {
  return programTemplates.where((t) => t.supportsDays(i.daysPerWeek)).toList()
    ..sort((a, b) {
      final s = scoreTemplate(b, i).compareTo(scoreTemplate(a, i));
      if (s != 0) return s;
      final p = a.priority.compareTo(b.priority);
      if (p != 0) return p;
      final fa = a.featuredFor.contains(split) ? 0 : 1;
      final fb = b.featuredFor.contains(split) ? 0 : 1;
      return fa.compareTo(fb);
    });
}

ProgramTemplate selectTemplate(EngineInputs i) {
  if (i.templateId case final id?) {
    final t = templateById[id];
    if (t != null && t.supportsDays(i.daysPerWeek)) return t;
  }
  return rankTemplates(i).first;
}

/// Training weekdays for a day count (Sunday rests by default).
List<int> trainingWeekdays(int days) => switch (days) {
  2 => [1, 4],
  3 => [1, 3, 5],
  4 => [1, 2, 4, 5],
  5 => [1, 2, 3, 5, 6],
  _ => [1, 2, 3, 4, 5, 6],
};

/// Day types for each training weekday, ordered so no `heavy` muscle is
/// trained hard on consecutive days where possible. Returns the order and
/// the indexes (into the order) whose day must be demoted to light.
(List<DayTemplate>, Set<int>) orderDays(
  List<DayTemplate> rotation,
  List<int> weekdays,
) {
  List<DayTemplate> cycle(int offset) => [
    for (var i = 0; i < weekdays.length; i++)
      rotation[(i + offset) % rotation.length],
  ];

  Set<int> conflicts(List<DayTemplate> days) => {
    for (var i = 1; i < days.length; i++)
      if (weekdays[i] - weekdays[i - 1] == 1 &&
          days[i].heavy.intersection(days[i - 1].heavy).isNotEmpty)
        i,
  };

  for (var offset = 0; offset < rotation.length; offset++) {
    final days = cycle(offset);
    if (conflicts(days).isEmpty) return (days, const {});
  }
  final days = cycle(0);
  return (days, conflicts(days));
}

/// Stable 32-bit FNV-1a hash.
int stableHash(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h;
}

/// Exercises that may fill [slot] for this user.
List<Exercise> candidatesFor(
  Slot slot, {
  required Set<Equipment> equipment,
  required Set<LimitationArea> limitations,
  required Experience experience,
}) {
  final available = {...equipment}..remove(Equipment.none);
  final maxRank = _rank(experience) + 1;
  final list = exerciseSeed.where((e) {
    if (e.pattern != slot.pattern) return false;
    if (slot.muscles.isNotEmpty && !e.primary.any(slot.muscles.contains)) {
      return false;
    }
    return e.fitsEquipment(available) &&
        e.safeFor(limitations) &&
        _rank(e.difficulty) <= maxRank;
  }).toList()..sort((a, b) => a.id.compareTo(b.id));
  return list;
}

/// Sets × reps × rest for a goal (ARCHITECTURE §2.5).
({int sets, int repsMin, int repsMax, int restS}) prescriptionFor(
  Goal goal,
  Exercise e,
) {
  if (e.isTimed || e.pattern == MovementPattern.mobility) {
    // Holds and intervals keep their own time ranges.
    return (
      sets: e.pattern == MovementPattern.mobility ? 2 : 3,
      repsMin: e.repsMin,
      repsMax: e.repsMax,
      restS: e.restS,
    );
  }
  return switch (goal) {
    Goal.strength => (sets: 4, repsMin: 4, repsMax: 6, restS: 150),
    Goal.muscleBuilding => (sets: 3, repsMin: 8, repsMax: 12, restS: 90),
    Goal.fatLoss ||
    Goal.weightLoss => (sets: 3, repsMin: 12, repsMax: 15, restS: 60),
    Goal.endurance => (sets: 3, repsMin: 15, repsMax: 20, restS: 45),
    Goal.flexibility => (sets: 2, repsMin: 10, repsMax: 12, restS: 30),
    Goal.generalFitness ||
    Goal.healthyLifestyle => (sets: 3, repsMin: 8, repsMax: 12, restS: 75),
  };
}

/// Warm-up 5 min + Σ sets × (work + rest) + 30 s transition per exercise.
/// Work is 40 s per set, or the hold time for timed exercises.
int estimateMinutes(List<PlannedExercise> exercises) {
  if (exercises.isEmpty) return 0;
  var seconds = 5 * 60;
  for (final p in exercises) {
    final work = p.exercise.isTimed ? p.repsMax : 40;
    seconds += p.sets * (work + p.restS) + 30;
  }
  return (seconds / 60).round();
}

/// Fits a day into the session length: drop the lowest-priority slots
/// while too long; add a set to top-priority slots while well under (75 %).
List<PlannedExercise> fitDuration(
  List<PlannedExercise> list,
  int sessionMinutes,
  List<String> notes,
  String focus,
) {
  final out = [...list];
  while (out.length > 2 && estimateMinutes(out) > sessionMinutes) {
    final worst = out.reduce((a, b) => a.priority >= b.priority ? a : b);
    out.remove(worst);
    notes.add(
      '$focus: dropped ${worst.exercise.name} to fit $sessionMinutes min.',
    );
  }
  var i = 0;
  while (i < out.length &&
      estimateMinutes(out) < sessionMinutes * 0.75 &&
      out[i].priority <= 2) {
    final bumped = out[i].copyWith(sets: out[i].sets + 1);
    final trial = [...out]..[i] = bumped;
    if (estimateMinutes(trial) > sessionMinutes) break;
    out[i] = bumped;
    i++;
  }
  return out;
}

GeneratedPlan generatePlan(EngineInputs input) {
  final template = selectTemplate(input);
  final weekdays = trainingWeekdays(input.daysPerWeek);
  final (order, demote) = orderDays(template.rotation, weekdays);
  final notes = <String>[];
  if (demote.isNotEmpty) {
    notes.add(
      'Some muscles fall on back-to-back days, so those days are lighter.',
    );
  }

  final days = <PlannedDay>[];
  for (var d = 1; d <= 7; d++) {
    final idx = weekdays.indexOf(d);
    if (idx < 0) {
      days.add(
        PlannedDay(
          weekday: d,
          kind: DayKind.rest,
          focus: 'Rest and recovery',
          exercises: const [],
        ),
      );
      continue;
    }
    final dayT = order[idx];
    final used = <String>{};
    final picked = <PlannedExercise>[];
    for (final slot in dayT.slots) {
      final cands = candidatesFor(
        slot,
        equipment: input.equipment,
        limitations: input.limitations,
        experience: input.experience,
      ).where((e) => !used.contains(e.id)).toList();
      if (cands.isEmpty) {
        notes.add(
          '${dayT.focus}: no ${slot.pattern.label.toLowerCase()} exercise '
          'fits your equipment and limitations, so it was left out.',
        );
        continue;
      }
      final h = stableHash('${input.seed}|${input.weekIndex}|${slot.id}|$idx');
      final e = cands[h % cands.length];
      used.add(e.id);
      final rx = prescriptionFor(input.primaryGoal, e);
      var sets = rx.sets;
      if (input.experience == Experience.beginner && slot.priority >= 3) {
        sets = sets - 1;
      }
      final light = demote.contains(idx) && slot.priority <= 2;
      if (light) sets = sets - 1;
      picked.add(
        PlannedExercise(
          exerciseId: e.id,
          slotId: slot.id,
          priority: slot.priority,
          sets: sets.clamp(1, 6),
          repsMin: rx.repsMin,
          repsMax: rx.repsMax,
          restS: rx.restS,
          light: light,
        ),
      );
    }
    days.add(
      PlannedDay(
        weekday: d,
        kind: DayKind.training,
        focus: dayT.focus,
        heavy: demote.contains(idx) ? const {} : dayT.heavy,
        exercises: fitDuration(picked, input.sessionMinutes, notes, dayT.focus),
      ),
    );
  }
  return GeneratedPlan(template: template, days: days, notes: notes);
}

/// Alternatives for swapping (WK-5) and the exercise detail (WK-2): same
/// pattern, overlapping primary muscles. Each gets a reason.
enum AlternativeReason {
  equipment('Different equipment'),
  easier('Easier'),
  harder('Harder'),
  limitationFriendly('Joint-friendly');

  AlternativeReason(this.label);
  final String label;
}

List<(Exercise, AlternativeReason)> alternativesFor(
  Exercise e, {
  Set<Equipment>? equipment,
  Set<LimitationArea> limitations = const {},
}) {
  final available = equipment == null
      ? null
      : ({...equipment}..remove(Equipment.none));
  final out = <(Exercise, AlternativeReason)>[];
  for (final o in exerciseSeed) {
    if (o.id == e.id || o.pattern != e.pattern) continue;
    // Stretches are interchangeable; lifts must share a primary muscle.
    if (e.pattern != MovementPattern.mobility &&
        !o.primary.any(e.primary.contains)) {
      continue;
    }
    if (available != null && !o.fitsEquipment(available)) continue;
    if (!o.safeFor(limitations)) continue;
    final reason = o.contraindications.length < e.contraindications.length
        ? AlternativeReason.limitationFriendly
        : _rank(o.difficulty) < _rank(e.difficulty)
        ? AlternativeReason.easier
        : _rank(o.difficulty) > _rank(e.difficulty)
        ? AlternativeReason.harder
        : AlternativeReason.equipment;
    out.add((o, reason));
  }
  out.sort((a, b) => a.$1.name.compareTo(b.$1.name));
  return out;
}
