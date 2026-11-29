import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';

/// Base surface. Dark: 1 px border, no shadow. Light: soft shadow.
class VCard extends StatelessWidget {
  const VCard({
    required this.child,
    super.key,
    this.padding,
    this.onTap,
    this.semanticLabel,
    this.gradient = false,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  /// Required when [onTap] is set, so screen readers can announce the card.
  final String? semanticLabel;

  /// Use the subtle primary → secondary hero gradient as background.
  final bool gradient;

  /// Optional token colour override (e.g. `colors.primaryContainer`).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(AppRadius.card);
    final content = Padding(
      padding: padding ?? EdgeInsets.all(context.spacing.md),
      child: child,
    );
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: gradient ? null : (color ?? c.surface),
        gradient: gradient ? c.heroGradient : null,
        borderRadius: radius,
        border: c.isDark ? Border.all(color: c.border) : null,
        boxShadow: c.cardShadow,
      ),
      child: onTap == null
          ? content
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: content,
              ),
            ),
    );
    if (onTap == null) return card;
    return Semantics(button: true, label: semanticLabel, child: card);
  }
}
