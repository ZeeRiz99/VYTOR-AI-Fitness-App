import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/motion.dart';

/// Hosts the Split Mode circular colour reveal (docs/DESIGN_SYSTEM.md §4).
///
/// How it works: snapshot the current frame (old theme), apply the new
/// theme underneath, then paint the snapshot on top with a growing circular
/// hole centred on the toggle, so the new theme spreads across the screen.
/// Under reduce motion the snapshot simply fades out (150 ms).
class ThemeRevealHost extends StatefulWidget {
  const ThemeRevealHost({required this.child, super.key});

  final Widget child;

  static ThemeRevealHostState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<ThemeRevealHostState>();

  @override
  State<ThemeRevealHost> createState() => ThemeRevealHostState();
}

class ThemeRevealHostState extends State<ThemeRevealHost>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller = AnimationController(vsync: this);

  ui.Image? _snapshot;
  double _snapshotScale = 1;
  Offset _center = Offset.zero;
  bool _reduced = false;

  bool get isRevealing => _snapshot != null;

  /// Runs [change] (which switches the theme) behind a reveal that starts
  /// at [globalCenter]. Falls back to an instant change if a snapshot
  /// can't be taken, so the toggle always works.
  Future<void> reveal({
    required Offset globalCenter,
    required VoidCallback change,
    required bool reduceMotion,
  }) async {
    if (isRevealing) {
      change();
      return;
    }
    final boundary =
        _boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null || !boundary.hasSize) {
      change();
      return;
    }
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final ui.Image image;
    try {
      image = await boundary.toImage(pixelRatio: pixelRatio);
    } on Object {
      // e.g. a frame was mid-layout; skip the effect, never the change.
      change();
      return;
    }
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() {
      _snapshot = image;
      _snapshotScale = pixelRatio;
      _center = boundary.globalToLocal(globalCenter);
      _reduced = reduceMotion;
    });
    change();
    _controller.duration = reduceMotion
        ? Motion.reducedFade
        : Motion.splitReveal;
    try {
      await _controller.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Widget disposed mid-animation; cleanup below still runs.
    }
    // If the host was disposed mid-animation, dispose() already released
    // the snapshot; releasing it again would be a double dispose.
    if (mounted) {
      setState(() => _snapshot = null);
      image.dispose();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _snapshot?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final t = Motion.reveal.transform(_controller.value);
                  if (_reduced) {
                    return Opacity(opacity: 1 - t, child: child);
                  }
                  return ClipPath(
                    clipper: _OutsideCircleClipper(center: _center, t: t),
                    child: child,
                  );
                },
                child: RawImage(
                  image: snapshot,
                  scale: _snapshotScale,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Everything except a circle of radius `t × (distance to farthest corner)`.
class _OutsideCircleClipper extends CustomClipper<Path> {
  const _OutsideCircleClipper({required this.center, required this.t});

  final Offset center;
  final double t;

  @override
  Path getClip(Size size) {
    final corners = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    final maxRadius = corners
        .map((c) => (c - center).distance)
        .reduce(math.max);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: center, radius: maxRadius * t));
  }

  @override
  bool shouldReclip(_OutsideCircleClipper old) =>
      old.t != t || old.center != center;
}
