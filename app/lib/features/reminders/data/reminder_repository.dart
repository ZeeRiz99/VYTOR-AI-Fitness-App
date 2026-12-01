import 'dart:async';
import 'dart:developer' as developer;

import 'package:drift/drift.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';

enum ReminderKind {
  workout('Workout', 'On your planned training days', 18 * 60),
  water('Water', 'Three nudges, three hours apart', 10 * 60),
  breakfast('Breakfast', 'Daily', 8 * 60),
  lunch('Lunch', 'Daily', 13 * 60),
  dinner('Dinner', 'Daily', 19 * 60 + 30);

  ReminderKind(this.label, this.detail, this.defaultMinute);
  final String label;
  final String detail;
  final int defaultMinute;
}

class Reminder {
  const Reminder({
    required this.kind,
    required this.enabled,
    required this.minuteOfDay,
  });

  final ReminderKind kind;
  final bool enabled;
  final int minuteOfDay;
}

/// One notification to schedule: weekly on [weekday] (1 = Monday) or, when
/// null, every day; at [minuteOfDay] local time.
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.minuteOfDay,
    this.weekday,
  });

  final int id;
  final String title;
  final String body;
  final int minuteOfDay;
  final int? weekday;

  @override
  String toString() => 'Scheduled($id, $weekday, $minuteOfDay)';
}

/// Plans the notifications for a set of reminders. Pure, so it's tested
/// without the plugin.
List<ScheduledReminder> planReminders(
  List<Reminder> reminders, {
  required Set<int> trainingWeekdays,
}) {
  final out = <ScheduledReminder>[];
  for (final r in reminders.where((r) => r.enabled)) {
    switch (r.kind) {
      case ReminderKind.workout:
        for (final d in trainingWeekdays.toList()..sort()) {
          out.add(
            ScheduledReminder(
              id: 100 + d,
              title: 'Workout today',
              body: "Your session is planned for today. Let's go!",
              minuteOfDay: r.minuteOfDay,
              weekday: d,
            ),
          );
        }
      case ReminderKind.water:
        for (var i = 0; i < 3; i++) {
          final m = r.minuteOfDay + i * 180;
          if (m > 1439) break;
          out.add(
            ScheduledReminder(
              id: 200 + i,
              title: 'Water break',
              body: 'Have a glass of water and log it.',
              minuteOfDay: m,
            ),
          );
        }
      case ReminderKind.breakfast || ReminderKind.lunch || ReminderKind.dinner:
        out.add(
          ScheduledReminder(
            id: 300 + r.kind.index,
            title: '${r.kind.label} time',
            body: 'See your planned ${r.kind.label.toLowerCase()} and log it.',
            minuteOfDay: r.minuteOfDay,
          ),
        );
    }
  }
  return out;
}

/// Puts planned reminders on the phone. An interface so tests and
/// screenshots never touch the plugin.
abstract interface class ReminderScheduler {
  Future<bool> requestPermission();
  Future<void> replaceAll(List<ScheduledReminder> reminders);
}

class LocalNotificationScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Workout, water and meal reminders',
    ),
  );

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders) async {
    await _init();
    await _plugin.cancelAllPendingNotifications();
    final now = DateTime.now();
    for (final r in reminders) {
      // Next local occurrence, expressed in UTC (the device's zone name
      // isn't available without another package). Repeats keep the same
      // UTC time, which matches local time in zones without daylight
      // saving (see docs/BACKLOG.md).
      var next = DateTime(
        now.year,
        now.month,
        now.day,
        r.minuteOfDay ~/ 60,
        r.minuteOfDay % 60,
      );
      while (!next.isAfter(now) ||
          (r.weekday != null && next.weekday != r.weekday)) {
        next = next.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: r.id,
        scheduledDate: tz.TZDateTime.from(next.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: r.title,
        body: r.body,
        matchDateTimeComponents: r.weekday == null
            ? DateTimeComponents.time
            : DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }
}

class ReminderRepository {
  ReminderRepository(this._db, this._scheduler);

  final AppDatabase _db;
  final ReminderScheduler _scheduler;

  Future<List<Reminder>> load() async {
    final rows = {
      for (final r in await _db.select(_db.reminders).get()) r.kind: r,
    };
    return [
      for (final k in ReminderKind.values)
        Reminder(
          kind: k,
          enabled: rows[k.name]?.enabled ?? false,
          minuteOfDay: rows[k.name]?.minuteOfDay ?? k.defaultMinute,
        ),
    ];
  }

  Stream<List<Reminder>> watch() async* {
    yield await load();
    await for (final _ in _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.reminders]),
    )) {
      yield await load();
    }
  }

  /// Saves one reminder and reschedules everything. Turning one on asks
  /// for notification permission; returns false if it was refused.
  Future<bool> save(ReminderKind kind, {bool? enabled, int? minute}) async {
    final current = (await load()).firstWhere((r) => r.kind == kind);
    final on = enabled ?? current.enabled;
    if (on && !current.enabled && !await _scheduler.requestPermission()) {
      return false;
    }
    await _db
        .into(_db.reminders)
        .insertOnConflictUpdate(
          RemindersCompanion.insert(
            kind: kind.name,
            enabled: Value(on),
            minuteOfDay: minute ?? current.minuteOfDay,
          ),
        );
    await reschedule();
    return true;
  }

  /// Training weekdays of the current (non-archived) plan.
  Future<Set<int>> _trainingWeekdays() async {
    final plan =
        await (_db.select(_db.workoutPlans)
              ..where((t) => t.deletedAt.isNull() & t.status.equals('active'))
              ..orderBy([(t) => OrderingTerm.desc(t.weekStart)])
              ..limit(1))
            .getSingleOrNull();
    if (plan == null) return {};
    final days =
        await (_db.select(_db.workoutDays)..where(
              (t) =>
                  t.planId.equals(plan.id) &
                  t.deletedAt.isNull() &
                  t.kind.equals('training'),
            ))
            .get();
    return {for (final d in days) d.weekday};
  }

  /// Re-plans all notifications (on save and at app start, so a new
  /// week's training days are picked up).
  Future<void> reschedule() async {
    try {
      await _scheduler.replaceAll(
        planReminders(
          await load(),
          trainingWeekdays: await _trainingWeekdays(),
        ),
      );
    } on Object catch (e) {
      developer.log('reminders not scheduled', name: 'reminders', error: e);
    }
  }
}

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => LocalNotificationScheduler(),
);

final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => ReminderRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(reminderSchedulerProvider),
  ),
);

final StreamProvider<List<Reminder>> remindersProvider =
    StreamProvider.autoDispose<List<Reminder>>(
      (ref) => ref.watch(reminderRepositoryProvider).watch(),
    );

/// Read once at app start: re-plans reminders in the background.
final reminderStartupProvider = Provider<void>((ref) {
  unawaited(ref.read(reminderRepositoryProvider).reschedule());
});
