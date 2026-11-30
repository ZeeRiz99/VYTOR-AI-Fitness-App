import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/haptics.dart';

/// A large selectable card (single or multi choice) with an optional icon
/// and description. Selection is shown by fill, border and a check badge,
/// never by colour alone.
class VOptionTile extends StatelessWidget {
  const VOptionTile({
    required this.title,
    required this.selected,
    required this.onTap,
    super.key,
    this.subtitle,
    this.icon,
    this.multi = false,
    this.stacked = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  /// Checkbox semantics instead of radio semantics.
  final bool multi;

  /// Icon and check on top, text below: for narrow grid columns, where a
  /// single row would squeeze the title.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    final radius = BorderRadius.circular(AppRadius.button);
    final duration = context.reduceMotion ? Duration.zero : Motion.quick;

    return Semantics(
      button: true,
      selected: selected,
      checked: multi ? selected : null,
      inMutuallyExclusiveGroup: !multi,
      label: subtitle == null ? title : '$title. $subtitle',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        decoration: BoxDecoration(
          color: selected ? c.primaryContainer : c.surface,
          borderRadius: radius,
          border: Border.all(
            color: selected ? c.primary : c.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              Haptics.toggle();
              onTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.minTap + 8),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: s.md, vertical: s.sm),
                child: stacked ? _stacked(context) : _row(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension on VOptionTile {
  Widget _iconBubble(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: context.reduceMotion ? Duration.zero : Motion.quick,
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.primary : c.bg,
      ),
      child: Icon(icon, size: 20, color: selected ? c.onPrimary : c.primary),
    );
  }

  Widget _texts(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: context.type.bodyStrong),
        if (subtitle != null)
          Text(
            subtitle!,
            style: context.type.caption.copyWith(
              color: selected ? c.text : c.muted,
            ),
          ),
      ],
    );
  }

  Widget _row(BuildContext context) {
    final s = context.spacing;
    return Row(
      children: [
        if (icon != null) ...[_iconBubble(context), SizedBox(width: s.sm)],
        Expanded(child: _texts(context)),
        SizedBox(width: s.xs),
        _CheckBadge(selected: selected, multi: multi),
      ],
    );
  }

  Widget _stacked(BuildContext context) {
    final s = context.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) _iconBubble(context),
            const Spacer(),
            _CheckBadge(selected: selected, multi: multi),
          ],
        ),
        SizedBox(height: s.sm),
        _texts(context),
      ],
    );
  }
}

class _CheckBadge extends StatelessWidget {
  const _CheckBadge({required this.selected, required this.multi});

  final bool selected;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = multi
        ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))
        : const CircleBorder();
    return AnimatedContainer(
      duration: context.reduceMotion ? Duration.zero : Motion.quick,
      width: 24,
      height: 24,
      decoration: ShapeDecoration(
        color: selected ? c.primary : const Color(0x00000000),
        shape: shape.copyWith(
          side: BorderSide(color: selected ? c.primary : c.muted, width: 2),
        ),
      ),
      child: selected
          ? Icon(LucideIcons.check, size: 16, color: c.onPrimary)
          : null,
    );
  }
}

/// Lays out tiles in [columns] equal-width columns (1 column under 360 dp).
class VOptionGrid extends StatelessWidget {
  const VOptionGrid({required this.children, super.key, this.columns = 2});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final gap = context.spacing.sm;
    return LayoutBuilder(
      builder: (context, box) {
        final cols = box.maxWidth < 300 ? 1 : columns;
        // Rows of equal-height tiles, so long descriptions don't leave
        // ragged edges.
        return Column(
          children: [
            for (var i = 0; i < children.length; i += cols) ...[
              if (i > 0) SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = 0; j < cols; j++) ...[
                      if (j > 0) SizedBox(width: gap),
                      Expanded(
                        child: i + j < children.length
                            ? children[i + j]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
