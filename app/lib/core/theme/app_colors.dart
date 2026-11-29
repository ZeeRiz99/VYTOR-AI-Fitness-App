import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_palettes.dart';

/// Semantic colour tokens. Widgets read colours ONLY from here
/// (`context.colors`), never from literals.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surfaceElevated,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.text,
    required this.muted,
    required this.border,
    required this.success,
    required this.warning,
    required this.error,
    required this.scrim,
    required this.shadow,
    required this.track,
  });

  /// Derives the full token set from a hand-tuned palette
  /// (docs/DESIGN_SYSTEM.md §1 "Derived tokens").
  factory AppColors.fromPalette(AppPalette p, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return AppColors(
      isDark: isDark,
      bg: p.bg,
      surface: p.surface,
      surfaceElevated: isDark
          ? Color.alphaBlend(p.text.withValues(alpha: 0.04), p.surface)
          : p.surface,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: Color.alphaBlend(
        p.primary.withValues(alpha: isDark ? 0.14 : 0.10),
        p.surface,
      ),
      secondary: p.secondary,
      onSecondary: p.onSecondary,
      secondaryContainer: Color.alphaBlend(
        p.secondary.withValues(alpha: 0.12),
        p.surface,
      ),
      text: p.text,
      muted: p.muted,
      border: p.text.withValues(alpha: isDark ? 0.10 : 0.08),
      success: p.success,
      warning: p.warning,
      error: p.error,
      scrim: const Color(0xFF000000).withValues(alpha: isDark ? 0.6 : 0.4),
      shadow: isDark ? const Color(0x00000000) : p.text.withValues(alpha: 0.06),
      track: p.text.withValues(alpha: isDark ? 0.10 : 0.07),
    );
  }

  final bool isDark;
  final Color bg;
  final Color surface;
  final Color surfaceElevated;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color text;
  final Color muted;

  /// Decorative only (10% / 8%). Essential boundaries use [muted].
  final Color border;
  final Color success;
  final Color warning;
  final Color error;
  final Color scrim;

  /// Transparent in dark mode (no heavy shadows), soft in light mode.
  final Color shadow;

  /// Background of rings, bars and sliders.
  final Color track;

  /// Text and icons placed on photos. Photos look the same in light and dark
  /// mode, so this is always light; legibility comes from [imageScrim].
  Color get onImage => const Color(0xFFFFFFFF);

  /// Bottom-up darkening behind text on photos. At the text area (≥ 78%
  /// black) white text stays above 7:1 even on a pure-white photo.
  LinearGradient get imageScrim => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: const [0, 0.35, 0.7, 1],
    colors: [
      const Color(0xFF000000).withValues(alpha: 0),
      const Color(0xFF000000).withValues(alpha: 0.15),
      const Color(0xFF000000).withValues(alpha: 0.78),
      const Color(0xFF000000).withValues(alpha: 0.88),
    ],
  );

  /// Hero gradient: primary → secondary, low opacity over [surface].
  LinearGradient get heroGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.alphaBlend(
        primary.withValues(alpha: isDark ? 0.18 : 0.10),
        surface,
      ),
      Color.alphaBlend(
        secondary.withValues(alpha: isDark ? 0.18 : 0.10),
        surface,
      ),
    ],
  );

  List<BoxShadow> get cardShadow => isDark
      ? const []
      : [BoxShadow(color: shadow, blurRadius: 16, offset: const Offset(0, 4))];

  @override
  AppColors copyWith({
    bool? isDark,
    Color? bg,
    Color? surface,
    Color? surfaceElevated,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryContainer,
    Color? text,
    Color? muted,
    Color? border,
    Color? success,
    Color? warning,
    Color? error,
    Color? scrim,
    Color? shadow,
    Color? track,
  }) {
    return AppColors(
      isDark: isDark ?? this.isDark,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
      track: track ?? this.track,
    );
  }

  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceElevated: l(surfaceElevated, other.surfaceElevated),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primaryContainer: l(primaryContainer, other.primaryContainer),
      secondary: l(secondary, other.secondary),
      onSecondary: l(onSecondary, other.onSecondary),
      secondaryContainer: l(secondaryContainer, other.secondaryContainer),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      border: l(border, other.border),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      error: l(error, other.error),
      scrim: l(scrim, other.scrim),
      shadow: l(shadow, other.shadow),
      track: l(track, other.track),
    );
  }
}
