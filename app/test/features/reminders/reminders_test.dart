import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/reminders/data/reminder_repository.dart';
import 'package:vytor_ai/features/reminders/presentation/reminders_screen.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';

import '../../helpers/onboarding_fixtures.dart';
import '../../helpers/pump_themed.dart';

class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.allow = true});

  bool allow;
  int permissionAsks = 0;
  List<ScheduledReminder> scheduled = const [];

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return allow;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders) async =>
      scheduled = reminders;
}

void main() {
  group('planReminders', () {
    test('nothing when all are off', () {
      expect(
        planReminders(
          [
            for (final k in ReminderKind.values)
              Reminder(kind: k, enabled: false, minuteOfDay: k.defaultMinute),
          ],
          trainingWeekdays: {1, 3, 5},
        ),
        isEmpty,
      );
    });

    test('workout on training days, water x3 before midnight, meals daily', () {
      final plan = planReminders(
        [
          const Reminder(
            kind: ReminderKind.workout,
            enabled: true,
            minuteOfDay: 18 * 60,
          ),
          const Reminder(
            kind: ReminderKind.water,
            enabled: true,
            minuteOfDay: 19 * 60,
          ),
          const Reminder(
            kind: ReminderKind.lunch,
            enabled: true,
            minuteOfDay: 13 * 60,
          ),
        ],
        trainingWeekdays: {5, 1, 3},
      );
      final workout = plan.where((p) => p.weekday != null).toList();
      expect(workout.map((p) => p.weekday), [1, 3, 5]);
      final water = plan.where((p) => p.title == 'Water break').toList();
      expect(water.map((p) => p.minuteOfDay), [
        19 * 60,
        22 * 60,
      ], reason: '01:00 would be the next day, so it is skipped');
      final lunch = plan.singleWhere((p) => p.title == 'Lunch time');
      expect(lunch.weekday, isNull);
      expect(
        plan.map((p) => p.id).toSet(),
        hasLength(plan.length),
        reason: 'unique notification ids',
      );
    });
  });

  group('ReminderRepository', () {
    late AppDatabase db;
    late FakeScheduler scheduler;
    late ReminderRepository repo;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      scheduler = FakeScheduler();
      repo = ReminderRepository(db, scheduler);
      await SettingsRepository(db).loadThemeSettings();
      await ProfileRepository(db).saveOnboarding(j1, deficitPct: 15);
      await WorkoutRepository(db).ensureCurrentPlan();
    });
    tearDown(() => db.close());

    test('defaults are off; turning one on asks permission once', () async {
      expect((await repo.load()).every((r) => !r.enabled), isTrue);
      expect(await repo.save(ReminderKind.workout, enabled: true), isTrue);
      expect(scheduler.permissionAsks, 1);
      expect(scheduler.scheduled.every((s) => s.weekday != null), isTrue);
      expect(
        scheduler.scheduled,
        isNotEmpty,
        reason: 'J1 plan has training days',
      );

      await repo.save(ReminderKind.workout, minute: 7 * 60);
      expect(scheduler.permissionAsks, 1, reason: 'already on');
      expect(scheduler.scheduled.first.minuteOfDay, 7 * 60);

      await repo.save(ReminderKind.workout, enabled: false);
      expect(scheduler.scheduled, isEmpty);
    });

    test('permission refused: stays off, nothing scheduled', () async {
      scheduler.allow = false;
      expect(await repo.save(ReminderKind.water, enabled: true), isFalse);
      expect(
        (await repo.load())
            .firstWhere((r) => r.kind == ReminderKind.water)
            .enabled,
        isFalse,
      );
      expect(scheduler.scheduled, isEmpty);
    });
  });

  testWidgets('Reminders screen: all off, toggle schedules, 1.3x text fits', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => closeDb(tester, db));
    final scheduler = FakeScheduler();
    await pumpThemed(
      tester,
      const RemindersScreen(),
      combo: allThemes.first,
      size: const Size(360, 740),
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        reminderSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNWidgets(5));
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      await tester.tap(find.byType(Switch).at(2));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(scheduler.scheduled.single.title, 'Breakfast time');
    expect(tester.widget<Switch>(find.byType(Switch).at(2)).value, isTrue);
  });
}
