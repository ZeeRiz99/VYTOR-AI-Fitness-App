import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';

/// Full-bleed photo card with a bottom scrim and content laid over it.
/// Cross-fades when [image] changes (e.g. on a Split Mode switch).
class VPhotoHero extends StatelessWidget {
  const VPhotoHero({
    required this.image,
    required this.child,
    super.key,
    this.height = 400,
    this.focus = Alignment.center,
  });

  /// Asset path of the photo (decorative; [child] carries the meaning).
  final String image;
  final Widget child;
  final double height;

  /// Focal point kept in view by the cover crop.
  final Alignment focus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        color: c.surface,
        boxShadow: c.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: context.reduceMotion ? Duration.zero : Motion.entrance,
            // The default layout loosens constraints, which letterboxes the
            // photo. Expand both the outgoing and incoming image instead.
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            // No cacheWidth: the files are already small (960 px), and the
            // same cache key lets AppImages.precacheHeroes actually help.
            child: Image.asset(
              image,
              key: ValueKey(image),
              fit: BoxFit.cover,
              alignment: focus,
              excludeFromSemantics: true,
              gaplessPlayback: true,
            ),
          ),
          DecoratedBox(decoration: BoxDecoration(gradient: c.imageScrim)),
          Padding(
            padding: EdgeInsets.all(context.spacing.lg),
            child: Align(alignment: Alignment.bottomLeft, child: child),
          ),
        ],
      ),
    );
  }
}
