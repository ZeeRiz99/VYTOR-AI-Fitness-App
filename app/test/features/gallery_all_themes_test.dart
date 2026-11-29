import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_colors.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/features/settings/presentation/screens/gallery_screen.dart';

import '../helpers/pump_themed.dart';

void main() {
  setUpAll(useBundledFonts);

  for (final combo in allThemes) {
    final name = themeName(combo);

    for (final size in const [
      Size(360, 740),
      Size(390, 844),
      Size(820, 1180),
    ]) {
      testWidgets('gallery renders in $name at ${size.width.toInt()}dp', (
        tester,
      ) async {
        await pumpThemed(
          tester,
          const GalleryScreen(),
          combo: combo,
          size: size,
          overrides: [
            initialThemeSettingsProvider.overrideWithValue(
              ThemeSettings(split: combo.$1, pref: ThemePref.system),
            ),
          ],
        );
        // The skeleton shimmer loops forever, so pump fixed steps, not settle.
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        final context = tester.element(find.byType(GalleryScreen));
        final colors = Theme.of(context).extension<AppColors>()!;
        expect(colors.isDark, combo.$2 == Brightness.dark);

        // Scroll the whole gallery; any overflow or build error fails.
        await tester.dragUntilVisible(
          find.text('Try again'),
          find.byType(Scrollable).first,
          const Offset(0, -300),
        );
        await finishEntrances(tester);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('tap targets are at least 48 dp in $name', (tester) async {
      await pumpThemed(
        tester,
        const GalleryScreen(),
        combo: combo,
        overrides: [
          initialThemeSettingsProvider.overrideWithValue(
            ThemeSettings(split: combo.$1, pref: ThemePref.system),
          ),
        ],
      );
      // The skeleton shimmer loops forever, so pump fixed steps, not settle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      for (final element in find.byType(VButton).evaluate()) {
        final box = element.renderObject! as RenderBox;
        expect(box.size.height, greaterThanOrEqualTo(48));
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await finishEntrances(tester);
    });
  }
}
