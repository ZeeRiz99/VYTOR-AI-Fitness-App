import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

/// Raw, hand-tuned colours for one theme combination.
///
/// Source of truth: docs/DESIGN_SYSTEM.md §1. Every text/background pair is
/// WCAG AA (verified by scripts/contrast_check.py and test/core/theme).
@immutable
class AppPalette {
  const AppPalette({
    required this.bg,
    required this.surface,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.text,
    required this.muted,
    required this.success,
    required this.warning,
    required this.error,
  });

  final Color bg;
  final Color surface;
  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color onSecondary;
  final Color text;
  final Color muted;
  final Color success;
  final Color warning;
  final Color error;
}

abstract final class AppPalettes {
  /// MEN, "Carbon Volt" (dark).
  static const AppPalette menDark = AppPalette(
    bg: Color(0xFF0E0F12),
    surface: Color(0xFF1A1C21),
    primary: Color(0xFFC6FF3D),
    onPrimary: Color(0xFF0E0F12),
    secondary: Color(0xFF3DD6FF),
    onSecondary: Color(0xFF0E0F12),
    text: Color(0xFFF5F7FA),
    muted: Color(0xFF8A8F98),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFFF7A7A),
  );

  /// MEN, "Carbon Volt" (light). Accents darkened from the brief for AA.
  static const AppPalette menLight = AppPalette(
    bg: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    primary: Color(0xFF4F7A00),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF007A97),
    onSecondary: Color(0xFFFFFFFF),
    text: Color(0xFF111317),
    muted: Color(0xFF5E636B),
    success: Color(0xFF15803D),
    warning: Color(0xFFA15C07),
    error: Color(0xFFC62828),
  );

  /// WOMEN, "Coral Bloom" (dark).
  static const AppPalette womenDark = AppPalette(
    bg: Color(0xFF120E14),
    surface: Color(0xFF1E1822),
    primary: Color(0xFFFF6B8B),
    onPrimary: Color(0xFF120E14),
    secondary: Color(0xFFA78BFA),
    onSecondary: Color(0xFF120E14),
    text: Color(0xFFFAF5F8),
    muted: Color(0xFF9A8F9E),
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFFF8A8A),
  );

  /// WOMEN, "Coral Bloom" (light). Accents darkened from the brief for AA.
  static const AppPalette womenLight = AppPalette(
    bg: Color(0xFFFFF7F9),
    surface: Color(0xFFFFFFFF),
    primary: Color(0xFFDB2751),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF7A5AE0),
    onSecondary: Color(0xFFFFFFFF),
    text: Color(0xFF1A1218),
    muted: Color(0xFF6B5F6E),
    success: Color(0xFF15803D),
    warning: Color(0xFFA15C07),
    error: Color(0xFFC62828),
  );

  static AppPalette of(SplitMode split, Brightness brightness) =>
      switch ((split, brightness)) {
        (SplitMode.men, Brightness.dark) => menDark,
        (SplitMode.men, Brightness.light) => menLight,
        (SplitMode.women, Brightness.dark) => womenDark,
        (SplitMode.women, Brightness.light) => womenLight,
      };
}
