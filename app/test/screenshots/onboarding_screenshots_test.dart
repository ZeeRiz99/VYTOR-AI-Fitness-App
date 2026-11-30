// Real-app screenshots of the onboarding flow in all 4 themes.
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
// Output: ../docs/screenshots/phase4/<theme>-onboarding-<n>-<screen>.png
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
import 'package:vytor_ai/core/constants/app_images.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/app_router.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

import '../helpers/onboarding_fixtures.dart';
import '../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final outDir = Directory('../docs/screenshots/phase4');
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

  for (final combo in allThemes) {
    final name = themeName(combo);

    testWidgets('onboarding screenshots $name', skip: !enabled, (tester) async {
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
      await tester.runAsync(
        () => SettingsRepository(db).saveThemeSettings(theme),
      );

      await tester.pumpWidget(
        RepaintBoundary(
          key: shotKey,
          child: ProviderScope(
            overrides: [
              envProvider.overrideWithValue(Env.dev()),
              appDatabaseProvider.overrideWithValue(db),
              initialThemeSettingsProvider.overrideWithValue(theme),
              initialRouteProvider.overrideWithValue(Routes.welcome),
              initialOnboardedProvider.overrideWithValue(false),
            ],
            child: const VytorApp(),
          ),
        ),
      );
      await settleFonts(tester);
      final ctx = tester.element(find.byType(WelcomeScreen));
      await tester.runAsync(() async {
        for (final path in AppImages.all) {
          await precacheImage(AssetImage(path), ctx);
        }
      });
      await _frames(tester);
      await capture(tester, '$name-onboarding-0-welcome');

      final container = ProviderScope.containerOf(ctx);
      final router = container.read(appRouterProvider);
      final split = container.read(themeControllerProvider).split;
      // A filled-in profile in the theme's own split, like a real user.
      final draft = j1.copyWith(
        bmrFormula: split == SplitMode.men
            ? BmrFormula.male
            : BmrFormula.female,
        primaryGoal: split == SplitMode.men
            ? Goal.muscleBuilding
            : Goal.fatLoss,
        secondaryGoal: split == SplitMode.men
            ? Goal.strength
            : Goal.flexibility,
        age: split == SplitMode.men ? 31 : 28,
        heightCm: split == SplitMode.men ? 180 : 165,
        weightKg: split == SplitMode.men ? 78 : 68,
        targetWeightKg: split == SplitMode.men ? 82 : 62,
        activity: split == SplitMode.men
            ? ActivityLevel.moderate
            : ActivityLevel.light,
        experience: split == SplitMode.men
            ? Experience.intermediate
            : Experience.beginner,
        environment: split == SplitMode.men
            ? TrainingEnvironment.gym
            : TrainingEnvironment.home,
        equipment: split == SplitMode.men
            ? TrainingEnvironment.gym.defaultEquipment
            : const {Equipment.dumbbell, Equipment.band, Equipment.mat},
        daysPerWeek: split == SplitMode.men ? 4 : 3,
        sessionMinutes: split == SplitMode.men ? 60 : 30,
        limitations: split == SplitMode.men
            ? const {LimitationArea.lowerBack}
            : const {LimitationArea.knee},
      );
      container
          .read(onboardingControllerProvider.notifier)
          .update((_) => draft);

      final shots = <(String, String)>[
        (Routes.onboardingStep(1), '1-experience'),
        (Routes.onboardingStep(2), '2-goal'),
        (Routes.onboardingStep(3), '3-body'),
        (Routes.onboardingStep(4), '4-training'),
        (Routes.onboardingStep(5), '5-limitations'),
        (Routes.onboardingStep(6), '6-nutrition'),
        (Routes.onboardingStep(7), '7-safety'),
      ];
      for (final (route, label) in shots) {
        router.go(route);
        await _frames(tester);
        await capture(tester, '$name-onboarding-$label');
      }

      router.go(Routes.generating);
      // Two of four steps done: mid-generation.
      for (var i = 0; i < 18; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      await capture(tester, '$name-onboarding-8-generating');
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      await _frames(tester);
      await capture(tester, '$name-onboarding-9-summary');
      await finishEntrances(tester);
    });
  }
}

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}
