// Account and sync screenshots in all 4 themes (signed out / signed in).
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
// Output: ../docs/screenshots/phase8/<theme>-account-<state>.png
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/presentation/account_screen.dart';

import '../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final outDir = Directory('../docs/screenshots/phase8');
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
    for (final signedIn in [false, true]) {
      final name =
          '${themeName(combo)}-account-${signedIn ? 'synced' : 'signin'}';
      testWidgets(name, skip: !enabled, (tester) async {
        tester.view
          ..physicalSize = const Size(390, 844) * 3
          ..devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final kv = MemoryKeyValueStore();
        if (signedIn) {
          final store = AccountStore(kv);
          await store.saveSession(
            const AccountSession(
              email: 'ayesha@example.com',
              accessToken: 'a',
              refreshToken: 'r',
            ),
          );
          await store.setLastSync(
            DateTime.now().subtract(const Duration(minutes: 3)),
          );
        }
        await tester.pumpWidget(
          RepaintBoundary(
            key: shotKey,
            child: ProviderScope(
              overrides: [
                keyValueStoreProvider.overrideWithValue(kv),
                syncOnStartProvider.overrideWithValue(false),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: themeFor(combo.$1, combo.$2),
                home: const AccountScreen(),
              ),
            ),
          ),
        );
        await settleFonts(tester);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 80));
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
