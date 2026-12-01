import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/utils/id.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/program_seed.dart';
import 'package:vytor_ai/features/workout/domain/progression.dart';
import 'package:vytor_ai/features/workout/domain/workout_engine.dart';
import 'package:vytor_ai/features/workout/domain/workout_models.dart';

part 'workout_repository.g.dart';

/// Monday of the week containing [d] (local date, no time).
DateTime mondayOf(DateTime d) =>
    DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

class PlanDayView {
  const PlanDayView(this.row, this.exercises);

  final WorkoutDayRow row;
  final List<WorkoutExerciseRow> exercises;

  bool get isTraining => row.kind == 'training';
  bool get isDone => row.completedAt != null;
}

class PlanView {
  const PlanView(this.plan, this.days);

  final WorkoutPlanRow plan;

  /// Monday → Sunday.
  final List<PlanDayView> days;

  ProgramTemplate get template => templateById[plan.templateId]!;

  PlanDayView day(int weekday) =>
      days.firstWhere((d) => d.row.weekday == weekday);

  PlanDayView? dayById(String id) =>
      days.where((d) => d.row.id == id).firstOrNull;
}

class SessionView {
  const SessionView(this.session, this.logs, this.day);

  final WorkoutSessionRow session;
  final List<SetLogRow> logs;
  final PlanDayView? day;

  /// Active time, excluding pauses.
  int elapsedSeconds(DateTime now) {
    final end = session.endedAt ?? now;
    var s = end.difference(session.startedAt).inSeconds - session.pausedSeconds;
    if (session.pausedAt case final p? when session.endedAt == null) {
      s -= now.difference(p).inSeconds;
    }
    return s < 0 ? 0 : s;
  }

  bool get isPaused => session.pausedAt != null;

  List<SetLogRow> logsFor(String workoutExerciseId) =>
      logs.where((l) => l.workoutExerciseId == workoutExerciseId).toList();
}

typedef NewRecord = ({Exercise exercise, PrType type, double value});

class SessionSummary {
  const SessionSummary({
    required this.seconds,
    required this.exercises,
    required this.sets,
    required this.volumeKg,
    required this.records,
  });

  final int seconds;
  final int exercises;
  final int sets;
  final double volumeKg;
  final List<NewRecord> records;
}

/// Plans, sessions and records (all local; synced in Phase 8).
class WorkoutRepository {
  WorkoutRepository(this._db);

  final AppDatabase _db;

  DateTime get _now => DateTime.now();

  // ── Plans ───────────────────────────────────────────────────────────

  Future<WorkoutPlanRow?> _planForWeek(String weekKey) =>
      (_db.select(_db.workoutPlans)..where(
            (t) =>
                t.deletedAt.isNull() &
                t.weekStart.equals(weekKey) &
                t.status.isNotIn(const ['archived']),
          ))
          .getSingleOrNull();

  /// Returns this week's plan id, generating it (with overload from last
  /// week) if needed. Null before onboarding.
  Future<String?> ensureCurrentPlan({
    DateTime? now,
    String? forceTemplateId,
  }) async {
    final today = now ?? _now;
    final weekKey = dateKey(mondayOf(today));
    final existing = await _planForWeek(weekKey);
    if (existing != null) return existing.id;

    final profiles = ProfileRepository(_db);
    final profile = await profiles.activeProfile();
    if (profile == null || profile.onboardingCompletedAt == null) return null;
    final draft = await profiles.loadDraft(now: today);
    if (draft == null || draft.environment == null) return null;

    final previous =
        await (_db.select(_db.workoutPlans)
              ..where(
                (t) =>
                    t.deletedAt.isNull() &
                    t.weekStart.isSmallerThanValue(weekKey),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.weekStart)])
              ..limit(1))
            .getSingleOrNull();

    final chosen =
        forceTemplateId ??
        (previous != null && previous.userChoseTemplate
            ? previous.templateId
            : null);
    final plan = generatePlan(
      EngineInputs(
        primaryGoal: draft.primaryGoal!,
        secondaryGoal: draft.secondaryGoal,
        experience: draft.experience!,
        daysPerWeek: draft.daysPerWeek,
        sessionMinutes: draft.sessionMinutes,
        equipment: draft.equipment,
        limitations: draft.limitations,
        seed: profile.id,
        weekIndex: previous == null ? 0 : previous.weekIndex + 1,
        templateId: chosen,
      ),
    );
    final overload = previous == null
        ? const <String, _Carry>{}
        : await _carryFrom(previous.id);

    final planId = newId();
    await _db.transaction(() async {
      await (_db.update(_db.workoutPlans)
            ..where((t) => t.deletedAt.isNull() & t.status.equals('active')))
          .write(const WorkoutPlansCompanion(status: Value('archived')));
      await _db
          .into(_db.workoutPlans)
          .insert(
            WorkoutPlansCompanion.insert(
              id: planId,
              templateId: plan.template.id,
              weekStart: weekKey,
              weekIndex: previous == null ? 0 : previous.weekIndex + 1,
              generatorVersion: generatorVersion,
              notes: plan.notes,
              userChoseTemplate: Value(chosen != null),
            ),
          );
      for (final d in plan.days) {
        final dayId = newId();
        await _db
            .into(_db.workoutDays)
            .insert(
              WorkoutDaysCompanion.insert(
                id: dayId,
                planId: planId,
                weekday: d.weekday,
                kind: d.kind == DayKind.training ? 'training' : 'rest',
                focus: d.focus,
                estMinutes: d.estMinutes,
              ),
            );
        for (final (i, p) in d.exercises.indexed) {
          final carry = overload[p.exerciseId];
          final sameRange =
              carry != null &&
              carry.current.repsMax - carry.current.repsMin ==
                  p.repsMax - p.repsMin;
          final next = sameRange ? carry.next : null;
          await _db
              .into(_db.workoutExercises)
              .insert(
                WorkoutExercisesCompanion.insert(
                  id: newId(),
                  dayId: dayId,
                  exerciseId: p.exerciseId,
                  slotId: p.slotId,
                  orderIndex: i,
                  priority: p.priority,
                  sets: p.sets,
                  repsMin: next?.repsMin ?? p.repsMin,
                  repsMax: next?.repsMax ?? p.repsMax,
                  targetWeightKg: Value(next?.targetWeightKg),
                  restS: p.restS,
                  missedWeeks: Value(next?.missedWeeks ?? 0),
                ),
              );
        }
      }
    });
    return planId;
  }

  /// Next week's target weight per exercise from [planId]'s logs (for
  /// tests of the carry-over rules).
  @visibleForTesting
  Future<Map<String, double?>> nextTargetsFrom(String planId) async => {
    for (final e in (await _carryFrom(planId)).entries)
      e.key: e.value.next.targetWeightKg,
  };

  /// Next prescriptions from last week's logs and ratings, per exercise.
  Future<Map<String, _Carry>> _carryFrom(String planId) async {
    final days = await (_db.select(
      _db.workoutDays,
    )..where((t) => t.planId.equals(planId) & t.deletedAt.isNull())).get();
    final out = <String, _Carry>{};
    final trained = <String>{};
    for (final day in days) {
      final exercises = await (_db.select(
        _db.workoutExercises,
      )..where((t) => t.dayId.equals(day.id) & t.deletedAt.isNull())).get();
      final session =
          await (_db.select(_db.workoutSessions)
                ..where(
                  (t) =>
                      t.dayId.equals(day.id) &
                      t.endedAt.isNotNull() &
                      t.deletedAt.isNull(),
                )
                ..orderBy([(t) => OrderingTerm.desc(t.endedAt)])
                ..limit(1))
              .getSingleOrNull();
      for (final we in exercises) {
        final ex = exerciseById[we.exerciseId];
        if (ex == null) continue;
        final current = Prescription(
          repsMin: we.repsMin,
          repsMax: we.repsMax,
          targetWeightKg: we.targetWeightKg,
          missedWeeks: we.missedWeeks,
        );
        var next = current;
        if (session != null) {
          final logs =
              await (_db.select(_db.setLogs)..where(
                    (t) =>
                        t.sessionId.equals(session.id) &
                        t.workoutExerciseId.equals(we.id) &
                        t.deletedAt.isNull(),
                  ))
                  .get();
          next = nextPrescription(
            current: current,
            sets: [
              for (final l in logs)
                (reps: l.reps, weightKg: l.weightKg, pain: l.painFlag),
            ],
            rating: switch (session.rating) {
              'easy' => SessionRating.easy,
              'hard' => SessionRating.hard,
              'right' => SessionRating.right,
              _ => null,
            },
            isLowerBody: ex.isLowerBody,
            isBodyweight: ex.isBodyweight,
            plannedSets: we.sets,
          );
        }
        // The same exercise can be planned on two days. A day that was
        // trained wins over one that wasn't, so its progress isn't lost.
        if (session != null || !trained.contains(we.exerciseId)) {
          out[we.exerciseId] = _Carry(current, next);
        }
        if (session != null) trained.add(we.exerciseId);
      }
    }
    return out;
  }

  /// Rebuilds this week's plan (after "Edit plan" or choosing another
  /// program). Finished sessions are kept in history.
  Future<String?> regenerateCurrent({String? templateId, DateTime? now}) async {
    final today = now ?? _now;
    final existing = await _planForWeek(dateKey(mondayOf(today)));
    if (existing != null) {
      final at = DateTime.now().toUtc();
      await (_db.update(_db.workoutPlans)
            ..where((t) => t.id.equals(existing.id)))
          .write(WorkoutPlansCompanion(deletedAt: Value(at)));
    }
    return await ensureCurrentPlan(now: today, forceTemplateId: templateId);
  }

  Future<PlanView?> loadPlan(String planId) async {
    final plan = await (_db.select(
      _db.workoutPlans,
    )..where((t) => t.id.equals(planId))).getSingleOrNull();
    if (plan == null || plan.deletedAt != null) return null;
    final days =
        await (_db.select(_db.workoutDays)
              ..where((t) => t.planId.equals(planId) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.weekday)]))
            .get();
    final ids = days.map((d) => d.id).toList();
    final exercises =
        await (_db.select(_db.workoutExercises)
              ..where((t) => t.dayId.isIn(ids) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
            .get();
    return PlanView(plan, [
      for (final d in days)
        PlanDayView(d, exercises.where((e) => e.dayId == d.id).toList()),
    ]);
  }

  /// The plan, re-read on every write to a plan table. (A constant
  /// trigger query would not work: Drift drops stream events whose result
  /// didn't change.)
  Stream<PlanView?> watchPlan(String planId) async* {
    yield await loadPlan(planId);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.workoutPlans,
        _db.workoutDays,
        _db.workoutExercises,
      ]),
    )) {
      yield await loadPlan(planId);
    }
  }

  Future<void> swapExercise(String workoutExerciseId, String newExerciseId) =>
      _db.transaction(() async {
        final row = await (_db.select(
          _db.workoutExercises,
        )..where((t) => t.id.equals(workoutExerciseId))).getSingle();
        await (_db.update(
          _db.workoutExercises,
        )..where((t) => t.id.equals(workoutExerciseId))).write(
          WorkoutExercisesCompanion(
            exerciseId: Value(newExerciseId),
            swappedFromExerciseId: Value(
              row.swappedFromExerciseId ?? row.exerciseId,
            ),
            // A different exercise starts from its own weight.
            targetWeightKg: const Value(null),
            updatedAt: Value(DateTime.now().toUtc()),
            syncState: const Value('dirty'),
          ),
        );
      });

  /// Drag-to-reschedule: [dayIdsInOrder] lists the plan's 7 days in their
  /// new Monday → Sunday order.
  Future<void> reorderDays(List<String> dayIdsInOrder) =>
      _db.transaction(() async {
        for (final (i, id) in dayIdsInOrder.indexed) {
          await (_db.update(
            _db.workoutDays,
          )..where((t) => t.id.equals(id))).write(
            WorkoutDaysCompanion(
              weekday: Value(i + 1),
              updatedAt: Value(DateTime.now().toUtc()),
              syncState: const Value('dirty'),
            ),
          );
        }
      });

  Future<void> setDayComplete(String dayId, {required bool done}) =>
      (_db.update(_db.workoutDays)..where((t) => t.id.equals(dayId))).write(
        WorkoutDaysCompanion(
          completedAt: Value(done ? DateTime.now() : null),
          updatedAt: Value(DateTime.now().toUtc()),
          syncState: const Value('dirty'),
        ),
      );

  // ── Sessions ────────────────────────────────────────────────────────

  /// The unfinished session (restored after the app is killed).
  Future<WorkoutSessionRow?> activeSession() =>
      (_db.select(_db.workoutSessions)
            ..where((t) => t.deletedAt.isNull() & t.endedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
            ..limit(1))
          .getSingleOrNull();

  Stream<WorkoutSessionRow?> watchActiveSession() =>
      (_db.select(_db.workoutSessions)
            ..where((t) => t.deletedAt.isNull() & t.endedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
            ..limit(1))
          .watchSingleOrNull();

  /// Starts a session for a plan day (or resumes the one in progress).
  Future<String> startSession({
    required String dayId,
    required String title,
  }) async {
    final active = await activeSession();
    if (active != null) return active.id;
    final id = newId();
    await _db
        .into(_db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            dayId: Value(dayId),
            title: title,
            startedAt: DateTime.now(),
          ),
        );
    return id;
  }

  Future<SessionView?> loadSession(String id) async {
    final s = await (_db.select(
      _db.workoutSessions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (s == null) return null;
    final logs =
        await (_db.select(_db.setLogs)
              ..where((t) => t.sessionId.equals(id) & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.loggedAt)]))
            .get();
    PlanDayView? day;
    if (s.dayId case final dayId?) {
      final d = await (_db.select(
        _db.workoutDays,
      )..where((t) => t.id.equals(dayId))).getSingleOrNull();
      if (d != null) {
        final ex =
            await (_db.select(_db.workoutExercises)
                  ..where((t) => t.dayId.equals(dayId) & t.deletedAt.isNull())
                  ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
                .get();
        day = PlanDayView(d, ex);
      }
    }
    return SessionView(s, logs, day);
  }

  /// The session, re-read on every write to session, log or plan rows.
  Stream<SessionView?> watchSession(String id) async* {
    yield await loadSession(id);
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.workoutSessions,
        _db.setLogs,
        _db.workoutExercises,
      ]),
    )) {
      yield await loadSession(id);
    }
  }

  Future<void> logSet({
    required String sessionId,
    required String exerciseId,
    required String? workoutExerciseId,
    required int setIndex,
    required int reps,
    double? weightKg,
    bool pain = false,
  }) => _db
      .into(_db.setLogs)
      .insert(
        SetLogsCompanion.insert(
          id: newId(),
          sessionId: sessionId,
          exerciseId: exerciseId,
          workoutExerciseId: Value(workoutExerciseId),
          setIndex: setIndex,
          reps: reps,
          weightKg: Value(weightKg),
          painFlag: Value(pain),
          loggedAt: DateTime.now(),
        ),
      );

  Future<void> setCurrentIndex(String sessionId, int index) =>
      (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId)))
          .write(WorkoutSessionsCompanion(currentIndex: Value(index)));

  Future<void> pause(String sessionId) =>
      (_db.update(_db.workoutSessions)
            ..where((t) => t.id.equals(sessionId) & t.pausedAt.isNull()))
          .write(WorkoutSessionsCompanion(pausedAt: Value(DateTime.now())));

  Future<void> resume(String sessionId) async {
    final s = await (_db.select(
      _db.workoutSessions,
    )..where((t) => t.id.equals(sessionId))).getSingle();
    final p = s.pausedAt;
    if (p == null) return;
    await (_db.update(
      _db.workoutSessions,
    )..where((t) => t.id.equals(sessionId))).write(
      WorkoutSessionsCompanion(
        pausedAt: const Value(null),
        pausedSeconds: Value(
          s.pausedSeconds + DateTime.now().difference(p).inSeconds,
        ),
      ),
    );
  }

  /// Ends a session: totals, PRs and the day marked complete.
  Future<SessionSummary> finishSession(
    String sessionId, {
    DateTime? now,
  }) async {
    final at = now ?? DateTime.now();
    final view = (await loadSession(sessionId))!;
    if (view.isPaused) await resume(sessionId);
    final fresh = (await loadSession(sessionId))!;
    final logs = fresh.logs.where((l) => !l.painFlag).toList();
    final volume = logs.fold<double>(
      0,
      (sum, l) => sum + (l.weightKg ?? 0) * l.reps,
    );
    final records = <NewRecord>[];

    await _db.transaction(() async {
      final byExercise = <String, List<SetLogRow>>{};
      for (final l in fresh.logs) {
        byExercise.putIfAbsent(l.exerciseId, () => []).add(l);
      }
      for (final MapEntry(key: exId, value: sets) in byExercise.entries) {
        final ex = exerciseById[exId];
        if (ex == null) continue;
        final best = await bestRecords(exId);
        final prs = detectPrs(
          sets: [
            for (final l in sets)
              (reps: l.reps, weightKg: l.weightKg, pain: l.painFlag),
          ],
          best: best,
        );
        for (final MapEntry(key: type, :value) in prs.entries) {
          await _db
              .into(_db.personalRecords)
              .insert(
                PersonalRecordsCompanion.insert(
                  id: newId(),
                  exerciseId: exId,
                  type: type.db,
                  value: value,
                  sessionId: Value(sessionId),
                  achievedAt: at,
                ),
              );
          records.add((exercise: ex, type: type, value: value));
        }
      }
      await (_db.update(
        _db.workoutSessions,
      )..where((t) => t.id.equals(sessionId))).write(
        WorkoutSessionsCompanion(
          endedAt: Value(at),
          totalSets: Value(logs.length),
          totalVolumeKg: Value(double.parse(volume.toStringAsFixed(2))),
          updatedAt: Value(at.toUtc()),
          syncState: const Value('dirty'),
        ),
      );
      if (fresh.session.dayId case final dayId? when logs.isNotEmpty) {
        await setDayComplete(dayId, done: true);
      }
    });
    final ended = (await loadSession(sessionId))!;
    return SessionSummary(
      seconds: ended.elapsedSeconds(at),
      exercises: logs.map((l) => l.exerciseId).toSet().length,
      sets: logs.length,
      volumeKg: volume,
      records: records,
    );
  }

  Future<void> rateSession(String sessionId, SessionRating rating) =>
      (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId)))
          .write(WorkoutSessionsCompanion(rating: Value(rating.name)));

  /// Abandon an unfinished session (logs are discarded).
  Future<void> discardSession(String sessionId) async {
    final at = DateTime.now().toUtc();
    await (_db.update(_db.workoutSessions)
          ..where((t) => t.id.equals(sessionId)))
        .write(WorkoutSessionsCompanion(deletedAt: Value(at)));
    await (_db.update(_db.setLogs)..where((t) => t.sessionId.equals(sessionId)))
        .write(SetLogsCompanion(deletedAt: Value(at)));
  }

  // ── History and records ────────────────────────────────────────────

  Future<Map<PrType, double>> bestRecords(String exerciseId) async {
    final rows =
        await (_db.select(_db.personalRecords)..where(
              (t) => t.exerciseId.equals(exerciseId) & t.deletedAt.isNull(),
            ))
            .get();
    final out = <PrType, double>{};
    for (final r in rows) {
      final type = PrType.values.firstWhere((t) => t.db == r.type);
      if (r.value > (out[type] ?? 0)) out[type] = r.value;
    }
    return out;
  }

  Stream<List<WorkoutSessionRow>> watchHistory() =>
      (_db.select(_db.workoutSessions)
            ..where((t) => t.deletedAt.isNull() & t.endedAt.isNotNull())
            ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
          .watch();

  /// Best value per exercise and type.
  Stream<List<PersonalRecordRow>> watchBestRecords() =>
      (_db.select(_db.personalRecords)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.achievedAt)]))
          .watch()
          .map((rows) {
            final best = <String, PersonalRecordRow>{};
            for (final r in rows) {
              final key = '${r.exerciseId}|${r.type}';
              if (best[key] == null || r.value > best[key]!.value) {
                best[key] = r;
              }
            }
            return best.values.toList()
              ..sort((a, b) => b.achievedAt.compareTo(a.achievedAt));
          });

  /// Finished sessions since Monday (Home "This week").
  Stream<int> watchSessionsThisWeek({DateTime? now}) {
    final from = mondayOf(now ?? DateTime.now());
    return (_db.select(_db.workoutSessions)..where(
          (t) =>
              t.deletedAt.isNull() &
              t.endedAt.isNotNull() &
              t.startedAt.isBiggerOrEqualValue(from),
        ))
        .watch()
        .map((rows) => rows.length);
  }
}

class _Carry {
  const _Carry(this.current, this.next);

  final Prescription current;
  final Prescription next;
}

@Riverpod(keepAlive: true)
WorkoutRepository workoutRepository(Ref ref) =>
    WorkoutRepository(ref.watch(appDatabaseProvider));

/// This week's plan, generated on first read. Null before onboarding.
@riverpod
Stream<PlanView?> currentPlan(Ref ref) async* {
  ref.watch(onboardingStatusProvider);
  final repo = ref.watch(workoutRepositoryProvider);
  final id = await repo.ensureCurrentPlan();
  if (id == null) {
    yield null;
    return;
  }
  yield* repo.watchPlan(id);
}

@riverpod
Stream<int> sessionsThisWeek(Ref ref) =>
    ref.watch(workoutRepositoryProvider).watchSessionsThisWeek();

@riverpod
Stream<SessionView?> sessionView(Ref ref, String sessionId) =>
    ref.watch(workoutRepositoryProvider).watchSession(sessionId);
