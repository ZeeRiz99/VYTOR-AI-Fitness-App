import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';

/// Sun ↔ moon morph: rays retract and rotate while a mask slides in to
/// carve the crescent (350 ms).
class SunMoonIcon extends StatelessWidget {
  const SunMoonIcon({required this.isDark, super.key, this.size = 24});

  final bool isDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.text;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isDark ? 1 : 0),
      duration: context.reduceMotion ? Duration.zero : Motion.themeMorph,
      curve: Motion.reveal,
      builder: (context, t, _) => CustomPaint(
        size: Size.square(size),
        painter: _SunMoonPainter(t: t, color: color),
      ),
    );
  }
}

class _SunMoonPainter extends CustomPainter {
  const _SunMoonPainter({required this.t, required this.color});

  /// 0 = sun, 1 = moon.
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    final r = s * (0.22 + 0.16 * t);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(-math.pi / 6 * t + math.pi / 4 * (1 - t))
      ..translate(-center.dx, -center.dy);

    // Rays fade and retract as the moon forms.
    final rays = Paint()
      ..color = color.withValues(alpha: (1 - t).clamp(0, 1))
      ..strokeWidth = s * 0.08
      ..strokeCap = StrokeCap.round;
    if (t < 1) {
      for (var i = 0; i < 8; i++) {
        final a = math.pi / 4 * i;
        final dir = Offset(math.cos(a), math.sin(a));
        final inner = r + s * 0.08;
        final outer = inner + s * 0.12 * (1 - t);
        canvas.drawLine(center + dir * inner, center + dir * outer, rays);
      }
    }

    // Body minus a sliding mask circle → crescent.
    final body = Path()..addOval(Rect.fromCircle(center: center, radius: r));
    final maskCenter = Offset.lerp(
      center + Offset(r * 2.2, -r * 2.2),
      center + Offset(r * 0.55, -r * 0.45),
      t,
    )!;
    final mask = Path()
      ..addOval(Rect.fromCircle(center: maskCenter, radius: r * 0.85));
    canvas
      ..drawPath(
        Path.combine(PathOperation.difference, body, mask),
        Paint()..color = color,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SunMoonPainter old) => old.t != t || old.color != color;
}

/// Header button: flips between explicit Light and Dark from whatever is
/// on screen now (System is chosen in Settings).
class VThemeButton extends ConsumerWidget {
  const VThemeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.colors.isDark;
    return Semantics(
      button: true,
      label: isDark ? 'Switch to light theme' : 'Switch to dark theme',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: AppSizes.minTap,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              Haptics.toggle();
              unawaited(
                ref
                    .read(themeControllerProvider.notifier)
                    .setPref(isDark ? ThemePref.light : ThemePref.dark),
              );
            },
            child: Center(child: SunMoonIcon(isDark: isDark)),
          ),
        ),
      ),
    );
  }
}

/// Settings control: Light / Dark / System, persisted.
class VThemeSelector extends ConsumerWidget {
  const VThemeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pref = ref.watch(themeControllerProvider.select((s) => s.pref));
    return VSegmented<ThemePref>(
      semanticLabel: 'Theme',
      selected: pref,
      onChanged: (p) =>
          unawaited(ref.read(themeControllerProvider.notifier).setPref(p)),
      segments: const [
        VSegment(value: ThemePref.light, label: 'Light', icon: LucideIcons.sun),
        VSegment(value: ThemePref.dark, label: 'Dark', icon: LucideIcons.moon),
        VSegment(
          value: ThemePref.system,
          label: 'System',
          icon: LucideIcons.monitorSmartphone,
        ),
      ],
    );
  }
}
