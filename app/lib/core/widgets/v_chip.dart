import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/haptics.dart';

/// Filter / choice chip. 36 dp visual height inside a 48 dp tap target.
class VChip extends StatelessWidget {
  const VChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
    this.icon,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.onPrimary : c.text;
    final radius = BorderRadius.circular(AppRadius.chip);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        height: AppSizes.minTap,
        // widthFactor 1: hug the chip; a plain Center fills the whole line
        // inside a Wrap.
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: context.reduceMotion ? Duration.zero : Motion.quick,
            height: 36,
            decoration: BoxDecoration(
              color: selected ? c.primary : c.surface,
              borderRadius: radius,
              border: Border.all(color: selected ? c.primary : c.muted),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: () {
                  Haptics.toggle();
                  onSelected(!selected);
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: context.spacing.sm),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 16, color: fg),
                        SizedBox(width: context.spacing.xxs + 2),
                      ],
                      Text(
                        label,
                        style: context.type.caption.copyWith(
                          color: fg,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
