// Reminders screen and the photo consent card, in all 4 themes.
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
// Output: ../docs/screenshots/phase10/<theme>-reminders.png and
// <theme>-photos-consent.png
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
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/features/profile/presentation/screens/consents_screen.dart';
import 'package:vytor_ai/features/progress/data/photo_repository.dart';
import 'package:vytor_ai/features/progress/presentation/photos_section.dart';
import 'package:vytor_ai/features/reminders/data/reminder_repository.dart';
import 'package:vytor_ai/features/reminders/presentation/reminders_screen.dart';

import '../features/reminders/reminders_test.dart' show FakeScheduler;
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

  for (final combo in allThemes) {
    for (final part in ['reminders', 'photos-consent']) {
      final name = '${themeName(combo)}-$part';
      testWidgets(name, skip: !enabled, (tester) async {
        tester.view
          ..physicalSize = const Size(390, 844) * 3
          ..devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(() => closeDb(tester, db));
        final scheduler = FakeScheduler();
        await tester.runAsync(() async {
          final repo = ReminderRepository(db, scheduler);
          await repo.save(ReminderKind.workout, enabled: true, minute: 1050);
          await repo.save(ReminderKind.water, enabled: true);
          await repo.save(ReminderKind.lunch, enabled: true);
        });
        await tester.pumpWidget(
          RepaintBoundary(
            key: shotKey,
            child: ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                reminderSchedulerProvider.overrideWithValue(scheduler),
                photoDirProvider.overrideWithValue(
                  () async => Directory.systemTemp,
                ),
                activeConsentsProvider.overrideWith(
                  (ref) => Stream.value(const <String>{}),
                ),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: themeFor(combo.$1, combo.$2),
                home: part == 'reminders'
                    ? const RemindersScreen()
                    : const Scaffold(
                        body: VScreen(children: [PhotosSection()]),
                      ),
              ),
            ),
          ),
        );
        await settleFonts(tester);
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pumpAndSettle();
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
