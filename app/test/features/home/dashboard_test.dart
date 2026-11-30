import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/router/app_router.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/nutrition/domain/food_models.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/data_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

import '../../helpers/onboarding_fixtures.dart';

void main() {
  group('dailyProgress (HOME-2)', () {
    test('only parts with data count; weights rescale', () {
      expect(dailyProgress(water: 0.5), 0.5);
      expect(dailyProgress(water: 1, workout: 0), closeTo(0.3 / 0.7, 1e-9));
      expect(dailyProgress(water: 1, workout: 1, calories: 1), 1);
      expect(dailyProgress(water: 2), 1, reason: 'clamped');
    });
  });

  test('macro targets add up to the calorie target (±10 kcal)', () {
    const t = EnergyTargets(
      bmr: 1410,
      tdee: 1940,
      calories: 1650,
      proteinG: 120,
      waterMl: 2400,
      deficitPct: 15,
      floorKcal: 1200,
      conservative: false,
      notes: [],
    );
    final m = macroTargets(t);
    expect(m.proteinG, 120);
    expect(m.fatG, 51); // 28 % of 1650 / 9
    expect(m.proteinG * 4 + m.carbsG * 4 + m.fatG * 9, closeTo(1650, 10));
  });

  test('low-carb remainder lowers fat to 25 % first', () {
    const t = EnergyTargets(
      bmr: 1300,
      tdee: 1500,
      calories: 1200,
      proteinG: 170,
      waterMl: 2000,
      deficitPct: 20,
      floorKcal: 1200,
      conservative: false,
      notes: [],
    );
    final m = macroTargets(t);
    expect(m.fatG, 33); // 25 % of 1200 / 9
    expect(m.carbsG, greaterThanOrEqualTo(50));
  });

  group('next meal (HOME-6)', () {
    test('picks the next slot, or tomorrow after dinner', () {
      expect(nextMeal(DateTime(2026, 11, 30, 7), 4).slot, MealSlot.breakfast);
      expect(
        nextMeal(DateTime(2026, 11, 30, 10), 4).slot,
        MealSlot.morningSnack,
      );
      // 4 meals: breakfast, morning snack, lunch, dinner (planner slots).
      expect(nextMeal(DateTime(2026, 11, 30, 14), 4).slot, MealSlot.dinner);
      expect(
        nextMeal(DateTime(2026, 11, 30, 14), 5).slot,
        MealSlot.eveningSnack,
      );
      final late = nextMeal(DateTime(2026, 11, 30, 21), 3);
      expect(late.slot, MealSlot.breakfast);
      expect(late.tomorrow, isTrue);
      expect(kcalPerMeal(1650, 4), 410);
    });
  });

  group('insight rules (HOME-7)', () {
    final now = DateTime(2026, 11, 30, 10);
    String run({int water = 0, List<WeighIn> w = const [], DateTime? at}) =>
        dashboardInsight(
          now: at ?? now,
          waterMl: water,
          waterTargetMl: 2400,
          weighIns: w,
        );

    test('priority order', () {
      expect(run(water: 2400), contains('Water goal reached'));
      expect(run(), contains('first weigh-in'));
      expect(
        run(w: [(date: DateTime(2026, 11, 10), kg: 68)]),
        contains('No weigh-in this week'),
      );
      expect(
        run(
          w: [
            (date: DateTime(2026, 11, 20), kg: 68.4),
            (date: DateTime(2026, 11, 29), kg: 67.6),
          ],
        ),
        'Down 0.8 kg since 20 Nov.',
      );
      expect(
        run(
          w: [(date: DateTime(2026, 11, 29), kg: 68)],
          at: DateTime(2026, 11, 30, 16),
          water: 500,
        ),
        contains('A glass now helps'),
      );
      expect(
        run(w: [(date: DateTime(2026, 11, 29), kg: 68)], water: 750),
        'Water so far: 0.8 of 2.4 L.',
      );
    });
  });

  group('guard with "Edit plan"', () {
    test('onboarded users reach steps only while editing', () {
      expect(
        onboardingRedirect(location: Routes.onboardingStep(3), onboarded: true),
        Routes.home,
      );
      expect(
        onboardingRedirect(
          location: Routes.onboardingStep(3),
          onboarded: true,
          editing: true,
        ),
        isNull,
      );
      expect(
        onboardingRedirect(
          location: Routes.welcome,
          onboarded: true,
          editing: true,
        ),
        Routes.home,
      );
      expect(
        onboardingRedirect(location: Routes.assistant, onboarded: false),
        isNull,
      );
    });
  });

  group('repositories', () {
    late AppDatabase db;
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await SettingsRepository(db).loadThemeSettings();
      await ProfileRepository(db).saveOnboarding(j1, deficitPct: 15);
    });
    tearDown(() => db.close());

    test('water: add glasses, undo the last, only today counts', () async {
      final repo = TrackingRepository(db);
      final now = DateTime(2026, 11, 30, 12);
      await repo.addWater(at: DateTime(2026, 11, 29, 20)); // yesterday
      await repo.addWater(at: DateTime(2026, 11, 30, 9));
      await repo.addWater(at: DateTime(2026, 11, 30, 11));
      expect(await repo.watchWaterToday(now: now).first, 500);
      expect(await repo.undoLastWater(now: now), isTrue);
      expect(await repo.watchWaterToday(now: now).first, 250);
      await repo.undoLastWater(now: now);
      expect(await repo.undoLastWater(now: now), isFalse);
    });

    test(
      'weight: one entry per day, newest updates profile + targets',
      () async {
        final repo = TrackingRepository(db);
        final profiles = ProfileRepository(db);
        await repo.logWeight(68, day: DateTime(2026, 11, 20));
        await repo.logWeight(67.5, day: DateTime(2026, 11, 29));
        await repo.logWeight(67.2, day: DateTime(2026, 11, 29)); // replaces
        await repo.logWeight(69, day: DateTime(2026, 11)); // older: no effect
        final list = await repo.watchWeighIns().first;
        expect(list.map((w) => w.kg), [69, 68, 67.2]);
        expect((await profiles.activeProfile())!.weightKg, 67.2);
        final inputs = (await profiles.energyInputs())!;
        expect(inputs.weightKg, 67.2);
      },
    );

    test('profile: name, formula, consents, draft round-trip', () async {
      final repo = ProfileRepository(db);
      await repo.setDisplayName('  Ayesha  ');
      expect((await repo.activeProfile())!.displayName, 'Ayesha');
      await repo.setDisplayName('');
      expect((await repo.activeProfile())!.displayName, isNull);

      await repo.setConsent('progress_photos', granted: true);
      expect(await repo.watchConsents().first, contains('progress_photos'));
      await repo.setConsent('progress_photos', granted: false);
      expect(
        await repo.watchConsents().first,
        isNot(contains('progress_photos')),
      );

      final draft = (await repo.loadDraft(now: DateTime(2026, 11, 30)))!;
      expect(draft.primaryGoal, j1.primaryGoal);
      expect(draft.secondaryGoal, j1.secondaryGoal);
      expect(draft.age, j1.age);
      expect(draft.equipment, j1.equipment);
      expect(draft.limitations, j1.limitations);
      expect(draft.intolerances, j1.intolerances);
      expect(draft.cuisines, j1.cuisines);
      expect(draft.pregnant, isNull, reason: 'safety answers never stored');
      expect(draft.disclaimerAccepted, isFalse);
    });

    test('export includes every table; wipe erases everything', () async {
      await TrackingRepository(db).addWater();
      final data = DataRepository(db);
      final export = await data.exportData();
      final tables = export['tables']! as Map<String, Object?>;
      expect(tables.keys, containsAll(['user_profiles', 'water_logs']));
      expect((tables['water_logs']! as List).length, 1);
      expect(export.toString(), isNot(contains('pregnant')));

      await data.wipeAll();
      expect(await ProfileRepository(db).activeProfile(), isNull);
      expect(await db.select(db.waterLogs).get(), isEmpty);
      expect(await db.select(db.userSettings).get(), isEmpty);
    });
  });
}
