import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';

/// Empty state: icon + one-line explanation + at most one action.
class VEmptyState extends StatelessWidget {
  const VEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    return Padding(
      padding: EdgeInsets.all(s.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: c.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: c.primary),
          ),
          SizedBox(height: s.md),
          Text(title, style: context.type.title, textAlign: TextAlign.center),
          SizedBox(height: s.xs),
          Text(
            message,
            style: context.type.body.copyWith(color: c.muted),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: s.lg),
            VButton(label: actionLabel!, onPressed: onAction, expand: false),
          ],
        ],
      ),
    );
  }
}

/// Error state: plain-language message + what to do + Retry. Never a trace.
class VErrorState extends StatelessWidget {
  const VErrorState({
    required this.message,
    required this.onRetry,
    super.key,
    this.title = 'Something went wrong',
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    return Padding(
      padding: EdgeInsets.all(s.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.circleAlert, size: 40, color: c.error),
          SizedBox(height: s.md),
          Text(title, style: context.type.title, textAlign: TextAlign.center),
          SizedBox(height: s.xs),
          Text(
            message,
            style: context.type.body.copyWith(color: c.muted),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: s.lg),
          VButton.secondary(
            label: 'Try again',
            icon: LucideIcons.rotateCw,
            onPressed: onRetry,
            expand: false,
          ),
        ],
      ),
    );
  }
}

/// Skeleton block matching the final layout's shape. The shimmer is
/// removed under reduce motion.
class VSkeleton extends StatelessWidget {
  const VSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = AppRadius.chip,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.track,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    final skeleton = ExcludeSemantics(child: box);
    if (context.reduceMotion) return skeleton;
    return skeleton
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(
          duration: const Duration(milliseconds: 1400),
          color: c.text.withValues(alpha: 0.06),
        );
  }
}
