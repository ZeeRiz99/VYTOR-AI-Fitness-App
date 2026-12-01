import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/utils/id.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';

part 'tracking_repository.g.dart';

/// Tape measurement sites.
enum Tape {
  waist('Waist'),
  hip('Hips'),
  chest('Chest'),
  arm('Upper arm'),
  thigh('Thigh');

  Tape(this.label);
  final String label;

  /// Plausible range in cm (matches the database and server checks).
  (double, double) get range => switch (this) {
    Tape.arm => (10, 100),
    Tape.thigh => (20, 150),
    _ => (30, 250),
  };
}

/// One day's tape measurements (cm).
class TapeEntry {
  const TapeEntry({required this.date, required this.values});

  final DateTime date;
  final Map<Tape, double> values;
}

/// Water and weight logging. Everything is local-first; rows are soft
/// deleted so sync (Phase 8) can propagate removals.
class TrackingRepository {
  TrackingRepository(this._db);

  final AppDatabase _db;

  static const glassMl = 250;

  DateTime _midnight(DateTime now) => DateTime(now.year, now.month, now.day);

  /// Total water logged today (local day), updating live.
  Stream<int> watchWaterToday({DateTime? now}) {
    final from = _midnight(now ?? DateTime.now());
    final q = _db.select(_db.waterLogs)
      ..where(
        (t) => t.deletedAt.isNull() & t.loggedAt.isBiggerOrEqualValue(from),
      );
    return q.watch().map((rows) => rows.fold(0, (sum, r) => sum + r.ml));
  }

  Future<void> addWater({int ml = glassMl, DateTime? at}) => _db
      .into(_db.waterLogs)
      .insert(
        WaterLogsCompanion.insert(
          id: newId(),
          loggedAt: at ?? DateTime.now(),
          ml: ml,
        ),
      );

  /// Removes today's most recent glass. Returns false if there is none.
  Future<bool> undoLastWater({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final last =
        await (_db.select(_db.waterLogs)
              ..where(
                (t) =>
                    t.deletedAt.isNull() &
                    t.loggedAt.isBiggerOrEqualValue(_midnight(at)),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.loggedAt)])
              ..limit(1))
            .getSingleOrNull();
    if (last == null) return false;
    await (_db.update(_db.waterLogs)..where((t) => t.id.equals(last.id))).write(
      WaterLogsCompanion(
        deletedAt: Value(at.toUtc()),
        updatedAt: Value(at.toUtc()),
        syncState: const Value('dirty'),
      ),
    );
    return true;
  }

  /// All weigh-ins, oldest first.
  Stream<List<WeighIn>> watchWeighIns() {
    final q = _db.select(_db.bodyMeasurements)
      ..where((t) => t.deletedAt.isNull() & t.weightKg.isNotNull())
      ..orderBy([(t) => OrderingTerm.asc(t.measuredOn)]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          (date: DateTime.parse(r.measuredOn), kg: r.weightKg!),
      ],
    );
  }

  /// All days with at least one tape measurement, oldest first.
  Stream<List<TapeEntry>> watchTape() {
    final q = _db.select(_db.bodyMeasurements)
      ..where(
        (t) =>
            t.deletedAt.isNull() &
            (t.waistCm.isNotNull() |
                t.hipCm.isNotNull() |
                t.chestCm.isNotNull() |
                t.armCm.isNotNull() |
                t.thighCm.isNotNull()),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.measuredOn)]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          TapeEntry(
            date: DateTime.parse(r.measuredOn),
            values: {
              Tape.waist: ?r.waistCm,
              Tape.hip: ?r.hipCm,
              Tape.chest: ?r.chestCm,
              Tape.arm: ?r.armCm,
              Tape.thigh: ?r.thighCm,
            },
          ),
      ],
    );
  }

  /// One row per day holds weight and tape. A change replaces the day's
  /// row (soft delete + insert, so sync sees it), keeping the other values.
  Future<void> _replaceDay(
    String key,
    BodyMeasurementsCompanion Function(BodyMeasurementRow? old) build,
  ) async {
    final now = DateTime.now().toUtc();
    final old =
        await (_db.select(_db.bodyMeasurements)
              ..where((t) => t.deletedAt.isNull() & t.measuredOn.equals(key))
              ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
              ..limit(1))
            .getSingleOrNull();
    await (_db.update(
      _db.bodyMeasurements,
    )..where((t) => t.deletedAt.isNull() & t.measuredOn.equals(key))).write(
      BodyMeasurementsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value('dirty'),
      ),
    );
    await _db.into(_db.bodyMeasurements).insert(build(old));
  }

  /// Logs tape measurements (cm) for [day]; a missing value keeps what
  /// that day already had.
  Future<void> logTape(Map<Tape, double> cm, {DateTime? day}) {
    final key = dateKey(day ?? DateTime.now());
    return _db.transaction(
      () => _replaceDay(
        key,
        (old) => BodyMeasurementsCompanion.insert(
          id: newId(),
          measuredOn: key,
          weightKg: Value(old?.weightKg),
          waistCm: Value(cm[Tape.waist] ?? old?.waistCm),
          hipCm: Value(cm[Tape.hip] ?? old?.hipCm),
          chestCm: Value(cm[Tape.chest] ?? old?.chestCm),
          armCm: Value(cm[Tape.arm] ?? old?.armCm),
          thighCm: Value(cm[Tape.thigh] ?? old?.thighCm),
        ),
      ),
    );
  }

  /// Logs a weigh-in for [day] (replacing one already logged that day).
  /// The newest weigh-in also becomes the profile weight, so calorie
  /// targets follow the user's real weight.
  Future<void> logWeight(double kg, {DateTime? day}) async {
    final d = day ?? DateTime.now();
    final key = dateKey(d);
    final now = DateTime.now().toUtc();
    await _db.transaction(() async {
      await _replaceDay(
        key,
        (old) => BodyMeasurementsCompanion.insert(
          id: newId(),
          measuredOn: key,
          weightKg: Value(kg),
          waistCm: Value(old?.waistCm),
          hipCm: Value(old?.hipCm),
          chestCm: Value(old?.chestCm),
          armCm: Value(old?.armCm),
          thighCm: Value(old?.thighCm),
        ),
      );
      final newest =
          await (_db.select(_db.bodyMeasurements)
                ..where((t) => t.deletedAt.isNull() & t.weightKg.isNotNull())
                ..orderBy([(t) => OrderingTerm.desc(t.measuredOn)])
                ..limit(1))
              .getSingle();
      await (_db.update(
        _db.userProfiles,
      )..where((t) => t.deletedAt.isNull())).write(
        UserProfilesCompanion(
          weightKg: Value(newest.weightKg!),
          updatedAt: Value(now),
          syncState: const Value('dirty'),
        ),
      );
    });
  }
}

@Riverpod(keepAlive: true)
TrackingRepository trackingRepository(Ref ref) =>
    TrackingRepository(ref.watch(appDatabaseProvider));

@riverpod
Stream<int> waterToday(Ref ref) =>
    ref.watch(trackingRepositoryProvider).watchWaterToday();

@riverpod
Stream<List<WeighIn>> weighIns(Ref ref) =>
    ref.watch(trackingRepositoryProvider).watchWeighIns();

@riverpod
Stream<List<TapeEntry>> tapeEntries(Ref ref) =>
    ref.watch(trackingRepositoryProvider).watchTape();
