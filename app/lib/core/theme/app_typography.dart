import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Type scale (docs/DESIGN_SYSTEM.md §3): Sora for headings and metrics,
/// Inter for body. Fonts are bundled in assets/fonts (no runtime fetching).
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.display,
    required this.h1,
    required this.h2,
    required this.title,
    required this.body,
    required this.bodyStrong,
    required this.caption,
    required this.metric,
  });

  factory AppTypography.build(Color text, Color muted) {
    const tabular = [FontFeature.tabularFigures()];
    return AppTypography(
      display: GoogleFonts.sora(
        fontSize: 34,
        height: 40 / 34,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: text,
      ),
      h1: GoogleFonts.sora(
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: text,
      ),
      h2: GoogleFonts.sora(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      title: GoogleFonts.inter(
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      body: GoogleFonts.inter(fontSize: 16, height: 24 / 16, color: text),
      bodyStrong: GoogleFonts.inter(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      caption: GoogleFonts.inter(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: muted,
      ),
      metric: GoogleFonts.sora(
        fontSize: 28,
        height: 1.1,
        fontWeight: FontWeight.w700,
        fontFeatures: tabular,
        color: text,
      ),
    );
  }

  final TextStyle display;
  final TextStyle h1;
  final TextStyle h2;
  final TextStyle title;
  final TextStyle body;
  final TextStyle bodyStrong;

  /// 13 sp, muted colour by default.
  final TextStyle caption;

  /// Tabular Sora for timers, calories and weights (scale with fontSize).
  final TextStyle metric;

  /// Maps the scale onto Material's [TextTheme] so built-in widgets match.
  TextTheme toTextTheme() => TextTheme(
    displaySmall: display,
    headlineMedium: h1,
    headlineSmall: h2,
    titleLarge: title,
    titleMedium: bodyStrong,
    titleSmall: bodyStrong.copyWith(fontSize: 14),
    bodyLarge: body,
    bodyMedium: body.copyWith(fontSize: 14, height: 20 / 14),
    bodySmall: caption,
    labelLarge: bodyStrong,
    labelMedium: caption,
    labelSmall: caption.copyWith(fontSize: 12),
  );

  @override
  AppTypography copyWith({
    TextStyle? display,
    TextStyle? h1,
    TextStyle? h2,
    TextStyle? title,
    TextStyle? body,
    TextStyle? bodyStrong,
    TextStyle? caption,
    TextStyle? metric,
  }) {
    return AppTypography(
      display: display ?? this.display,
      h1: h1 ?? this.h1,
      h2: h2 ?? this.h2,
      title: title ?? this.title,
      body: body ?? this.body,
      bodyStrong: bodyStrong ?? this.bodyStrong,
      caption: caption ?? this.caption,
      metric: metric ?? this.metric,
    );
  }

  @override
  AppTypography lerp(covariant AppTypography? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypography(
      display: l(display, other.display),
      h1: l(h1, other.h1),
      h2: l(h2, other.h2),
      title: l(title, other.title),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      caption: l(caption, other.caption),
      metric: l(metric, other.metric),
    );
  }
}
