import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/haptics.dart';

class VSegment<T> {
  const VSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Pill segmented control (theme picker, units, onboarding choices).
class VSegmented<T> extends StatelessWidget {
  const VSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
    this.semanticLabel,
  });

  final List<VSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final duration = context.reduceMotion ? Duration.zero : Motion.quick;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: Border.all(color: c.muted.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            for (final s in segments)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: s.value == selected,
                  label: s.label,
                  excludeSemantics: true,
                  child: AnimatedContainer(
                    duration: duration,
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.minTap - 8,
                    ),
                    decoration: BoxDecoration(
                      color: s.value == selected
                          ? c.primary
                          : c.surface.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                        onTap: s.value == selected
                            ? null
                            : () {
                                Haptics.toggle();
                                onChanged(s.value);
                              },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: context.spacing.xs,
                            horizontal: context.spacing.xxs,
                          ),
                          child: _SegmentLabel(
                            segment: s,
                            color: s.value == selected ? c.onPrimary : c.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentLabel<T> extends StatelessWidget {
  const _SegmentLabel({required this.segment, required this.color});

  final VSegment<T> segment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (segment.icon != null) ...[
          Icon(segment.icon, size: 18, color: color),
          SizedBox(width: context.spacing.xxs + 2),
        ],
        Flexible(
          child: Text(
            segment.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.caption.copyWith(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
