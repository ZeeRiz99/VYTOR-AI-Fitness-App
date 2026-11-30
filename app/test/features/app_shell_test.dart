import 'package:drift/native.dart';
import 'package:flutter/rendering.dart' show RenderAnimatedOpacity;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/app.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/app_colors.dart';
import 'package:vytor_ai/core/theme/app_palettes.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/widgets/v_split_toggle.dart';
import 'package:vytor_ai/features/home/presentation/screens/home_screen.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

import '../helpers/pump_themed.dart';

void main() {
  setUpAll(useBundledFonts);

  late AppDatabase db;

  Future<void> pumpApp(WidgetTester tester, {required Env env}) async {
    tester.view.physicalSize =
        const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(() => closeDb(tester, db));
    const initial = ThemeSettings(split: SplitMode.men, pref: ThemePref.dark);
    await tester.runAsync(
      () => SettingsRepository(db).saveThemeSettings(initial),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envProvider.overrideWithValue(env),
          appDatabaseProvider.overrideWithValue(db),
          initialThemeSettingsProvider.overrideWithValue(initial),
          ...returningUser,
        ],
        child: const VytorApp(),
      ),
    );
    await settleFonts(tester);
    await tester.pumpAndSettle();
  }

  AppColors colorsOf(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(HomeScreen))).extension<AppColors>()!;

  testWidgets('bottom nav reaches all 5 tabs', (tester) async {
    await pumpApp(tester, env: Env.dev());
    expect(find.byType(HomeScreen), findsOneWidget);
    for (final tab in ['Workout', 'Nutrition', 'Progress', 'Profile']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(find.text(tab), findsWidgets, reason: tab);
    }
    expect(find.text('Appearance'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('hidden tabs are fully faded out (no overlap)', (tester) async {
    await pumpApp(tester, env: Env.dev());
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();

    double renderedOpacityOf(Finder screen) => tester
        .renderObject<RenderAnimatedOpacity>(
          find
              .ancestor(of: screen, matching: find.byType(AnimatedOpacity))
              .first,
        )
        .opacity
        .value;

    expect(renderedOpacityOf(find.byType(HomeScreen, skipOffstage: false)), 0);
    expect(renderedOpacityOf(find.text('Appearance')), 1);
  });

  testWidgets('Split toggle switches palette and persists', (tester) async {
    await pumpApp(tester, env: Env.dev());
    expect(colorsOf(tester).primary, AppPalettes.menDark.primary);

    // The reveal snapshots the frame (real async work), so run it for real.
    await tester.runAsync(() async {
      await tester.tap(find.byType(VSplitToggle).first);
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pumpAndSettle();

    expect(colorsOf(tester).primary, AppPalettes.womenDark.primary);
    final saved = await tester.runAsync(
      () => SettingsRepository(db).loadThemeSettings(),
    );
    expect(saved?.split, SplitMode.women);
    expect(saved?.pref, ThemePref.dark, reason: 'brightness is independent');
  });

  testWidgets('design gallery is hidden in prod builds', (tester) async {
    await pumpApp(tester, env: Env.prod());
    expect(find.text('Open design gallery'), findsNothing);
  });
}
