// AI coach screenshots in all 4 themes (consent step and a chat).
//
// Off by default. To generate:
//   $env:VYTOR_SCREENSHOTS = '1'; flutter test --concurrency=1 test/screenshots
// Output: ../docs/screenshots/phase9/<theme>-coach-<state>.png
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
import 'package:vytor_ai/features/assistant/application/coach_controller.dart';
import 'package:vytor_ai/features/assistant/data/coach_api.dart';
import 'package:vytor_ai/features/assistant/presentation/assistant_screen.dart';
import 'package:vytor_ai/features/profile/presentation/screens/consents_screen.dart';

import '../helpers/pump_themed.dart';

class _SignedIn extends AccountController {
  @override
  AccountState build() => const AccountState(email: 'ayesha@example.com');

  @override
  Future<void> syncNow() async {}
}

class _Coach implements CoachApi {
  @override
  Future<CoachReply> chat(String message, {String? conversationId}) async =>
      const CoachReply(
        conversationId: 'c1',
        reply:
            'Your target is about 1,650 kcal a day (estimate). It starts '
            'from your height, weight, age and activity, then takes off a '
            'gentle 15% so you lose around 0.4 kg a week without dropping '
            'below a safe minimum. Hit your protein (about 120 g) and the '
            'scale trend will do the rest.',
        suggestions: ['How much protein?', 'Can I eat out?'],
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['VYTOR_SCREENSHOTS'] == '1';
  final outDir = Directory('../docs/screenshots/phase9');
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
    for (final state in ['consent', 'start', 'chat']) {
      final name = '${themeName(combo)}-coach-$state';
      testWidgets(name, skip: !enabled, (tester) async {
        tester.view
          ..physicalSize = const Size(390, 844) * 3
          ..devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          RepaintBoundary(
            key: shotKey,
            child: ProviderScope(
              overrides: [
                keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
                accountControllerProvider.overrideWith(_SignedIn.new),
                activeConsentsProvider.overrideWith(
                  (ref) => Stream.value(
                    state == 'consent' ? <String>{} : {'ai_profile_use'},
                  ),
                ),
                coachApiProvider.overrideWith((ref) async => _Coach()),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: themeFor(combo.$1, combo.$2),
                home: const AssistantScreen(),
              ),
            ),
          ),
        );
        await settleFonts(tester);
        await tester.pumpAndSettle();
        if (state == 'chat') {
          await tester.tap(find.text(AssistantScreen.starters.first));
          await tester.pumpAndSettle();
        }
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(shotKey),
          );
          final image = await boundary.toImage(pixelRatio: 3);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          File(
            '${outDir.path}/$name.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      });
    }
  }
}
