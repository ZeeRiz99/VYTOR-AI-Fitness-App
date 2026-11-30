import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

import '../../helpers/onboarding_fixtures.dart';

void main() {
  group('Schema migration', () {
    test('v1 database (Phase 3 install) upgrades and keeps settings', () async {
      final dir = Directory.systemTemp.createTempSync('vytor_mig');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/vytor.sqlite');

      // Recreate exactly what a Phase 3 install has on disk: schema v1 with
      // a saved Women + dark choice.
      final v1 = NativeDatabase(
        file,
        setup: (raw) {
          if (raw.userVersion != 0) return;
          raw
            ..execute('''
CREATE TABLE user_settings (
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%f', 'now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%f', 'now')),
  deleted_at TEXT NULL,
  sync_state TEXT NOT NULL DEFAULT 'dirty',
  id TEXT NOT NULL PRIMARY KEY,
  split_mode TEXT NOT NULL,
  theme_mode TEXT NOT NULL,
  weight_unit TEXT NOT NULL DEFAULT 'kg',
  length_unit TEXT NOT NULL DEFAULT 'cm',
  locale TEXT NOT NULL DEFAULT 'en'
)''')
            ..execute(
              'INSERT INTO user_settings (id, split_mode, theme_mode) '
              "VALUES ('u1', 'women', 'dark')",
            )
            ..userVersion = 1;
        },
      );

      final db = AppDatabase(v1);
      addTearDown(db.close);

      final settings = await SettingsRepository(db).loadThemeSettings();
      expect(settings.split, SplitMode.women);
      expect(settings.pref, ThemePref.dark);

      // New tables exist and work.
      final repo = ProfileRepository(db);
      expect(await repo.isOnboarded(), isFalse);
      await repo.saveOnboarding(j1, deficitPct: 15);
      expect(await repo.isOnboarded(), isTrue);

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, db.schemaVersion);
      // Phase 5 tables exist after the upgrade too.
      await db
          .into(db.waterLogs)
          .insert(
            WaterLogsCompanion.insert(
              id: 'w1',
              loggedAt: DateTime(2026),
              ml: 250,
            ),
          );
    });
  });

  group('ProfileRepository', () {
    late AppDatabase db;
    late ProfileRepository repo;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = ProfileRepository(db);
      await SettingsRepository(db).loadThemeSettings(); // creates settings row
    });
    tearDown(() => db.close());

    test('saves every onboarding answer', () async {
      final now = DateTime.utc(2026, 11, 30, 12);
      await repo.saveOnboarding(
        j1.copyWith(weightUnit: WeightUnit.lb, lengthUnit: LengthUnit.ftIn),
        deficitPct: 15,
        now: now,
      );

      final p = (await repo.activeProfile())!;
      expect(p.birthYear, 1998);
      expect(p.heightCm, 165);
      expect(p.weightKg, 68);
      expect(p.targetWeightKg, 62);
      expect(p.activityLevel, 'light');
      expect(p.bmrFormula, 'female');
      expect(p.conservativeMode, isFalse);
      expect(p.onboardingCompletedAt, now);

      final goals = await db.select(db.fitnessGoals).get();
      expect(
        {for (final g in goals) g.priority: g.goal},
        {'primary': 'fat_loss', 'secondary': 'flexibility'},
      );
      expect(goals.firstWhere((g) => g.priority == 'primary').deficitPct, 15);

      final prefs = await db.select(db.fitnessPreferences).getSingle();
      expect(prefs.environment, 'home');
      expect(prefs.equipment, containsAll(['dumbbell', 'band']));
      expect(prefs.daysPerWeek, 3);

      final diet = await db.select(db.dietaryPreferences).getSingle();
      expect(diet.intolerances, ['lactose']);
      expect(diet.cuisines, ['south_asian']);
      expect(diet.maxCookMinutes, 20);

      final lims = await db.select(db.physicalLimitations).get();
      expect(lims.map((l) => l.area), ['knee']);

      final consent = await db.select(db.consents).getSingle();
      expect(consent.type, 'terms');
      expect(consent.version, disclaimerVersion);

      final s = await db.select(db.userSettings).getSingle();
      expect(s.weightUnit, 'lb');
      expect(s.lengthUnit, 'ft_in');
    });

    test(
      'stores only the conservative flag, never the safety answers',
      () async {
        await repo.saveOnboarding(j1.copyWith(pregnant: true), deficitPct: 0);
        expect((await repo.activeProfile())!.conservativeMode, isTrue);

        // No column anywhere holds the individual answers.
        final columns = await db
            .customSelect("SELECT name FROM pragma_table_info('user_profiles')")
            .get();
        final names = columns.map((r) => r.read<String>('name')).toList();
        expect(names, isNot(contains('pregnant')));
        expect(names.where((n) => n.contains('disorder')), isEmpty);
      },
    );

    test('re-running onboarding replaces the old answers', () async {
      await repo.saveOnboarding(j1, deficitPct: 15);
      await repo.saveOnboarding(
        j1.copyWith(weightKg: 66, limitations: const {}),
        deficitPct: 15,
      );
      expect((await repo.activeProfile())!.weightKg, 66);
      final liveLimits = await (db.select(
        db.physicalLimitations,
      )..where((t) => t.deletedAt.isNull())).get();
      expect(liveLimits, isEmpty);
      final liveGoals = await (db.select(
        db.fitnessGoals,
      )..where((t) => t.deletedAt.isNull())).get();
      expect(liveGoals, hasLength(2));
    });

    test('energy inputs round-trip from the saved profile', () async {
      expect(await repo.energyInputs(), isNull);
      await repo.saveOnboarding(
        j1,
        deficitPct: 15,
        now: DateTime.utc(2026, 11, 30),
      );
      final i = (await repo.energyInputs(now: DateTime.utc(2026, 11, 30)))!;
      expect(i.age, 28);
      expect(i.primaryGoal, Goal.fatLoss);
      expect(i.formula, BmrFormula.female);
      expect(i.activity, ActivityLevel.light);
      expect(calculateTargets(i).calories, 1650);
    });

    test('rejects an incomplete draft', () async {
      await expectLater(
        repo.saveOnboarding(j1.copyWith(age: null), deficitPct: 0),
        throwsArgumentError,
      );
      expect(await repo.isOnboarded(), isFalse);
    });
  });
}
