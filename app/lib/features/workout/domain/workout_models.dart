import 'package:flutter/foundation.dart' show immutable;
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Movement patterns (docs/DATABASE.md `exercises.pattern`). `isolation`
/// covers single-joint work (curls, raises, calf raises), told apart by
/// the target muscle.
enum MovementPattern {
  squat('Squat'),
  hinge('Hinge'),
  lunge('Lunge'),
  horizontalPush('Push'),
  verticalPush('Overhead push'),
  horizontalPull('Row'),
  verticalPull('Pull-down'),
  isolation('Isolation'),
  core('Core'),
  carry('Carry'),
  conditioning('Conditioning'),
  mobility('Mobility');

  MovementPattern(this.label);
  final String label;
}

enum Muscle {
  chest('Chest'),
  back('Upper back'),
  lats('Lats'),
  shoulders('Shoulders'),
  rearDelts('Rear shoulders'),
  biceps('Biceps'),
  triceps('Triceps'),
  forearms('Forearms'),
  quads('Quads'),
  hamstrings('Hamstrings'),
  glutes('Glutes'),
  calves('Calves'),
  core('Core'),
  obliques('Obliques'),
  hips('Hips'),
  fullBody('Full body');

  Muscle(this.label);
  final String label;
}

/// One exercise in the library (WK-2).
@immutable
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.pattern,
    required this.primary,
    required this.secondary,
    required this.equipment,
    required this.difficulty,
    required this.isLowerBody,
    required this.instructions,
    required this.mistakes,
    required this.safety,
    required this.contraindications,
    required this.defaultSets,
    required this.repsMin,
    required this.repsMax,
    required this.restS,
    this.isTimed = false,
  });

  final String id;
  final String name;
  final MovementPattern pattern;
  final List<Muscle> primary;
  final List<Muscle> secondary;

  /// Every item needed. Empty = bodyweight, always available.
  final Set<Equipment> equipment;
  final Experience difficulty;

  /// Drives the overload increment (+5 kg lower / +2.5 kg upper).
  final bool isLowerBody;
  final List<String> instructions;
  final List<String> mistakes;
  final List<String> safety;

  /// Tags like `knee:deep_flexion`; the part before ':' is a
  /// [LimitationArea.db] value.
  final Set<String> contraindications;
  final int defaultSets;
  final int repsMin;
  final int repsMax;
  final int restS;

  /// Holds and cardio: reps are seconds.
  final bool isTimed;

  bool get isBodyweight => equipment.isEmpty;

  /// Limitation areas this exercise loads.
  Set<String> get limitedAreas => {
    for (final c in contraindications) c.split(':').first,
  };

  bool fitsEquipment(Set<Equipment> available) =>
      equipment.every(available.contains);

  bool safeFor(Set<LimitationArea> limitations) =>
      limitations.every((l) => !limitedAreas.contains(l.db));
}

/// One slot of a template day: "a squat for the quads, priority 1".
@immutable
class Slot {
  const Slot(
    this.id,
    this.pattern, {
    this.muscles = const {},
    this.priority = 2,
  });

  final String id;
  final MovementPattern pattern;

  /// When set, the exercise must hit at least one of these as primary.
  final Set<Muscle> muscles;

  /// 1 = main lift … 4 = optional accessory. Duration fit drops the
  /// highest number first; beginners get one set less on 3+.
  final int priority;
}

/// A day type in a template rotation (e.g. "Push").
@immutable
class DayTemplate {
  const DayTemplate({
    required this.key,
    required this.focus,
    required this.heavy,
    required this.slots,
  });

  final String key;
  final String focus;

  /// Muscles loaded hard; the validator keeps them off consecutive days.
  final Set<Muscle> heavy;
  final List<Slot> slots;
}

@immutable
class ProgramTemplate {
  const ProgramTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.goals,
    required this.minDays,
    required this.maxDays,
    required this.rotation,
    this.experienceMin = Experience.beginner,
    this.experienceMax = Experience.advanced,
    this.featuredFor = const {},
    this.priority = 5,
    this.preferredDays,
  });

  final String id;
  final String name;
  final String description;
  final Set<Goal> goals;
  final int minDays;
  final int maxDays;
  final Experience experienceMin;
  final Experience experienceMax;

  /// 'men' / 'women': ordering only, never availability.
  final Set<String> featuredFor;

  /// Lower wins ties.
  final int priority;

  /// Day types, cycled to fill the week. Patterns are equipment-agnostic,
  /// so one rotation serves gym, home and bodyweight: the environment only
  /// changes which exercises fill the slots.
  final List<DayTemplate> rotation;

  /// Day counts this template is designed around (scores +1). Defaults to
  /// the full supported range.
  final (int, int)? preferredDays;

  bool supportsDays(int days) => days >= minDays && days <= maxDays;

  bool prefersDays(int days) {
    final (lo, hi) = preferredDays ?? (minDays, maxDays);
    return days >= lo && days <= hi;
  }
}
