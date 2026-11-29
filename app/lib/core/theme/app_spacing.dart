import 'package:material_ui/material_ui.dart';

/// Spacing scale (docs/DESIGN_SYSTEM.md §3). Read via `context.spacing`.
@immutable
class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    this.xxs = 4,
    this.xs = 8,
    this.sm = 12,
    this.md = 16,
    this.lg = 24,
    this.xl = 32,
    this.xxl = 48,
  });

  final double xxs;
  final double xs;
  final double sm;
  final double md;
  final double lg;
  final double xl;
  final double xxl;

  /// Horizontal screen gutter: 16 on phones, 24 from 600 dp.
  double gutter(double width) => width >= 600 ? lg : md;

  @override
  AppSpacing copyWith({
    double? xxs,
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? xxl,
  }) {
    return AppSpacing(
      xxs: xxs ?? this.xxs,
      xs: xs ?? this.xs,
      sm: sm ?? this.sm,
      md: md ?? this.md,
      lg: lg ?? this.lg,
      xl: xl ?? this.xl,
      xxl: xxl ?? this.xxl,
    );
  }

  // Spacing is identical across themes, so there is nothing to interpolate.
  @override
  AppSpacing lerp(covariant AppSpacing? other, double t) => this;
}

/// Corner radii (docs/DESIGN_SYSTEM.md §3).
abstract final class AppRadius {
  static const double card = 24;
  static const double button = 16;
  static const double chip = 12;
  static const double input = 16;
  static const double sheet = 28;
  static const double pill = 999;
}

/// Fixed component sizes (docs/DESIGN_SYSTEM.md §3).
abstract final class AppSizes {
  static const double minTap = 48;
  static const double buttonPrimary = 56;
  static const double buttonSecondary = 48;
  static const double bottomNav = 72;
}
