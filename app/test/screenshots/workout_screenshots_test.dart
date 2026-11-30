// Real-app screenshots of the workout feature in all 4 themes.
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
// Output: ../docs/screenshots/phase6/<theme>-workout-<n>-<screen>.png
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/app.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/app_router.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/domain/progression.dart';

import '../helpers/onboarding_fixtures.dart';
import '../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final outDir = Directory('../docs/screenshots/phase6');
  final shotKey = GlobalKey();

  setUpAll(() async {
    if (!enabled) return;
    useBundledFonts();
    final icons = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      );
    await icons.load();
    outDir.createSync(recursive: true);
  });

  Future<void> capture(WidgetTester tester, String name) async {
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(shotKey),
      );
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File('${outDir.path}/$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  for (final combo in allThemes) {
    final name = themeName(combo);
    final men = combo.$1 == SplitMode.men;

    testWidgets('workout screenshots $name', skip: !enabled, (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844) * 3
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(() => closeDb(tester, db));
      final theme = ThemeSettings(
        split: combo.$1,
        pref: combo.$2 == Brightness.dark ? ThemePref.dark : ThemePref.light,
      );

      late String sessionId;
      late String finishedId;
      late String dayId;
      await tester.runAsync(() async {
        await SettingsRepository(db).saveThemeSettings(theme);
        await ProfileRepository(db).saveOnboarding(
          men
              ? j1.copyWith(
                  primaryGoal: Goal.muscleBuilding,
                  secondaryGoal: Goal.strength,
                  bmrFormula: BmrFormula.male,
                  experience: Experience.intermediate,
                  environment: TrainingEnvironment.gym,
                  equipment: TrainingEnvironment.gym.defaultEquipment,
                  daysPerWeek: 4,
                  sessionMinutes: 60,
                  limitations: const {},
                )
              : j1,
          deficitPct: men ? null : 15,
        );
        final repo = WorkoutRepository(db);
        final plan = (await repo.loadPlan((await repo.ensureCurrentPlan())!))!;
        final days = plan.days.where((d) => d.isTraining).toList();
        dayId = days.first.row.id;

        // A finished workout (history, PRs, summary).
        final done = days.last;
        finishedId = await repo.startSession(
          dayId: done.row.id,
          title: done.row.focus,
        );
        for (final we in done.exercises.take(4)) {
          final e = exerciseById[we.exerciseId]!;
          for (var s = 0; s < we.sets; s++) {
            await repo.logSet(
              sessionId: finishedId,
              exerciseId: e.id,
              workoutExerciseId: we.id,
              setIndex: s,
              reps: e.isTimed ? we.repsMax : we.repsMax - (s == 2 ? 1 : 0),
              weightKg: e.isBodyweight || e.isTimed
                  ? null
                  : (men ? 40.0 : 12.5) + s * 2.5,
            );
          }
        }
        // Realistic durations for the portfolio shots.
        await (db.update(
          db.workoutSessions,
        )..where((t) => t.id.equals(finishedId))).write(
          WorkoutSessionsCompanion(
            startedAt: Value(
              DateTime.now().subtract(const Duration(minutes: 47)),
            ),
          ),
        );
        await repo.finishSession(finishedId);
        await repo.rateSession(finishedId, SessionRating.right);

        // An in-progress workout on the first training day.
        final first = days.first;
        sessionId = await repo.startSession(
          dayId: first.row.id,
          title: first.row.focus,
        );
        await (db.update(
          db.workoutSessions,
        )..where((t) => t.id.equals(sessionId))).write(
          WorkoutSessionsCompanion(
            startedAt: Value(
              DateTime.now().subtract(const Duration(minutes: 12)),
            ),
          ),
        );
        final we = first.exercises.first;
        final e = exerciseById[we.exerciseId]!;
        for (var s = 0; s < 2; s++) {
          await repo.logSet(
            sessionId: sessionId,
            exerciseId: e.id,
            workoutExerciseId: we.id,
            setIndex: s,
            reps: we.repsMax,
            weightKg: e.isBodyweight || e.isTimed ? null : (men ? 60.0 : 15.0),
          );
        }
      });

      await tester.pumpWidget(
        RepaintBoundary(
          key: shotKey,
          child: ProviderScope(
            overrides: [
              envProvider.overrideWithValue(Env.dev()),
              appDatabaseProvider.overrideWithValue(db),
              initialThemeSettingsProvider.overrideWithValue(theme),
              ...returningUser,
            ],
            child: const VytorApp(),
          ),
        ),
      );
      await settleFonts(tester);
      await settle(tester);
      final ctx = tester.element(find.byType(Navigator).first);
      final router = ProviderScope.containerOf(ctx).read(appRouterProvider);

      Future<void> shot(String route, String label) async {
        router.go(route);
        await settle(tester);
        await capture(tester, '$name-workout-$label');
      }

      await shot(Routes.workout, '1-week');
      await tester.tap(find.text('Mon'));
      await settle(tester);
      await capture(tester, '$name-workout-1-week');
      await shot(Routes.workoutDay(dayId), '2-detail');
      await shot(Routes.workoutSession(sessionId), '3-active');
      await shot(Routes.workoutSummary(finishedId), '4-summary');
      await shot(Routes.exerciseLibrary, '5-library');
      await shot(
        Routes.exerciseDetail(
          men ? 'barbell_bench_press' : 'dumbbell_hip_thrust',
        ),
        '6-exercise',
      );
      await shot(Routes.workoutHistory, '7-history');
      router.go(Routes.home);
      await settle(tester);
      await finishEntrances(tester);
    });
  }
}
