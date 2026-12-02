// Phase 11 and 12 screenshots:
// - phase11/<theme>-account-switch.png: the choice shown when a different
//   account signs in on a phone that holds another account's data.
// - phase12/<theme>-about.png: About screen with the release version.
// - phase12/splash.png and phase12/launcher-icon.png: the launch screen and
//   the app icon on a home-screen mock (same in every theme).
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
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
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/presentation/account_screen.dart';
import 'package:vytor_ai/features/profile/presentation/screens/info_screens.dart';

import '../helpers/pump_themed.dart';
import '../tool/make_icons_test.dart' show bg, paintMark;

class _MarkPainter extends CustomPainter {
  const _MarkPainter({this.scale = 1});

  final double scale;

  @override
  void paint(Canvas canvas, Size size) =>
      paintMark(canvas, size.width, scale: scale);

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final p11 = Directory('../docs/screenshots/phase11');
  final p12 = Directory('../docs/screenshots/phase12');
  final shotKey = GlobalKey();

  setUpAll(() async {
    if (!enabled) return;
    useBundledFonts();
    final icons = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      );
    await icons.load();
    p11.createSync(recursive: true);
    p12.createSync(recursive: true);
  });

  Future<void> capture(WidgetTester tester, Widget child, String path) async {
    tester.view
      ..physicalSize = const Size(390, 844) * 3
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(key: shotKey, child: child));
    await settleFonts(tester);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(shotKey),
      );
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  for (final combo in allThemes) {
    final theme = themeName(combo);

    testWidgets('$theme-account-switch', skip: !enabled, (tester) async {
      final kv = MemoryKeyValueStore();
      final store = AccountStore(kv);
      await tester.runAsync(() async {
        await store.saveSession(
          const AccountSession(
            email: 'sara@example.com',
            accessToken: 'a',
            refreshToken: 'r',
          ),
        );
        await store.setDataOwner('ayesha@example.com');
      });
      await capture(
        tester,
        ProviderScope(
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
        '${p11.path}/$theme-account-switch.png',
      );
      expect(
        find.text('This phone has data from another account'),
        findsOneWidget,
      );
    });

    testWidgets('$theme-about', skip: !enabled, (tester) async {
      await capture(
        tester,
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: themeFor(combo.$1, combo.$2),
          home: const AboutScreen(),
        ),
        '${p12.path}/$theme-about.png',
      );
      expect(find.text('Version 1.0.0.'), findsOneWidget);
    });
  }

  testWidgets('splash', skip: !enabled, (tester) async {
    await capture(
      tester,
      const ColoredBox(
        color: bg,
        child: Center(
          child: CustomPaint(
            size: Size.square(160),
            painter: _MarkPainter(scale: 0.86),
          ),
        ),
      ),
      '${p12.path}/splash.png',
    );
  });

  testWidgets('launcher-icon', skip: !enabled, (tester) async {
    Widget tile(Widget icon, String label) => Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(dimension: 96, child: icon),
          const SizedBox(height: 10),
          Text(
            label,
            style: context.type.bodyStrong.copyWith(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
    Widget blank(Color c) => DecoratedBox(
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
    await capture(
      tester,
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: themeFor(SplitMode.men, Brightness.dark),
        home: Material(
          type: MaterialType.transparency,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2B3240), Color(0xFF12151B)],
              ),
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  tile(blank(const Color(0xFF3A4150)), ' '),
                  tile(
                    const ClipOval(
                      child: ColoredBox(
                        color: bg,
                        child: CustomPaint(
                          size: Size.square(96),
                          painter: _MarkPainter(scale: 0.86),
                        ),
                      ),
                    ),
                    'VYTOR AI',
                  ),
                  tile(blank(const Color(0xFF3A4150)), ' '),
                ],
              ),
            ),
          ),
        ),
      ),
      '${p12.path}/launcher-icon.png',
    );
  });
}
