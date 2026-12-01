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
import 'package:vytor_ai/features/home/presentation/screens/home_screen.dart';
import 'package:vytor_ai/features/home/presentation/widgets/home_cards.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

import '../../helpers/onboarding_fixtures.dart';
import '../../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  late AppDatabase db;

  /// The real app as a returning J1 user with a saved plan.
  Future<void> pumpApp(
    WidgetTester tester, {
    (SplitMode, Brightness) combo = (SplitMode.women, Brightness.dark),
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
    await _settleData(tester);
  }

  testWidgets('Home shows real targets, plan and next meal', (tester) async {
    await pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text("Today's targets"), findsOneWidget);
    expect(find.text('of 1,650 kcal'), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(PlanCard), 300);
    // Today's session or a rest day, depending on the weekday.
    expect(
      find.text("Today's workout").evaluate().length +
          find.text('Rest day').evaluate().length,
      1,
    );
    expect(find.textContaining('Next meal'), findsOneWidget);
  });

  testWidgets('tapping the water card logs a glass; it persists', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.scrollUntilVisible(find.byType(WaterCard), 200);
    expect(find.text('0.0 / 2.4 L'), findsOneWidget);
    await tester.tap(find.byType(WaterCard));
    await _settleData(tester);
    expect(find.text('0.3 / 2.4 L'), findsOneWidget);
    final saved = await tester.runAsync(
      () => TrackingRepository(db).watchWaterToday().first,
    );
    expect(saved, 250);
  });

  testWidgets('assistant button opens the coach (sign-in first)', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('AI assistant'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to use the coach'), findsOneWidget);
  });

  group('no overflow at 360 dp with 1.3× text', () {
    for (final combo in allThemes) {
      testWidgets('Home, Progress, Profile in ${themeName(combo)}', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, combo: combo, size: const Size(360, 740));
        expect(tester.takeException(), isNull, reason: 'home');
        for (final tab in ['Progress', 'Profile']) {
          await tester.tap(find.text(tab).last);
          await _settleData(tester);
          expect(tester.takeException(), isNull, reason: tab);
        }
      });
    }
  });
}

/// Lets Drift queries (real async) finish, then settles the UI.
Future<void> _settleData(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}
