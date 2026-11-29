import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';

enum VButtonVariant { primary, secondary, ghost, destructive }

/// Primary 56 dp, others 48 dp. Shows a spinner and blocks taps while
/// [loading]. A null [onPressed] renders the disabled state.
class VButton extends StatelessWidget {
  const VButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = VButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  const VButton.secondary({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.loading = false,
    this.expand = true,
  }) : variant = VButtonVariant.secondary;

  const VButton.ghost({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.loading = false,
    this.expand = false,
  }) : variant = VButtonVariant.ghost;

  final String label;
  final VoidCallback? onPressed;
  final VButtonVariant variant;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !loading;
    final (Color bg, Color fg, Color? outline) = switch (variant) {
      VButtonVariant.primary => (c.primary, c.onPrimary, null),
      VButtonVariant.secondary => (c.surface, c.text, c.muted),
      VButtonVariant.ghost => (c.bg.withValues(alpha: 0), c.primary, null),
      VButtonVariant.destructive => (
        c.error,
        c.isDark ? c.bg : c.surface,
        null,
      ),
    };
    final height = variant == VButtonVariant.primary
        ? AppSizes.buttonPrimary
        : AppSizes.buttonSecondary;
    final radius = BorderRadius.circular(AppRadius.button);

    final labelStyle = context.type.bodyStrong.copyWith(color: fg);
    final content = loading
        ? SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: fg),
                SizedBox(width: context.spacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  style: labelStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      label: loading ? '$label, loading' : label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: height,
            minWidth: expand ? double.infinity : AppSizes.minTap,
          ),
          child: Material(
            color: bg,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: outline == null
                  ? BorderSide.none
                  : BorderSide(color: outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.spacing.lg),
                child: Center(widthFactor: 1, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
