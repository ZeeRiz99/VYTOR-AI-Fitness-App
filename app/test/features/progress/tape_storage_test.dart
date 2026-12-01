import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

void main() {
  test(
    'weight and tape on the same day share one row and keep each other',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = TrackingRepository(db);
      final day = DateTime(2026, 12);

      await repo.logTape({Tape.waist: 80, Tape.hip: 98}, day: day);
      await repo.logWeight(70, day: day);
      await repo.logTape({Tape.waist: 79.5}, day: day);

      final live = await (db.select(
        db.bodyMeasurements,
      )..where((t) => t.deletedAt.isNull())).get();
      expect(live, hasLength(1));
      expect(live.single.weightKg, 70, reason: 'tape kept the weight');
      expect(live.single.waistCm, 79.5);
      expect(live.single.hipCm, 98, reason: 'missing value keeps the old one');

      final tape = await repo.watchTape().first;
      expect(tape.single.values, {Tape.waist: 79.5, Tape.hip: 98});
      final weights = await repo.watchWeighIns().first;
      expect(weights.single.kg, 70);
    },
  );

  test(
    'v5 database (Phase 7-9 install) upgrades and keeps weigh-ins',
    () async {
      final dir = Directory.systemTemp.createTempSync('vytor_mig6');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/vytor.sqlite');

      // Only body_measurements matters for the v6 step; it is created as v3-v5
      // had it (no tape columns), with one weigh-in.
      final v5 = NativeDatabase(
        file,
        setup: (raw) {
          if (raw.userVersion != 0) return;
          raw
            ..execute('''
CREATE TABLE body_measurements (
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%f', 'now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%f', 'now')),
  deleted_at TEXT NULL,
  sync_state TEXT NOT NULL DEFAULT 'dirty',
  id TEXT NOT NULL PRIMARY KEY,
  measured_on TEXT NOT NULL,
  weight_kg REAL NULL,
  source TEXT NOT NULL DEFAULT 'manual'
)''')
            ..execute(
              'INSERT INTO body_measurements (id, measured_on, weight_kg) '
              "VALUES ('m1', '2026-11-20', 71.5)",
            )
            ..userVersion = 5;
        },
      );
      final db = AppDatabase(v5);
      addTearDown(db.close);
      final repo = TrackingRepository(db);

      expect((await repo.watchWeighIns().first).single.kg, 71.5);
      await repo.logTape({Tape.waist: 82}, day: DateTime(2026, 11, 20));
      final tape = await repo.watchTape().first;
      expect(tape.single.values[Tape.waist], 82);
      expect((await repo.watchWeighIns().first).single.kg, 71.5);
    },
  );
}
