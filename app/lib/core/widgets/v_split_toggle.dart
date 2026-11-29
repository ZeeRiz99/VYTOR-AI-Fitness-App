import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_reveal.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/utils/haptics.dart';

/// MEN / WOMEN pill switch. Changing it spreads the new palette from the
/// toggle with the circular reveal (450 ms, easeInOutCubic).
class VSplitToggle extends ConsumerWidget {
  const VSplitToggle({super.key, this.width = 148});

  final double width;

  static String label(SplitMode m) => m == SplitMode.men ? 'MEN' : 'WOMEN';

  Future<void> _switch(BuildContext context, WidgetRef ref) async {
    final box = context.findRenderObject() as RenderBox?;
    final controller = ref.read(themeControllerProvider.notifier);
    final host = ThemeRevealHost.maybeOf(context);
    final reduce = context.reduceMotion;
    Haptics.toggle();
    if (box == null || host == null || !box.hasSize) {
      await controller.toggleSplit();
      return;
    }
    await host.reveal(
      globalCenter: box.localToGlobal(box.size.center(Offset.zero)),
      reduceMotion: reduce,
      change: controller.toggleSplit,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final split = ref.watch(themeControllerProvider.select((s) => s.split));
    final isMen = split == SplitMode.men;
    final other = isMen ? SplitMode.women : SplitMode.men;
    final duration = context.reduceMotion ? Duration.zero : Motion.quick;
    const height = 40.0;

    TextStyle style({required bool selected}) => context.type.caption.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
      color: selected ? c.onPrimary : c.muted,
    );

    return Semantics(
      button: true,
      label: 'Experience: ${isMen ? 'Men' : 'Women'}',
      hint:
          'Double tap to switch to ${other == SplitMode.men ? 'Men' : 'Women'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _switch(context, ref),
        child: SizedBox(
          width: width,
          height: AppSizes.minTap,
          child: Center(
            child: Container(
              height: height,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: c.muted.withValues(alpha: 0.5)),
              ),
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: duration,
                    curve: Motion.reveal,
                    alignment: isMen
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.primary,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final m in SplitMode.values)
                        Expanded(
                          child: Center(
                            child: Text(
                              label(m),
                              style: style(selected: m == split),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
