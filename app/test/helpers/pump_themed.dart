import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/app_router.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';

/// The 4 theme combinations, for `for (final combo in allThemes)` loops.
const List<(SplitMode, Brightness)> allThemes = [
  (SplitMode.men, Brightness.dark),
  (SplitMode.men, Brightness.light),
  (SplitMode.women, Brightness.dark),
  (SplitMode.women, Brightness.light),
];

String themeName((SplitMode, Brightness) combo) =>
    '${combo.$1.name}-${combo.$2.name}';

/// Tests use the bundled font assets, exactly like the app.
void useBundledFonts() => GoogleFonts.config.allowRuntimeFetching = false;

/// Waits (in real time) for the bundled fonts to register, then pumps so
/// the font-change relayout happens inside the test, not after it.
Future<void> settleFonts(WidgetTester tester) async {
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump();
}

/// Lets staggered entrance timers (≤ ~1 s) finish before the test ends.
Future<void> finishEntrances(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 2));

/// Pumps [child] inside a MaterialApp using one of the 4 themes.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  required (SplitMode, Brightness) combo,
  List<Override> overrides = const [],
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(theme: themeFor(combo.$1, combo.$2), home: child),
    ),
  );
  await settleFonts(tester);
}

/// Overrides for tests that start the full app as a returning user:
/// onboarding done, splash skipped, so it opens straight on Home.
final List<Override> returningUser = [
  initialRouteProvider.overrideWithValue(Routes.home),
  initialOnboardedProvider.overrideWithValue(true),
];

/// Closes a Drift database at the end of a widget test: unmount the app,
/// let Drift's stream-query cleanup timers run, then close in real async.
/// A plain `db.close()` under the fake test clock waits forever once the
/// UI has live query streams.
Future<void> closeDb(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  await tester.runAsync(db.close);
}
