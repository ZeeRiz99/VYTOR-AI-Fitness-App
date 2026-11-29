import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

/// Bundled imagery. Every file is CC0 / openly licensed and listed with its
/// author and source in docs/CREDITS.md.
abstract final class AppImages {
  static const _split = 'assets/images/split';

  /// Landscape hero for the Home header card.
  static String hero(SplitMode m) => '$_split/${m.name}_hero.webp';

  /// Portrait image for the onboarding "choose experience" cards.
  static String card(SplitMode m) => '$_split/${m.name}_card.webp';

  /// Where the subject's face sits, so `BoxFit.cover` crops keep it in view.
  static Alignment heroFocus(SplitMode m) => switch (m) {
    SplitMode.men => const Alignment(0.05, -0.45),
    SplitMode.women => const Alignment(0.15, -0.55),
  };

  static const all = [
    '$_split/men_hero.webp',
    '$_split/women_hero.webp',
    '$_split/men_card.webp',
    '$_split/women_card.webp',
  ];

  /// Decodes the hero images ahead of time so the Split switch never shows
  /// an empty frame while a photo loads.
  static Future<void> precacheHeroes(BuildContext context) async {
    for (final m in SplitMode.values) {
      await precacheImage(AssetImage(hero(m)), context);
    }
  }
}
