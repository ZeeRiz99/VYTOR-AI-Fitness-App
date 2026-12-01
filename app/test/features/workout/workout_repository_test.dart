import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/domain/progression.dart';

import '../../helpers/onboarding_fixtures.dart';

void main() {
  late AppDatabase db;
  late WorkoutRepository repo;
  final monday = DateTime(2026, 11, 30, 9); // a Monday

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = WorkoutRepository(db);
    await SettingsRepository(db).loadThemeSettings();
    // Gym strength user so weights are involved.
    await ProfileRepository(db).saveOnboarding(
      j1.copyWith(
        primaryGoal: Goal.strength,
        secondaryGoal: null,
        environment: TrainingEnvironment.gym,
        equipment: TrainingEnvironment.gym.defaultEquipment,
        limitations: const {},
      ),
      deficitPct: null,
    );
  });
  tearDown(() => db.close());

  test('mondayOf', () {
    expect(mondayOf(DateTime(2026, 12, 6)), DateTime(2026, 11, 30));
    expect(mondayOf(DateTime(2026, 11, 30, 23)), DateTime(2026, 11, 30));
  });

  test('no plan before onboarding', () async {
    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    expect(await WorkoutRepository(empty).ensureCurrentPlan(), isNull);
  });

  test('plan is generated once per week and persisted', () async {
    final id = await repo.ensureCurrentPlan(now: monday);
    expect(id, isNotNull);
    expect(
      await repo.ensureCurrentPlan(now: monday.add(const Duration(days: 3))),
      id,
    );
    final plan = (await repo.loadPlan(id!))!;
    expect(plan.days, hasLength(7));
    expect(plan.days.where((d) => d.isTraining), hasLength(3));
    expect(plan.template.id, 'full_body_strength');
    for (final d in plan.days.where((d) => d.isTraining)) {
      expect(d.exercises, isNotEmpty);
    }
  });

  test(
    'full session: log, pause, finish → totals, PRs, day complete',
    () async {
      final plan = (await repo.loadPlan(
        (await repo.ensureCurrentPlan(now: monday))!,
      ))!;
      final day = plan.days.firstWhere((d) => d.isTraining);
      final we = day.exercises.first;
      final sessionId = await repo.startSession(
        dayId: day.row.id,
        title: day.row.focus,
      );
      expect((await repo.activeSession())!.id, sessionId, reason: 'restorable');
      expect(
        await repo.startSession(dayId: day.row.id, title: 'x'),
        sessionId,
        reason: 'resumes instead of starting a second one',
      );

      for (var s = 0; s < 3; s++) {
        await repo.logSet(
          sessionId: sessionId,
          exerciseId: we.exerciseId,
          workoutExerciseId: we.id,
          setIndex: s,
          reps: 5,
          weightKg: 60,
        );
      }
      await repo.pause(sessionId);
      expect((await repo.loadSession(sessionId))!.isPaused, isTrue);
      await repo.resume(sessionId);

      final summary = await repo.finishSession(sessionId);
      expect(summary.sets, 3);
      expect(summary.volumeKg, 900);
      expect(summary.records.map((r) => r.type), contains(PrType.maxWeight));
      expect(await repo.activeSession(), isNull);

      final after = (await repo.loadPlan(plan.plan.id))!;
      expect(after.dayById(day.row.id)!.isDone, isTrue);
      expect(await repo.watchSessionsThisWeek(now: monday).first, 1);

      // Same weight next time is not a new max-weight record.
      final s2 = await repo.startSession(dayId: day.row.id, title: 'again');
      await repo.logSet(
        sessionId: s2,
        exerciseId: we.exerciseId,
        workoutExerciseId: we.id,
        setIndex: 0,
        reps: 5,
        weightKg: 60,
      );
      final sum2 = await repo.finishSession(s2);
      expect(
        sum2.records.map((r) => r.type),
        isNot(contains(PrType.maxWeight)),
      );
    },
  );

  test('week rollover applies overload from logs + rating', () async {
    final week1 = (await repo.loadPlan(
      (await repo.ensureCurrentPlan(now: monday))!,
    ))!;
    final day = week1.days.firstWhere((d) => d.isTraining);
    final weighted = day.exercises.firstWhere(
      (e) =>
          !exerciseById[e.exerciseId]!.isBodyweight &&
          !exerciseById[e.exerciseId]!.isTimed,
    );
    final ex = exerciseById[weighted.exerciseId]!;
    final s = await repo.startSession(dayId: day.row.id, title: 'w1');
    for (var i = 0; i < weighted.sets; i++) {
      await repo.logSet(
        sessionId: s,
        exerciseId: ex.id,
        workoutExerciseId: weighted.id,
        setIndex: i,
        reps: weighted.repsMax,
        weightKg: 50,
      );
    }
    await repo.finishSession(s);
    await repo.rateSession(s, SessionRating.right);

    final nextMonday = monday.add(const Duration(days: 7));
    final week2 = (await repo.loadPlan(
      (await repo.ensureCurrentPlan(now: nextMonday))!,
    ))!;
    expect(week2.plan.weekIndex, 1);
    // Overload carries to occurrences with the same rep range (the plan is
    // seeded by the random profile id, so which ones exist varies).
    final same = week2.days
        .expand((d) => d.exercises)
        .where(
          (e) =>
              e.exerciseId == ex.id &&
              e.repsMax - e.repsMin == weighted.repsMax - weighted.repsMin,
        )
        .toList();
    for (final e in same) {
      expect(e.targetWeightKg, 50 + (ex.isLowerBody ? 5 : 2.5));
    }
    final old = await (db.select(
      db.workoutPlans,
    )..where((t) => t.id.equals(week1.plan.id))).getSingle();
    expect(old.status, 'archived');
  });

  test(
    'an exercise on two days: the trained day wins (regression #42)',
    () async {
      final week1 = (await repo.loadPlan(
        (await repo.ensureCurrentPlan(now: monday))!,
      ))!;
      final training = week1.days.where((d) => d.isTraining).toList();
      final day = training.first;
      final weighted = day.exercises.firstWhere(
        (e) =>
            !exerciseById[e.exerciseId]!.isBodyweight &&
            !exerciseById[e.exerciseId]!.isTimed,
      );
      // The same exercise also planned on a later training day, never done.
      await db
          .into(db.workoutExercises)
          .insert(
            WorkoutExercisesCompanion.insert(
              id: 'dup',
              dayId: training.last.row.id,
              exerciseId: weighted.exerciseId,
              slotId: 'dup',
              orderIndex: 99,
              priority: 3,
              sets: weighted.sets,
              repsMin: weighted.repsMin,
              repsMax: weighted.repsMax,
              restS: weighted.restS,
            ),
          );
      final s = await repo.startSession(dayId: day.row.id, title: 'w1');
      for (var i = 0; i < weighted.sets; i++) {
        await repo.logSet(
          sessionId: s,
          exerciseId: weighted.exerciseId,
          workoutExerciseId: weighted.id,
          setIndex: i,
          reps: weighted.repsMax,
          weightKg: 50,
        );
      }
      await repo.finishSession(s);
      await repo.rateSession(s, SessionRating.right);

      final ex = exerciseById[weighted.exerciseId]!;
      final next = await repo.nextTargetsFrom(week1.plan.id);
      expect(next[ex.id], 50 + (ex.isLowerBody ? 5 : 2.5));
    },
  );

  test('swap, reorder and program change', () async {
    final id = (await repo.ensureCurrentPlan(now: monday))!;
    final plan = (await repo.loadPlan(id))!;
    final day = plan.days.firstWhere((d) => d.isTraining);
    final we = day.exercises.first;
    await repo.swapExercise(we.id, 'goblet_squat');
    final swapped = (await repo.loadPlan(id))!
        .dayById(day.row.id)!
        .exercises
        .first;
    expect(swapped.exerciseId, 'goblet_squat');
    expect(swapped.swappedFromExerciseId, we.exerciseId);

    // Move Monday's session to Sunday.
    final ids = plan.days.map((d) => d.row.id).toList();
    final reordered = [...ids.skip(1), ids.first];
    await repo.reorderDays(reordered);
    expect((await repo.loadPlan(id))!.day(7).row.id, ids.first);

    final newId = (await repo.regenerateCurrent(
      templateId: 'fat_loss_conditioning',
      now: monday,
    ))!;
    expect(newId, isNot(id));
    final changed = (await repo.loadPlan(newId))!;
    expect(changed.template.id, 'fat_loss_conditioning');
    expect(changed.plan.userChoseTemplate, isTrue);
  });

  test(
    'session and plan streams emit after every write (regression)',
    () async {
      final planId = (await repo.ensureCurrentPlan(now: monday))!;
      final plan = (await repo.loadPlan(planId))!;
      final day = plan.days.firstWhere((d) => d.isTraining);
      final we = day.exercises.first;
      final s = await repo.startSession(dayId: day.row.id, title: 'x');

      final sessionDone = expectLater(
        repo.watchSession(s).map((v) => v!.logs.length),
        emitsThrough(1),
      );
      final planDone = expectLater(
        repo
            .watchPlan(planId)
            .map((p) => p!.dayById(day.row.id)!.exercises.first.exerciseId),
        emitsThrough('goblet_squat'),
      );
      await repo.logSet(
        sessionId: s,
        exerciseId: we.exerciseId,
        workoutExerciseId: we.id,
        setIndex: 0,
        reps: 10,
      );
      await repo.swapExercise(we.id, 'goblet_squat');
      await sessionDone;
      await planDone;
    },
  );

  test('discarding a session removes it and its logs', () async {
    final plan = (await repo.loadPlan(
      (await repo.ensureCurrentPlan(now: monday))!,
    ))!;
    final day = plan.days.firstWhere((d) => d.isTraining);
    final s = await repo.startSession(dayId: day.row.id, title: 'x');
    await repo.logSet(
      sessionId: s,
      exerciseId: 'plank',
      workoutExerciseId: null,
      setIndex: 0,
      reps: 30,
    );
    await repo.discardSession(s);
    expect(await repo.activeSession(), isNull);
    expect(await repo.watchHistory().first, isEmpty);
  });
}
