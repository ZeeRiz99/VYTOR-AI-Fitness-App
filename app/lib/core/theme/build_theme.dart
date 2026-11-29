import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_colors.dart';
import 'package:vytor_ai/core/theme/app_palettes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/app_typography.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';

final Map<(SplitMode, Brightness), ThemeData> _cache = {};

/// Cached [buildTheme]: each of the 4 themes is built once per run.
ThemeData themeFor(SplitMode mode, Brightness brightness) =>
    _cache.putIfAbsent((mode, brightness), () => buildTheme(mode, brightness));

/// Builds one of the 4 themes. Split Mode and brightness are independent.
ThemeData buildTheme(SplitMode mode, Brightness brightness) {
  final palette = AppPalettes.of(mode, brightness);
  final c = AppColors.fromPalette(palette, brightness);
  final type = AppTypography.build(c.text, c.muted);
  const spacing = AppSpacing();

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    primaryContainer: c.primaryContainer,
    onPrimaryContainer: c.text,
    secondary: c.secondary,
    onSecondary: c.onSecondary,
    secondaryContainer: c.secondaryContainer,
    onSecondaryContainer: c.text,
    error: c.error,
    onError: c.isDark ? c.bg : c.surface,
    surface: c.surface,
    onSurface: c.text,
    onSurfaceVariant: c.muted,
    surfaceContainerLowest: c.bg,
    surfaceContainerLow: c.surface,
    surfaceContainer: c.surface,
    surfaceContainerHigh: c.surfaceElevated,
    surfaceContainerHighest: c.surfaceElevated,
    outline: c.muted,
    outlineVariant: c.border,
    shadow: c.shadow,
    scrim: c.scrim,
    inverseSurface: c.text,
    onInverseSurface: c.bg,
    inversePrimary: c.primary,
  );

  final textTheme = type.toTextTheme();

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.bg,
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    extensions: [c, spacing, type],
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.text,
      surfaceTintColor: const Color(0x00000000),
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: type.h2,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: AppSizes.bottomNav,
      backgroundColor: c.surface,
      surfaceTintColor: const Color(0x00000000),
      indicatorColor: c.primaryContainer,
      indicatorShape: const StadiumBorder(),
      elevation: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => type.caption.copyWith(
          color: states.contains(WidgetState.selected) ? c.text : c.muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected) ? c.primary : c.muted,
        ),
      ),
    ),
    // One icon family everywhere: Lucide back arrow instead of Material's.
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (context) => const Icon(LucideIcons.arrowLeft),
    ),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: c.text, size: 24),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.text,
      contentTextStyle: type.body.copyWith(color: c.bg),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.button),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: const Color(0x00000000),
      showDragHandle: true,
      dragHandleColor: c.muted,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      hintStyle: type.body.copyWith(color: c.muted),
      labelStyle: type.body.copyWith(color: c.muted),
      contentPadding: EdgeInsets.symmetric(
        horizontal: spacing.md,
        vertical: spacing.md,
      ),
      // Essential boundary → muted (≥ 5:1), not the decorative border token.
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: c.muted),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: c.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: c.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: c.error, width: 2),
      ),
    ),
  );
}

/// Shortcuts so widgets never touch raw colours or magic numbers.
extension AppThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  AppSpacing get spacing => Theme.of(this).extension<AppSpacing>()!;
  AppTypography get type => Theme.of(this).extension<AppTypography>()!;

  /// OS "reduce motion" / "remove animations" setting.
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}
