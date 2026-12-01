import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/constants/env.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/presentation/account_screen.dart';

import '../../helpers/pump_themed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  testWidgets('signed out: create-account form; offline error is shown', (
    tester,
  ) async {
    final kv = MemoryKeyValueStore();
    await pumpThemed(
      tester,
      const AccountScreen(),
      combo: allThemes.first,
      overrides: [
        keyValueStoreProvider.overrideWithValue(kv),
        // Requests can't succeed here; the screen must show an error.
        envProvider.overrideWithValue(
          const Env(flavor: Flavor.dev, apiBaseUrl: 'http://127.0.0.1:9'),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('Create account and sync'), findsOneWidget);
    expect(find.text('Server (dev)'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in and sync'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Email'), 'a@b.co');
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'long enough pw',
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Sign in and sync'));
      await Future<void>.delayed(const Duration(seconds: 3));
    });
    await tester.pumpAndSettle();
    // Widget tests block real HTTP, so this is the server-error path; on a
    // phone with no server it reads "Can't reach the server".
    expect(find.textContaining('server'), findsWidgets);
    expect(kv.values, isEmpty, reason: 'nothing stored on failure');
  });

  for (final combo in allThemes) {
    testWidgets('no overflow at 360 dp, 1.3× text, ${themeName(combo)}', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpThemed(
        tester,
        const AccountScreen(),
        combo: combo,
        size: const Size(360, 740),
        overrides: [
          keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore()),
        ],
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
