import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/app.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/nutrition/presentation/screens/meal_grocery_screens.dart';
import 'package:vytor_ai/features/nutrition/presentation/screens/nutrition_screen.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

import '../../helpers/onboarding_fixtures.dart';
import '../../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  late AppDatabase db;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapReal(WidgetTester tester, Finder f, {int ms = 300}) async {
    await tester.runAsync(() async {
      await tester.tap(f);
      await Future<void>.delayed(Duration(milliseconds: ms));
    });
    await settle(tester);
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    (SplitMode, Brightness) combo = (SplitMode.women, Brightness.light),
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
    await tester.tap(find.text('Nutrition').last);
    await settle(tester);
  }

  testWidgets('plan shows meals; ticking one logs it', (tester) async {
    await pumpApp(tester);
    expect(find.byType(NutritionScreen), findsOneWidget);
    expect(find.text('Meals'), findsOneWidget);
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.textContaining('/ 1650 kcal'), findsOneWidget);

    await tapReal(tester, find.byIcon(LucideIcons.circle).first);
    final logs = await tester.runAsync(() => db.select(db.foodLogs).get());
    expect(logs, hasLength(1));
    expect(find.byIcon(LucideIcons.circleCheck), findsOneWidget);
  });

  testWidgets('meal detail shows ingredients and offers swaps', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Breakfast'));
    await settle(tester);
    expect(find.byType(MealDetailScreen), findsOneWidget);
    expect(find.text('Ingredients'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Swap meal'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapReal(tester, find.text('Swap meal'), ms: 500);
    expect(find.textContaining('Swap breakfast'), findsOneWidget);
  });

  testWidgets('add a food to the diary from search', (tester) async {
    await pumpApp(tester);
    await tester.scrollUntilVisible(
      find.text('Add food'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Scroll a bit further so the assistant button doesn't cover it.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await settle(tester);
    await tester.tap(find.text('Add food'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'banana');
    await settle(tester);
    await tester.tap(find.text('Banana'));
    await settle(tester);
    await tapReal(tester, find.text('Add to diary'));
    final logs = await tester.runAsync(() => db.select(db.foodLogs).get());
    expect(logs!.single.name, 'Banana');
  });

  testWidgets('grocery list groups foods and remembers ticks', (tester) async {
    await pumpApp(tester);
    await tapReal(tester, find.byTooltip('Grocery list'), ms: 500);
    expect(find.byType(GroceryScreen), findsOneWidget);
    expect(find.text('Grains and bread'), findsOneWidget);
    expect(find.textContaining(RegExp(r'0 of \d+ ticked')), findsOneWidget);
    await tapReal(tester, find.byType(Checkbox).first);
    final checks = await tester.runAsync(
      () => db.select(db.groceryChecks).get(),
    );
    expect(checks!.where((c) => c.checked), hasLength(1));
  });

  group('no overflow at 360 dp with 1.3× text', () {
    for (final combo in allThemes) {
      testWidgets('Nutrition and grocery in ${themeName(combo)}', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, combo: combo, size: const Size(360, 740));
        expect(tester.takeException(), isNull, reason: 'nutrition');
        await tester.tap(find.byTooltip('Grocery list'));
        await settle(tester);
        expect(tester.takeException(), isNull, reason: 'grocery');
      });
    }
  });
}
