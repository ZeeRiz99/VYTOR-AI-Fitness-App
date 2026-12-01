import 'package:drift/drift.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

/// Six weeks of believable logs for a J1 user (profile must exist):
/// weigh-ins drifting down, tape, workouts with progressing lifts, a PR
/// and this week's food. Relative to [now] so charts always have data.
Future<void> seedProgress(AppDatabase db, {DateTime? now}) async {
  final today = now ?? DateTime.now();
  final day = DateTime(today.year, today.month, today.day);
  final tracking = TrackingRepository(db);

  for (var i = 0; i < 12; i++) {
    final d = day.subtract(Duration(days: 42 - i * 3 - (i.isEven ? 0 : 1)));
    final wobble = (i % 3 == 0) ? 0.3 : (i % 3 == 1 ? -0.2 : 0.1);
    await tracking.logWeight(68 - i * 0.18 + wobble, day: d);
  }
  await tracking.logTape({
    Tape.waist: 82,
    Tape.hip: 101,
  }, day: day.subtract(const Duration(days: 35)));
  await tracking.logTape({
    Tape.waist: 79.5,
    Tape.hip: 99.5,
    Tape.thigh: 57,
  }, day: day.subtract(const Duration(days: 2)));

  var n = 0;
  for (var week = 5; week >= 0; week--) {
    final perWeek = week == 3 ? 2 : 3;
    for (var k = 0; k < perWeek; k++) {
      final start = day
          .subtract(Duration(days: week * 7 + (6 - k * 2)))
          .add(const Duration(hours: 7));
      if (start.isAfter(today)) continue;
      final id = 's${n++}';
      final minutes = 38 + (k * 7) + (week.isEven ? 4 : 0);
      await db
          .into(db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              id: id,
              title: 'Full body',
              startedAt: start,
              endedAt: Value(start.add(Duration(minutes: minutes))),
              totalSets: const Value(14),
              totalVolumeKg: Value(1800 + (5 - week) * 120.0),
            ),
          );
      final progress = (5 - week) * 1.0;
      for (final (ex, base, reps) in const [
        ('goblet_squat', 14.0, 10),
        ('dumbbell_bench_press', 10.0, 8),
        ('dumbbell_row', 12.0, 10),
      ]) {
        for (var set = 0; set < 3; set++) {
          await db
              .into(db.setLogs)
              .insert(
                SetLogsCompanion.insert(
                  id: '$id-$ex-$set',
                  sessionId: id,
                  exerciseId: ex,
                  setIndex: set,
                  reps: reps,
                  weightKg: Value(base + progress + (k == 2 ? 1 : 0)),
                  loggedAt: start.add(Duration(minutes: 5 + set * 3)),
                ),
              );
        }
      }
    }
  }
  // A workout finished earlier today.
  final todayStart = today.subtract(const Duration(minutes: 50));
  await db
      .into(db.workoutSessions)
      .insert(
        WorkoutSessionsCompanion.insert(
          id: 's-today',
          title: 'Full body',
          startedAt: todayStart,
          endedAt: Value(todayStart.add(const Duration(minutes: 44))),
          totalSets: const Value(14),
          totalVolumeKg: const Value(2500),
        ),
      );

  // This week's planned training days up to today were done (finishing a
  // planned workout marks its day complete).
  await (db.update(db.workoutDays)..where(
        (t) =>
            t.kind.equals('training') &
            t.weekday.isSmallerOrEqualValue(today.weekday),
      ))
      .write(WorkoutDaysCompanion(completedAt: Value(today)));

  await db
      .into(db.personalRecords)
      .insert(
        PersonalRecordsCompanion.insert(
          id: 'pr1',
          exerciseId: 'goblet_squat',
          type: 'max_weight',
          value: 20,
          achievedAt: day.subtract(const Duration(days: 2)),
        ),
      );

  for (var i = 0; i < 5; i++) {
    final d = day.subtract(Duration(days: i));
    await db
        .into(db.foodLogs)
        .insert(
          FoodLogsCompanion.insert(
            id: 'f$i',
            loggedOn: dateKey(d),
            name: 'Day total',
            grams: 1000,
            kcal: i == 3 ? 2150 : 1640 + i * 20,
            proteinG: 110,
            carbsG: 170,
            fatG: 55,
          ),
        );
  }
}
