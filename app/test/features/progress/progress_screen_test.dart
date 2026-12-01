import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/presentation/progress_screen.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';

import '../../helpers/onboarding_fixtures.dart';
import '../../helpers/progress_fixtures.dart';
import '../../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<AppDatabase> pumpProgress(
    WidgetTester tester, {
    required (SplitMode, Brightness) combo,
    bool seed = true,
    Size size = const Size(390, 844),
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => closeDb(tester, db));
    await tester.runAsync(() async {
      await SettingsRepository(db).loadThemeSettings();
      await ProfileRepository(db).saveOnboarding(j1, deficitPct: 15);
      if (seed) {
        await WorkoutRepository(db).ensureCurrentPlan();
        await NutritionRepository(db).ensureCurrentPlan();
        await seedProgress(db);
      }
    });
    await pumpThemed(
      tester,
      // Inside the app shell's Scaffold, as in the real tab.
      const Scaffold(body: ProgressScreen()),
      combo: combo,
      size: size,
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    await settle(tester);
    return db;
  }

  final list = find.byType(Scrollable).first;

  testWidgets('with logs: every section shows real numbers', (tester) async {
    await pumpProgress(tester, combo: allThemes.first);
    expect(find.textContaining('7-day average'), findsOneWidget);
    expect(find.text('Measurements'), findsOneWidget);
    expect(find.text('Waist'), findsOneWidget);
    expect(find.text('79.5 cm'), findsOneWidget);
    expect(find.text('−2.5 cm'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Week streak'),
      200,
      scrollable: list,
    );
    expect(find.text('18'), findsOneWidget, reason: '3+3+2+3+3+3 + today');

    await tester.scrollUntilVisible(
      find.text('Dumbbell Bench Press'),
      200,
      scrollable: list,
    );
    expect(find.textContaining('Estimated 1-rep max'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Milestones'),
      200,
      scrollable: list,
    );
    await tester.scrollUntilVisible(
      find.text('18 of 25 workouts'),
      200,
      scrollable: list,
    );
    expect(find.text('First personal record'), findsOneWidget);
    expect(find.text('25 workouts'), findsOneWidget);
  });

  testWidgets('without logs: honest empty messages, no fake charts', (
    tester,
  ) async {
    await pumpProgress(tester, combo: allThemes[1], seed: false);
    expect(find.text('No weigh-ins yet'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Finish a workout'),
      200,
    );
    await tester.scrollUntilVisible(
      find.textContaining('Log a weighted exercise'),
      200,
    );
    await tester.scrollUntilVisible(
      find.text('No planned workouts yet'),
      200,
      scrollable: list,
    );
  });

  for (final combo in allThemes) {
    testWidgets('no overflow at 360 dp, 1.3x text, ${themeName(combo)}', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpProgress(tester, combo: combo, size: const Size(360, 740));
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
