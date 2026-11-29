// Renders real-app screenshots of key screens in all 4 themes.
//
// Off by default (normal `flutter test` and CI skip it). To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test test/screenshots
// Output: ../docs/screenshots/<phase>/<theme>-<screen>.png (1170 Ã— 2532).
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/app.dart';
import 'package:vytor_ai/core/constants/app_images.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/home/presentation/screens/home_screen.dart';

import '../helpers/pump_themed.dart';

const _phase = String.fromEnvironment('SHOT_PHASE', defaultValue: 'phase3');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final outDir = Directory('../docs/screenshots/$_phase');
  final shotKey = GlobalKey();

  setUpAll(() async {
    if (!enabled) return;
    useBundledFonts();
    // Package icon fonts aren't loaded automatically in tests.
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

    testWidgets('screenshots $name', skip: !enabled, (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844) * 3
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        RepaintBoundary(
          key: shotKey,
          child: ProviderScope(
            overrides: [
              envProvider.overrideWithValue(Env.dev()),
              appDatabaseProvider.overrideWithValue(db),
              initialThemeSettingsProvider.overrideWithValue(
                ThemeSettings(
                  split: combo.$1,
                  pref: combo.$2 == Brightness.dark
                      ? ThemePref.dark
                      : ThemePref.light,
                ),
              ),
            ],
            child: const VytorApp(),
          ),
        ),
      );
      await settleFonts(tester);
      // Photos decode on real async work; finish it before capturing.
      final home = tester.element(find.byType(HomeScreen));
      await tester.runAsync(() async {
        for (final path in AppImages.all) {
          await precacheImage(AssetImage(path), home);
        }
      });
      await _frames(tester);
      await capture(tester, '$name-home');

      await tester.tap(find.text('Profile').last);
      await _frames(tester);
      await capture(tester, '$name-profile');

      final ctx = tester.element(find.byType(HomeScreen, skipOffstage: false));
      unawaitedPush(GoRouter.of(ctx), Routes.gallery);
      await _frames(tester);
      await capture(tester, '$name-gallery');
      await finishEntrances(tester);
    });
  }
}

void unawaitedPush(GoRouter router, String path) {
  // The push future completes when the route pops; screenshots don't wait.
  router.push<void>(path).ignore();
}

/// Advances ~2 s in 25 real frames so entrance, fade and ring animations
/// actually run (one long pump only fires their timers).
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}
