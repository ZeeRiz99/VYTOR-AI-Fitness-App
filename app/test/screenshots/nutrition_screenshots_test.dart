// Real-app screenshots of the nutrition feature in all 4 themes.
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
// Output: ../docs/screenshots/phase7/<theme>-nutrition-<n>-<screen>.png
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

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
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/nutrition/domain/meal_engine.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

import '../helpers/onboarding_fixtures.dart';
import '../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final outDir = Directory('../docs/screenshots/phase7');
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
    for (var i = 0; i < 8; i++) {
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

    testWidgets('nutrition screenshots $name', skip: !enabled, (tester) async {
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

      late String mealId;
      await tester.runAsync(() async {
        await SettingsRepository(db).saveThemeSettings(theme);
        await ProfileRepository(db).saveOnboarding(
          men
              ? j1.copyWith(
                  primaryGoal: Goal.muscleBuilding,
                  bmrFormula: BmrFormula.male,
                  age: 31,
                  heightCm: 180,
                  weightKg: 78,
                  targetWeightKg: 82,
                  activity: ActivityLevel.moderate,
                  intolerances: const {},
                  dietType: DietType.highProtein,
                  maxCookMinutes: 45,
                  cuisines: const {Cuisine.southAsian, Cuisine.mediterranean},
                )
              : j1,
          deficitPct: men ? null : 15,
        );
        final repo = NutritionRepository(db);
        final plan = (await repo.loadPlan((await repo.ensureCurrentPlan())!))!;
        final today = plan.day(DateTime.now());
        // Breakfast and the next meal eaten, plus a diary snack and water.
        for (final m in today.take(2)) {
          await repo.logMeal(m);
        }
        await repo.logFood(
          seedFoodById['banana']!,
          118,
          dayKey: dateKey(DateTime.now()),
        );
        mealId = today[2].row.id;
        final tracking = TrackingRepository(db);
        for (var g = 0; g < 5; g++) {
          await tracking.addWater();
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

      // Separate navigation steps with captures between them.
      // ignore: cascade_invocations
      router.go(Routes.nutrition);
      await settle(tester);
      await capture(tester, '$name-nutrition-1-day');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -520));
      await settle(tester);
      await capture(tester, '$name-nutrition-2-meals');

      router.go(Routes.mealDetail(mealId));
      await settle(tester);
      await capture(tester, '$name-nutrition-3-meal');

      router.go(Routes.grocery);
      await settle(tester);
      await capture(tester, '$name-nutrition-4-grocery');

      router.go(Routes.home);
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -560));
      await settle(tester);
      await capture(tester, '$name-nutrition-5-home');
      await finishEntrances(tester);
    });
  }
}
