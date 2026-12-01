import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/features/progress/domain/analytics.dart';
import 'package:vytor_ai/features/progress/domain/milestones.dart';

SessionStat session(DateTime at, {int minutes = 45, double volume = 1000}) =>
    (startedAt: at, minutes: minutes, volumeKg: volume, sets: 12);

void main() {
  // Wednesday.
  final now = DateTime(2026, 12, 2, 18);

  group('weeklyTraining', () {
    test('8 Monday weeks, oldest first, empty weeks kept', () {
      final weeks = weeklyTraining([
        session(DateTime(2026, 11, 30, 7)), // this week (Mon)
        session(DateTime(2026, 12, 2, 7), minutes: 30), // this week
        session(DateTime(2026, 11, 18, 7)), // 2 weeks ago
        session(DateTime(2026, 9)), // outside the window
      ], now: now);
      expect(weeks, hasLength(8));
      expect(weeks.last.weekStart, DateTime(2026, 11, 30));
      expect(weeks.last.sessions, 2);
      expect(weeks.last.minutes, 75);
      expect(weeks[5].sessions, 1);
      expect(weeks[6].sessions, 0, reason: 'a gap is shown, not skipped');
      expect(weeks.first.weekStart, DateTime(2026, 10, 12));
    });
  });

  test('weightTrend averages the previous 7 days only', () {
    final trend = weightTrend([
      (date: DateTime(2026, 11), kg: 70),
      (date: DateTime(2026, 11, 3), kg: 69),
      (date: DateTime(2026, 11, 20), kg: 66),
    ]);
    expect(trend.map((t) => t.kg), [70, 69.5, 66]);
  });

  test('strengthTrend: best Epley e1RM per day; >10 reps ignored', () {
    final sets = <SetStat>[
      (
        exerciseId: 'squat',
        loggedAt: DateTime(2026, 11, 1, 9),
        reps: 5,
        weightKg: 60,
      ),
      (
        exerciseId: 'squat',
        loggedAt: DateTime(2026, 11, 1, 9, 5),
        reps: 8,
        weightKg: 55,
      ),
      (
        exerciseId: 'squat',
        loggedAt: DateTime(2026, 11, 8),
        reps: 15,
        weightKg: 50,
      ),
      (
        exerciseId: 'squat',
        loggedAt: DateTime(2026, 11, 15),
        reps: 5,
        weightKg: 65,
      ),
      (
        exerciseId: 'row',
        loggedAt: DateTime(2026, 11, 15),
        reps: 5,
        weightKg: 40,
      ),
    ];
    final t = strengthTrend(sets, 'squat');
    expect(t.map((p) => p.date), [DateTime(2026, 11), DateTime(2026, 11, 15)]);
    expect(t.first.e1rm, 70.0, reason: '60 × (1 + 5/30) beats 55 × (1 + 8/30)');
    expect(t.last.e1rm, 75.8);
    expect(chartableExercises(sets), ['squat'], reason: 'row has one day');
  });

  test('adherence: null without data, ratio otherwise', () {
    expect(workoutAdherence(const [], now: now), isNull);
    final days = <PlannedDay>[
      (date: DateTime(2026, 11, 30), training: true, done: true),
      (date: DateTime(2026, 12), training: false, done: false),
      (date: DateTime(2026, 12, 2), training: true, done: false),
      (date: DateTime(2026, 12, 4), training: true, done: false), // future
    ];
    expect(workoutAdherence(days, now: now), 0.5);

    expect(nutritionAdherence(const []), isNull);
    expect(
      nutritionAdherence([
        (date: DateTime(2026, 11, 30), kcal: 1800, targetKcal: 1700),
        (date: DateTime(2026, 12), kcal: 2300, targetKcal: 1700),
        (date: DateTime(2026, 12, 2), kcal: 0, targetKcal: 1700),
      ]),
      0.5,
      reason: 'unlogged days are left out',
    );
  });

  test('weekStreak counts back from this or last week', () {
    expect(weekStreak(const [], now: now), 0);
    expect(
      weekStreak([
        session(DateTime(2026, 11, 25)),
        session(DateTime(2026, 11, 18)),
        session(DateTime(2026, 11, 4)),
      ], now: now),
      2,
      reason: 'no session yet this week still keeps last week’s streak',
    );
  });

  group('milestones', () {
    test('awarded only from logged data, with progress otherwise', () {
      final list = milestones(
        ProgressFacts(
          sessions: [
            for (var i = 0; i < 3; i++) session(DateTime(2026, 11, 30)),
          ],
          weighIns: [
            (date: DateTime(2026, 11), kg: 72),
            (date: DateTime(2026, 12), kg: 70.4),
          ],
          prCount: 0,
          now: now,
          goalIsLoss: true,
        ),
      );
      final byId = {for (final m in list) m.id: m};
      expect(byId['first_workout']!.achieved, isTrue);
      expect(byId['workouts_10']!.achieved, isFalse);
      expect(byId['workouts_10']!.progress, closeTo(0.3, 1e-9));
      expect(byId['first_pr']!.achieved, isFalse);
      expect(byId['weight_lost_1']!.achieved, isTrue);
      expect(byId['weight_lost_2.5']!.achieved, isFalse);
      expect(byId['weight_lost_2.5']!.detail, '1.6 of 2.5 kg');
    });

    test('no weight milestones without a weight goal', () {
      final list = milestones(
        ProgressFacts(
          sessions: const [],
          weighIns: [
            (date: DateTime(2026, 11), kg: 72),
            (date: DateTime(2026, 12), kg: 70),
          ],
          prCount: 0,
          now: now,
        ),
      );
      expect(list.where((m) => m.id.startsWith('weight_')), isEmpty);
    });
  });
}
