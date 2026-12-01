// Progress tab screenshots in all 4 themes, with six weeks of logs.
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
// Output: ../docs/screenshots/phase10/<theme>-progress-<part>.png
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
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/presentation/progress_screen.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';

import '../helpers/onboarding_fixtures.dart';
import '../helpers/progress_fixtures.dart';
import '../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final outDir = Directory('../docs/screenshots/phase10');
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  // Scroll so this header sits at the top of the screen.
  const parts = {
    'top': null,
    'training': 'Training',
    'consistency': 'Consistency (4 weeks)',
  };

  for (final combo in allThemes) {
    for (final part in parts.entries) {
      final name = '${themeName(combo)}-progress-${part.key}';
      testWidgets(name, skip: !enabled, (tester) async {
        tester.view
          ..physicalSize = const Size(390, 844) * 3
          ..devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(() => closeDb(tester, db));
        await tester.runAsync(() async {
          await SettingsRepository(db).loadThemeSettings();
          await ProfileRepository(db).saveOnboarding(j1, deficitPct: 15);
          await WorkoutRepository(db).ensureCurrentPlan();
          await NutritionRepository(db).ensureCurrentPlan();
          await seedProgress(db);
        });
        await tester.pumpWidget(
          RepaintBoundary(
            key: shotKey,
            child: ProviderScope(
              overrides: [appDatabaseProvider.overrideWithValue(db)],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: themeFor(combo.$1, combo.$2),
                home: const Scaffold(body: ProgressScreen()),
              ),
            ),
          ),
        );
        await settleFonts(tester);
        await settle(tester);
        final header = part.value;
        if (header != null) {
          final list = find.byType(Scrollable).first;
          await tester.scrollUntilVisible(
            find.text(header),
            300,
            scrollable: list,
          );
          final dy = tester.getTopLeft(find.text(header)).dy;
          await tester.drag(list, Offset(0, -(dy - 24)));
          await settle(tester);
        }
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
      });
    }
  }
}
