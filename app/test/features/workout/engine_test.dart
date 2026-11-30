import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/program_seed.dart';
import 'package:vytor_ai/features/workout/domain/progression.dart';
import 'package:vytor_ai/features/workout/domain/workout_engine.dart';
import 'package:vytor_ai/features/workout/domain/workout_models.dart';

EngineInputs inputs({
  Goal goal = Goal.muscleBuilding,
  Goal? secondary,
  Experience exp = Experience.intermediate,
  int days = 3,
  int minutes = 45,
  TrainingEnvironment env = TrainingEnvironment.gym,
  Set<LimitationArea> limits = const {},
  String seed = 'user-1',
  int week = 0,
  String? templateId,
}) => EngineInputs(
  primaryGoal: goal,
  secondaryGoal: secondary,
  experience: exp,
  daysPerWeek: days,
  sessionMinutes: minutes,
  equipment: env.defaultEquipment,
  limitations: limits,
  seed: seed,
  weekIndex: week,
  templateId: templateId,
);

void main() {
  group('seed', () {
    test('≥ 120 exercises with unique ids and full content', () {
      expect(exerciseSeed.length, greaterThanOrEqualTo(120));
      expect(exerciseById.length, exerciseSeed.length, reason: 'unique ids');
      for (final e in exerciseSeed) {
        expect(e.instructions, isNotEmpty, reason: e.id);
        expect(e.mistakes, isNotEmpty, reason: e.id);
        expect(e.safety, isNotEmpty, reason: e.id);
        expect(e.primary, isNotEmpty, reason: e.id);
        expect(e.repsMin, lessThanOrEqualTo(e.repsMax), reason: e.id);
        for (final c in e.contraindications) {
          expect(
            LimitationArea.values.map((l) => l.db),
            contains(c.split(':').first),
            reason: '${e.id}: $c',
          );
        }
      }
    });

    test('every exercise has at least one alternative', () {
      for (final e in exerciseSeed) {
        expect(alternativesFor(e), isNotEmpty, reason: e.id);
      }
    });

    test('8 templates; every day count 2–6 has a template', () {
      expect(programTemplates, hasLength(8));
      for (var d = 2; d <= 6; d++) {
        expect(
          programTemplates.where((t) => t.supportsDays(d)),
          isNotEmpty,
          reason: '$d days',
        );
      }
    });
  });

  group('generator', () {
    test(
      'all day counts × environments × goals × levels build a valid week',
      () {
        for (final env in [
          TrainingEnvironment.gym,
          TrainingEnvironment.home,
          TrainingEnvironment.bodyweight,
          TrainingEnvironment.dumbbells,
          TrainingEnvironment.bands,
        ]) {
          for (var days = 2; days <= 6; days++) {
            for (final goal in Goal.values) {
              for (final exp in Experience.values) {
                final i = inputs(goal: goal, exp: exp, days: days, env: env);
                final plan = generatePlan(i);
                final why = '${env.name} $days d ${goal.name} ${exp.name}';
                expect(plan.days, hasLength(7), reason: why);
                expect(plan.trainingDays, hasLength(days), reason: why);
                expect(
                  plan.days.where((d) => d.kind == DayKind.rest),
                  isNotEmpty,
                  reason: '$why: needs a rest day',
                );
                for (final d in plan.trainingDays) {
                  expect(
                    d.exercises.length,
                    greaterThanOrEqualTo(2),
                    reason: why,
                  );
                  expect(
                    d.estMinutes,
                    lessThanOrEqualTo(i.sessionMinutes + 5),
                    reason: why,
                  );
                  final avail = {...env.defaultEquipment}
                    ..remove(Equipment.none);
                  for (final p in d.exercises) {
                    expect(
                      p.exercise.fitsEquipment(avail),
                      isTrue,
                      reason: '$why ${p.exerciseId}',
                    );
                  }
                  final ids = d.exercises.map((p) => p.exerciseId).toList();
                  expect(
                    ids.toSet().length,
                    ids.length,
                    reason: '$why: no repeats in a day',
                  );
                }
              }
            }
          }
        }
      },
    );

    test('deterministic per seed and week, varies between weeks', () {
      final a = generatePlan(inputs());
      final b = generatePlan(inputs());
      final c = generatePlan(inputs(week: 1));
      List<String> ids(GeneratedPlan p) => [
        for (final d in p.trainingDays) ...d.exercises.map((e) => e.exerciseId),
      ];
      expect(ids(a), ids(b));
      expect(ids(a), isNot(ids(c)));
    });

    test('layout follows the spacing table', () {
      expect(trainingWeekdays(2), [1, 4]);
      expect(trainingWeekdays(3), [1, 3, 5]);
      expect(trainingWeekdays(4), [1, 2, 4, 5]);
      expect(trainingWeekdays(5), [1, 2, 3, 5, 6]);
      expect(trainingWeekdays(6), [1, 2, 3, 4, 5, 6]);
    });

    test('limitations exclude every conflicting exercise', () {
      for (final limit in LimitationArea.values) {
        for (var days = 2; days <= 6; days++) {
          final plan = generatePlan(inputs(days: days, limits: {limit}));
          for (final d in plan.trainingDays) {
            for (final p in d.exercises) {
              expect(
                p.exercise.limitedAreas,
                isNot(contains(limit.db)),
                reason: '${limit.name}: ${p.exerciseId}',
              );
            }
          }
        }
      }
    });

    test('duration fit trims long days and respects 20-minute sessions', () {
      for (final m in [20, 30, 45, 60]) {
        final plan = generatePlan(inputs(minutes: m, days: 4));
        for (final d in plan.trainingDays) {
          expect(d.estMinutes, lessThanOrEqualTo(m + 5), reason: '$m min');
        }
      }
      final short = generatePlan(inputs(minutes: 20));
      expect(short.notes.any((n) => n.contains('to fit 20 min')), isTrue);
    });

    test('beginners never get exercises more than one level above', () {
      final plan = generatePlan(inputs(exp: Experience.beginner, days: 4));
      for (final d in plan.trainingDays) {
        for (final p in d.exercises) {
          expect(
            p.exercise.difficulty,
            isNot(Experience.advanced),
            reason: p.exerciseId,
          );
        }
      }
    });

    test('prescription follows the goal table', () {
      final squat = exerciseById['barbell_back_squat']!;
      expect(prescriptionFor(Goal.strength, squat).repsMax, 6);
      expect(prescriptionFor(Goal.muscleBuilding, squat).restS, 90);
      expect(prescriptionFor(Goal.fatLoss, squat).repsMin, 12);
      expect(prescriptionFor(Goal.endurance, squat).repsMax, 20);
      final plank = exerciseById['plank']!;
      expect(
        prescriptionFor(Goal.strength, plank).repsMax,
        plank.repsMax,
        reason: 'timed keeps its hold',
      );
    });
  });

  group('consecutive-muscle validator', () {
    const a = DayTemplate(
      key: 'a',
      focus: 'A',
      heavy: {Muscle.quads},
      slots: [],
    );
    const b = DayTemplate(
      key: 'b',
      focus: 'B',
      heavy: {Muscle.chest},
      slots: [],
    );
    const c = DayTemplate(
      key: 'c',
      focus: 'C',
      heavy: {Muscle.quads},
      slots: [],
    );

    test('reorders to avoid the same heavy muscle on back-to-back days', () {
      // Mon, Tue: a then c would clash on quads; a rotation fixes it.
      final (order, demote) = orderDays([a, c, b], [1, 2, 4]);
      expect(demote, isEmpty);
      expect(order[0].heavy.intersection(order[1].heavy), isEmpty);
    });

    test('demotes when no order works', () {
      final (_, demote) = orderDays([a, c], [1, 2, 3, 4, 5, 6]);
      expect(demote, isNotEmpty);
    });

    test('real templates: no heavy overlap on consecutive training days', () {
      for (final t in programTemplates) {
        for (var days = t.minDays; days <= t.maxDays; days++) {
          final plan = generatePlan(inputs(days: days, templateId: t.id));
          final train = plan.trainingDays;
          for (var i = 1; i < train.length; i++) {
            if (train[i].weekday - train[i - 1].weekday != 1) continue;
            expect(
              train[i].heavy.intersection(train[i - 1].heavy),
              isEmpty,
              reason: '${t.id} $days days, ${train[i].weekday}',
            );
          }
        }
      }
    });
  });

  group('template selection', () {
    test(
      'journey J1 (beginner fat loss, 3 days, home) → Full-Body Strength',
      () {
        final t = selectTemplate(
          inputs(
            goal: Goal.fatLoss,
            secondary: Goal.flexibility,
            exp: Experience.beginner,
            env: TrainingEnvironment.home,
          ),
        );
        expect(t.id, 'full_body_strength');
      },
    );

    test('Split Mode only reorders ties, never changes availability', () {
      final i = inputs(goal: Goal.generalFitness);
      final men = rankTemplates(i, split: 'men').map((t) => t.id).toSet();
      final women = rankTemplates(i, split: 'women').map((t) => t.id).toSet();
      expect(men, women);
    });
  });

  group('progressive overload', () {
    const cur = Prescription(repsMin: 8, repsMax: 12, targetWeightKg: 20);
    List<LoggedSet> sets(List<int> reps, {double w = 20, bool pain = false}) =>
        [for (final r in reps) (reps: r, weightKg: w, pain: pain)];

    test('top of range + not hard → +2.5 upper / +5 lower', () {
      final up = nextPrescription(
        current: cur,
        sets: sets([12, 12, 12]),
        rating: SessionRating.right,
        isLowerBody: false,
        isBodyweight: false,
        plannedSets: 3,
      );
      expect(up.targetWeightKg, 22.5);
      final low = nextPrescription(
        current: cur,
        sets: sets([12, 12, 12]),
        rating: SessionRating.easy,
        isLowerBody: true,
        isBodyweight: false,
        plannedSets: 3,
      );
      expect(low.targetWeightKg, 25);
    });

    test('bodyweight adds 2 reps instead', () {
      const bw = Prescription(repsMin: 10, repsMax: 15);
      final n = nextPrescription(
        current: bw,
        sets: [
          for (var i = 0; i < 3; i++) (reps: 15, weightKg: null, pain: false),
        ],
        rating: SessionRating.right,
        isLowerBody: false,
        isBodyweight: true,
        plannedSets: 3,
      );
      expect((n.repsMin, n.repsMax), (12, 17));
      expect(n.targetWeightKg, isNull);
    });

    test('easy but not maxed → +1 rep; hard → keep', () {
      final easy = nextPrescription(
        current: cur,
        sets: sets([10, 10, 10]),
        rating: SessionRating.easy,
        isLowerBody: false,
        isBodyweight: false,
        plannedSets: 3,
      );
      expect((easy.repsMin, easy.repsMax, easy.targetWeightKg), (9, 13, 20));
      final hard = nextPrescription(
        current: cur,
        sets: sets([12, 12, 12]),
        rating: SessionRating.hard,
        isLowerBody: false,
        isBodyweight: false,
        plannedSets: 3,
      );
      expect(hard.targetWeightKg, 20);
    });

    test('missed reps two weeks running → −10 %', () {
      final w1 = nextPrescription(
        current: cur,
        sets: sets([8, 7, 6]),
        rating: SessionRating.right,
        isLowerBody: false,
        isBodyweight: false,
        plannedSets: 3,
      );
      expect(w1.targetWeightKg, 20);
      expect(w1.missedWeeks, 1);
      final w2 = nextPrescription(
        current: w1,
        sets: sets([7, 6, 6]),
        rating: SessionRating.hard,
        isLowerBody: false,
        isBodyweight: false,
        plannedSets: 3,
      );
      expect(w2.targetWeightKg, 17.5); // 18 rounded to 2.5
    });

    test('never increases after a pain flag', () {
      final n = nextPrescription(
        current: cur,
        sets: [
          ...sets([12, 12]),
          (reps: 12, weightKg: 20, pain: true),
        ],
        rating: SessionRating.easy,
        isLowerBody: true,
        isBodyweight: false,
        plannedSets: 2,
      );
      expect(n.targetWeightKg, 20);
    });
  });

  group('PR detection', () {
    test('weight, e1RM and volume for weighted sets', () {
      final prs = detectPrs(
        sets: [
          (reps: 5, weightKg: 100, pain: false),
          (reps: 8, weightKg: 90, pain: false),
        ],
        best: {PrType.maxWeight: 95},
      );
      expect(prs[PrType.maxWeight], 100);
      expect(prs[PrType.est1rm], closeTo(116.67, 0.01)); // 100 × (1 + 5/30)
      expect(prs[PrType.maxVolume], 1220);
    });

    test('no PR when not beaten; reps for bodyweight; pain sets ignored', () {
      expect(
        detectPrs(
          sets: [(reps: 5, weightKg: 90, pain: false)],
          best: {
            PrType.maxWeight: 100,
            PrType.est1rm: 200,
            PrType.maxVolume: 999,
          },
        ),
        isEmpty,
      );
      expect(
        detectPrs(
          sets: [(reps: 20, weightKg: null, pain: false)],
          best: {PrType.maxReps: 15},
        )[PrType.maxReps],
        20,
      );
      expect(
        detectPrs(
          sets: [(reps: 30, weightKg: 200, pain: true)],
          best: const {},
        ),
        isEmpty,
      );
      expect(
        estimatedOneRepMax(100, 12),
        isNull,
        reason: 'Epley only ≤ 10 reps',
      );
    });
  });
}
