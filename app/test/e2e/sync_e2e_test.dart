// End-to-end sync against a real running API (FastAPI + Postgres).
//
// Off by default. Start the backend (see backend/README.md), then:
//   $env:VYTOR_E2E_API = 'http://127.0.0.1:8000'; flutter test test/e2e
@Tags(['e2e'])
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';
import 'package:vytor_ai/features/account/data/sync_service.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';

import '../helpers/onboarding_fixtures.dart';

void main() {
  final api = Platform.environment['VYTOR_E2E_API'];
  // Two simulated phones = two databases in one process, on purpose.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'two devices: sign up, sync everything, edit on B, see it on A',
    skip: api == null,
    () async {
      final email = 'e2e-${DateTime.now().microsecondsSinceEpoch}@example.com';
      const password = 'e2e correct horse battery';

      // ── Device A: a full J1 user with plans and logs.
      final dbA = AppDatabase(NativeDatabase.memory());
      addTearDown(dbA.close);
      await SettingsRepository(dbA).loadThemeSettings();
      await ProfileRepository(dbA).saveOnboarding(j1, deficitPct: 15);
      await TrackingRepository(dbA).addWater();
      await TrackingRepository(dbA).logWeight(67.5);
      await TrackingRepository(dbA).logTape({Tape.waist: 80.5});
      final workouts = WorkoutRepository(dbA);
      await workouts.ensureCurrentPlan();
      await NutritionRepository(dbA).ensureCurrentPlan();
      await NutritionRepository(dbA)
          .setGroceryChecked('2026-11-30', 'onion', checked: true);

      final storeA = AccountStore(MemoryKeyValueStore());
      final clientA = ApiClient(baseUrl: api!, store: storeA);
      await clientA.authenticate(email, password, create: true);
      final reportA = await SyncService(dbA, clientA, storeA).run();
      expect(
        reportA.rejected,
        0,
        reason: 'every device row passes server validation',
      );
      expect(reportA.pushed, greaterThan(50));

      final dirty = await dbA
          .customSelect(
            'SELECT COUNT(*) AS n FROM user_profiles '
            "WHERE sync_state = 'dirty'",
          )
          .getSingle();
      expect(dirty.read<int>('n'), 0, reason: 'pushed rows are marked clean');

      // ── Device B: fresh install, same account → receives everything.
      final dbB = AppDatabase(NativeDatabase.memory());
      addTearDown(dbB.close);
      final storeB = AccountStore(MemoryKeyValueStore());
      final clientB = ApiClient(baseUrl: api, store: storeB);
      await clientB.authenticate(email, password, create: false);
      final reportB = await SyncService(dbB, clientB, storeB).run();
      expect(reportB.pulled, reportA.pushed);

      final profileB = await ProfileRepository(dbB).activeProfile();
      expect(profileB, isNotNull);
      expect(profileB!.weightKg, 67.5, reason: 'weigh-in updated the profile');
      expect(profileB.bmrFormula, 'female');
      final tapeB = await TrackingRepository(dbB).watchTape().first;
      expect(tapeB.single.values[Tape.waist], 80.5, reason: 'tape syncs');
      expect(
        (await TrackingRepository(dbB).watchWeighIns().first).single.kg,
        67.5,
        reason: 'same-day weight kept with the tape',
      );
      final draftB = (await ProfileRepository(dbB).loadDraft())!;
      expect(draftB.intolerances, j1.intolerances, reason: 'lists survive');
      expect(draftB.limitations, j1.limitations);
      expect(await dbB.select(dbB.meals).get(), isNotEmpty);
      expect(await dbB.select(dbB.workoutExercises).get(), isNotEmpty);
      final grocery = await dbB.select(dbB.groceryChecks).get();
      expect(
        grocery.single.foodId,
        'onion',
        reason: 'composite key round-trip',
      );

      // ── Edit on B (rename), sync B then A: A gets it.
      await ProfileRepository(dbB).setDisplayName('Ayesha');
      await SyncService(dbB, clientB, storeB).run();
      await SyncService(dbA, clientA, storeA).run();
      expect(
        (await ProfileRepository(dbA).activeProfile())!.displayName,
        'Ayesha',
      );

      // Clean up the e2e account on the server.
      await clientA.deleteAccount();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
