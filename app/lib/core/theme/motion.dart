import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';

/// Motion tokens (docs/DESIGN_SYSTEM.md §4).
abstract final class Motion {
  static const Duration splitReveal = Duration(milliseconds: 450);
  static const Duration reducedFade = Duration(milliseconds: 150);
  static const Duration themeMorph = Duration(milliseconds: 350);
  static const Duration themeCrossFade = Duration(milliseconds: 250);
  static const Duration entrance = Duration(milliseconds: 320);
  static const Duration stagger = Duration(milliseconds: 60);
  static const Duration ring = Duration(milliseconds: 900);
  static const Duration quick = Duration(milliseconds: 200);

  static const Curve reveal = Curves.easeInOutCubic;
  static const Curve enter = Curves.easeOutCubic;
}

extension EntranceAnimation on Widget {
  /// Staggered card entrance: fade + 12 dp slide-up, 60 ms per [index].
  /// Disabled entirely under the OS reduce-motion setting.
  Widget entrance(BuildContext context, int index) {
    if (context.reduceMotion) return this;
    return animate(delay: Motion.stagger * index)
        .fadeIn(duration: Motion.entrance, curve: Motion.enter)
        .moveY(
          begin: 12,
          end: 0,
          duration: Motion.entrance,
          curve: Motion.enter,
        );
  }
}
