import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';

/// Animated ring that grows from 0 to [value] on first view (900 ms), or
/// renders the final value straight away under reduce motion.
class VProgressRing extends StatelessWidget {
  const VProgressRing({
    required this.value,
    required this.semanticLabel,
    super.key,
    this.size = 160,
    this.stroke = 14,
    this.color,
    this.child,
  });

  /// 0–1. Values above 1 are drawn as a full ring.
  final double value;
  final String semanticLabel;
  final double size;
  final double stroke;
  final Color? color;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final target = value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticLabel,
      value: '${(target * 100).round()}%',
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: target),
            duration: context.reduceMotion ? Duration.zero : Motion.ring,
            curve: Motion.enter,
            builder: (context, v, child) => CustomPaint(
              painter: _RingPainter(
                progress: v,
                stroke: stroke,
                color: color ?? c.primary,
                track: c.track,
              ),
              child: child,
            ),
            child: Center(child: ExcludeSemantics(child: child)),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.stroke,
    required this.color,
    required this.track,
  });

  final double progress;
  final double stroke;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);
    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      base..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
