import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/constants/app_images.dart';
import 'package:vytor_ai/core/theme/app_colors.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/app_typography.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

import '../../helpers/pump_themed.dart';

double _luminance(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

/// WCAG 2.1 contrast ratio.
double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  // google_fonts loads bundled assets through the test binding.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(useBundledFonts);

  group('buildTheme', () {
    for (final combo in allThemes) {
      final name = themeName(combo);

      test('$name carries all design extensions', () {
        final t = themeFor(combo.$1, combo.$2);
        expect(t.brightness, combo.$2);
        expect(t.extension<AppColors>(), isNotNull);
        expect(t.extension<AppSpacing>(), isNotNull);
        expect(t.extension<AppTypography>(), isNotNull);
        expect(t.scaffoldBackgroundColor, t.extension<AppColors>()!.bg);
      });

      test('$name meets WCAG AA for every text pair', () {
        final c = themeFor(combo.$1, combo.$2).extension<AppColors>()!;
        final pairs = <String, (Color, Color, double)>{
          'text/bg': (c.text, c.bg, 4.5),
          'text/surface': (c.text, c.surface, 4.5),
          'text/surfaceElevated': (c.text, c.surfaceElevated, 4.5),
          'muted/bg': (c.muted, c.bg, 4.5),
          'muted/surface': (c.muted, c.surface, 4.5),
          'primary/bg': (c.primary, c.bg, 4.5),
          'primary/surface': (c.primary, c.surface, 4.5),
          'secondary/bg': (c.secondary, c.bg, 4.5),
          'onPrimary/primary': (c.onPrimary, c.primary, 4.5),
          'onSecondary/secondary': (c.onSecondary, c.secondary, 4.5),
          'text/primaryContainer': (c.text, c.primaryContainer, 4.5),
          'primary/primaryContainer': (c.primary, c.primaryContainer, 3),
          'success/surface': (c.success, c.surface, 4.5),
          'warning/surface': (c.warning, c.surface, 4.5),
          'error/surface': (c.error, c.surface, 4.5),
        };
        for (final MapEntry(key: pair, value: (fg, bg, min)) in pairs.entries) {
          expect(
            contrast(fg, bg),
            greaterThanOrEqualTo(min),
            reason: '$name $pair',
          );
        }
      });
    }

    test('Split Mode and brightness are independent (4 distinct themes)', () {
      final primaries = {
        for (final combo in allThemes)
          themeFor(combo.$1, combo.$2).extension<AppColors>()!.primary,
      };
      expect(primaries, hasLength(4));
    });

    test('dark themes have no card shadows, light themes do', () {
      for (final combo in allThemes) {
        final c = themeFor(combo.$1, combo.$2).extension<AppColors>()!;
        expect(
          c.cardShadow.isEmpty,
          combo.$2 == Brightness.dark,
          reason: themeName(combo),
        );
      }
    });

    test('themeFor caches each combination', () {
      expect(
        identical(
          themeFor(SplitMode.women, Brightness.dark),
          themeFor(SplitMode.women, Brightness.dark),
        ),
        isTrue,
      );
    });
  });

  test('text on photos stays ≥ 7:1 even over a pure-white photo', () {
    for (final combo in allThemes) {
      final c = themeFor(combo.$1, combo.$2).extension<AppColors>()!;
      // Weakest scrim stop that sits behind text (the 70% stop).
      final scrimAtText = c.imageScrim.colors[2];
      final worstCase = Color.alphaBlend(scrimAtText, const Color(0xFFFFFFFF));
      expect(
        contrast(c.onImage, worstCase),
        greaterThanOrEqualTo(7),
        reason: themeName(combo),
      );
    }
  });

  test('every bundled image asset exists and is ≤ 200 KB', () {
    for (final path in AppImages.all) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: path);
      expect(file.lengthSync(), lessThanOrEqualTo(200 * 1024), reason: path);
    }
  });

  test('AppColors.lerp interpolates between themes', () {
    final a = themeFor(SplitMode.men, Brightness.dark).extension<AppColors>()!;
    final b = themeFor(
      SplitMode.women,
      Brightness.light,
    ).extension<AppColors>()!;
    expect(a.lerp(b, 0).primary, a.primary);
    expect(a.lerp(b, 1).primary, b.primary);
    expect(a.lerp(b, 1).isDark, isFalse);
  });
}
