import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/progress/domain/analytics.dart';

/// Everything the Progress charts read, gathered from the logs.
class ProgressData {
  const ProgressData({
    required this.sessions,
    required this.sets,
    required this.plannedDays,
    required this.intakeDays,
    required this.prCount,
    required this.goal,
  });

  final List<SessionStat> sessions;
  final List<SetStat> sets;
  final List<PlannedDay> plannedDays;
  final List<IntakeDay> intakeDays;
  final int prCount;

  /// The primary goal key (e.g. `weight_loss`), or null.
  final String? goal;
}

class ProgressRepository {
  ProgressRepository(this._db);

  final AppDatabase _db;

  Future<ProgressData> load({DateTime? now}) async {
    final today = now ?? DateTime.now();

    final sessionRows =
        await (_db.select(_db.workoutSessions)
              ..where((t) => t.deletedAt.isNull() & t.endedAt.isNotNull())
              ..orderBy([(t) => OrderingTerm.asc(t.startedAt)]))
            .get();
    final sessions = [
      for (final s in sessionRows)
        (
          startedAt: s.startedAt.toLocal(),
          minutes:
              ((s.endedAt!.difference(s.startedAt).inSeconds -
                          s.pausedSeconds) /
                      60)
                  .round()
                  .clamp(0, 600),
          volumeKg: s.totalVolumeKg,
          sets: s.totalSets,
        ),
    ];

    final setRows = await (_db.select(
      _db.setLogs,
    )..where((t) => t.deletedAt.isNull() & t.completed.equals(true))).get();
    final sets = [
      for (final s in setRows)
        (
          exerciseId: s.exerciseId,
          loggedAt: s.loggedAt.toLocal(),
          reps: s.reps,
          weightKg: s.weightKg,
        ),
    ];

    final plans =
        await (_db.select(_db.workoutPlans)..where(
              (t) =>
                  t.deletedAt.isNull() & t.status.isNotIn(const ['archived']),
            ))
            .get();
    final weekOf = {for (final p in plans) p.id: DateTime.parse(p.weekStart)};
    final dayRows = await (_db.select(
      _db.workoutDays,
    )..where((t) => t.deletedAt.isNull() & t.planId.isIn(weekOf.keys))).get();
    final plannedDays = [
      for (final d in dayRows)
        (
          date: weekOf[d.planId]!.add(Duration(days: d.weekday - 1)),
          training: d.kind == 'training',
          done: d.completedAt != null,
        ),
    ];

    // Food eaten per day over the last 4 weeks, against that week's target.
    final from = dateKey(today.subtract(const Duration(days: 27)));
    final logs =
        await (_db.select(_db.foodLogs)..where(
              (t) =>
                  t.deletedAt.isNull() & t.loggedOn.isBiggerOrEqualValue(from),
            ))
            .get();
    final kcalByDay = <String, double>{};
    for (final l in logs) {
      kcalByDay[l.loggedOn] = (kcalByDay[l.loggedOn] ?? 0) + l.kcal;
    }
    final nPlans = await (_db.select(
      _db.nutritionPlans,
    )..where((t) => t.deletedAt.isNull())).get();
    final targetByWeek = {for (final p in nPlans) p.weekStart: p.targetKcal};
    final intakeDays = [
      for (final e in kcalByDay.entries)
        () {
          final date = DateTime.parse(e.key);
          return (
            date: date,
            kcal: e.value,
            targetKcal: targetByWeek[dateKey(mondayOf(date))] ?? 0,
          );
        }(),
    ];

    final prCount =
        await (_db.selectOnly(_db.personalRecords)
              ..addColumns([_db.personalRecords.id.count()])
              ..where(_db.personalRecords.deletedAt.isNull()))
            .map((r) => r.read(_db.personalRecords.id.count()) ?? 0)
            .getSingle();

    final goal =
        await (_db.select(_db.fitnessGoals)
              ..where(
                (t) =>
                    t.deletedAt.isNull() &
                    t.priority.equals('primary') &
                    t.active.equals(true),
              )
              ..limit(1))
            .getSingleOrNull();

    return ProgressData(
      sessions: sessions,
      sets: sets,
      plannedDays: plannedDays,
      intakeDays: intakeDays,
      prCount: prCount,
      goal: goal?.goal,
    );
  }

  /// Reloads whenever a log the charts use changes.
  Stream<ProgressData> watch() async* {
    yield await load();
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.workoutSessions,
        _db.setLogs,
        _db.workoutDays,
        _db.workoutPlans,
        _db.foodLogs,
        _db.nutritionPlans,
        _db.personalRecords,
        _db.fitnessGoals,
      ]),
    )) {
      yield await load();
    }
  }
}

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(appDatabaseProvider)),
);

final StreamProvider<ProgressData> progressDataProvider =
    StreamProvider.autoDispose<ProgressData>(
      (ref) => ref.watch(progressRepositoryProvider).watch(),
    );
