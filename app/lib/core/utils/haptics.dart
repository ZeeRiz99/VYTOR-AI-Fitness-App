import 'dart:async';

import 'package:flutter/services.dart';

/// Haptic vocabulary (docs/DESIGN_SYSTEM.md §4). Haptics stay on under
/// reduce motion, because they aren't visual motion. Fire-and-forget: no
/// caller needs to wait for a vibration.
abstract final class Haptics {
  /// Toggles (Split, theme, chips, tabs).
  static void toggle() => unawaited(HapticFeedback.selectionClick());

  /// A completed set.
  static void setDone() => unawaited(HapticFeedback.lightImpact());

  /// A finished workout.
  static void finish() => unawaited(HapticFeedback.heavyImpact());
}
