import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/app.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/presentation/screens/active_workout_screen.dart';
import 'package:vytor_ai/features/workout/presentation/screens/exercise_screens.dart';
import 'package:vytor_ai/features/workout/presentation/screens/summary_history_screens.dart';
import 'package:vytor_ai/features/workout/presentation/screens/workout_screen.dart';

import '../../helpers/onboarding_fixtures.dart';
import '../../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  late AppDatabase db;

  Future<void> pumpApp(
    WidgetTester tester, {
    (SplitMode, Brightness) combo = (SplitMode.men, Brightness.dark),
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => closeDb(tester, db));
    final theme = ThemeSettings(
      split: combo.$1,
      pref: combo.$2 == Brightness.dark ? ThemePref.dark : ThemePref.light,
    );
    await tester.runAsync(() async {
      await SettingsRepository(db).saveThemeSettings(theme);
      await ProfileRepository(db).saveOnboarding(j1, deficitPct: 15);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(Env.dev()),
          appDatabaseProvider.overrideWithValue(db),
          initialThemeSettingsProvider.overrideWithValue(theme),
          ...returningUser,
        ],
        child: const VytorApp(),
      ),
    );
    await settleFonts(tester);
    await settle(tester);
  }

  Future<void> openWorkoutTab(WidgetTester tester) async {
    await tester.tap(find.text('Workout').last);
    await settle(tester);
    expect(find.byType(WorkoutScreen), findsOneWidget);
  }

  testWidgets('full flow: plan → start → log → finish → rate → done', (
    tester,
  ) async {
    await pumpApp(tester);
    await openWorkoutTab(tester);
    expect(find.text('Full-Body Strength'), findsOneWidget);

    // J1 trains Mon / Wed / Fri: pick Monday.
    await tester.tap(find.text('Mon'));
    await settle(tester);
    await tapReal(tester, find.text('Start workout'));
    expect(find.byType(ActiveWorkoutScreen), findsOneWidget);
    expect(find.text('Exercise 1 of'), findsNothing);
    expect(find.textContaining('Exercise 1 of'), findsOneWidget);

    await tapReal(tester, find.text('Complete set'));
    expect(find.text('Rest'), findsOneWidget, reason: 'rest ring starts');
    await tester.tap(find.text('Skip'));
    await settle(tester);

    await tester.scrollUntilVisible(find.text('Finish early'), 200);
    await tapReal(tester, find.text('Finish early'), waitMs: 1500);
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);
    expect(find.byType(WorkoutSummaryScreen), findsOneWidget);
    expect(find.text('Workout complete'), findsOneWidget);

    await tapReal(tester, find.text('Just right'));
    final history = await tester.runAsync(
      () => WorkoutRepository(db).watchHistory().first,
    );
    expect(history, hasLength(1));
    expect(history!.single.rating, 'right');

    await tester.scrollUntilVisible(find.text('Done'), 200);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.byType(WorkoutScreen), findsOneWidget);
    await tester.tap(find.text('Mon'));
    await settle(tester);
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('leaving a workout keeps it resumable', (tester) async {
    await pumpApp(tester);
    await openWorkoutTab(tester);
    await tester.tap(find.text('Mon'));
    await settle(tester);
    await tapReal(tester, find.text('Start workout'));
    await tester.tap(find.byTooltip('Minimise'));
    await settle(tester);
    expect(find.textContaining('Workout in progress'), findsOneWidget);
    await tester.tap(find.textContaining('Workout in progress'));
    await settle(tester);
    expect(find.byType(ActiveWorkoutScreen), findsOneWidget);
  });

  testWidgets('library search and exercise detail', (tester) async {
    await pumpApp(tester);
    await openWorkoutTab(tester);
    await tester.tap(find.byTooltip('Exercise library'));
    await settle(tester);
    expect(find.byType(ExerciseLibraryScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'goblet');
    await settle(tester);
    expect(find.text('Goblet Squat'), findsOneWidget);
    await tester.tap(find.text('Goblet Squat'));
    await settle(tester);
    expect(find.byType(ExerciseDetailScreen), findsOneWidget);
    expect(find.text('How to do it'), findsOneWidget);
  });

  group('no overflow at 360 dp with 1.3× text', () {
    for (final combo in allThemes) {
      testWidgets('Workout tab and active workout in ${themeName(combo)}', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, combo: combo, size: const Size(360, 740));
        await openWorkoutTab(tester);
        expect(tester.takeException(), isNull, reason: 'workout tab');
        await tester.tap(find.text('Mon'));
        await settle(tester);
        await tester.tap(find.text('Start workout'));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: 'active workout');
      });
    }
  });
}

/// Taps something whose handler writes to Drift: runs it in real async so
/// the database work and its follow-ups complete, then settles.
Future<void> tapReal(
  WidgetTester tester,
  Finder finder, {
  int waitMs = 300,
}) async {
  await tester.runAsync(() async {
    await tester.tap(finder);
    await Future<void>.delayed(Duration(milliseconds: waitMs));
  });
  await settle(tester);
}

/// Lets Drift queries (real async) finish, then settles the UI.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}
