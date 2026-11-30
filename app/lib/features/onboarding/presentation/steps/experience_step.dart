import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/constants/app_images.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_reveal.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Step 1 (ONB-2): Men's or Women's Fitness. Sets Split Mode immediately,
/// with the circular reveal spreading from the tapped card.
class ExperienceStep extends ConsumerWidget {
  const ExperienceStep({super.key});

  static const step = 1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final split = ref.watch(themeControllerProvider.select((s) => s.split));
    final s = context.spacing;

    return OnboardingScaffold(
      step: step,
      title: 'Choose your experience',
      subtitle:
          'This sets the look of your app and your starting plan style. '
          'You can switch anytime.',
      onContinue: () {
        ref
            .read(onboardingControllerProvider.notifier)
            .update((d) => d.copyWith(bmrFormula: defaultFormula(split)));
        goToNextStep(context, step);
      },
      children: [
        LayoutBuilder(
          builder: (context, box) {
            // Side by side on phones; capped height on wide screens.
            final cardW = (box.maxWidth - s.sm) / 2;
            final cardH = (cardW * 1.55).clamp(220.0, 360.0);
            return Row(
              children: [
                for (final m in SplitMode.values) ...[
                  if (m != SplitMode.values.first) SizedBox(width: s.sm),
                  Expanded(
                    child: _ExperienceCard(
                      mode: m,
                      selected: m == split,
                      height: cardH,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ExperienceCard extends ConsumerWidget {
  const _ExperienceCard({
    required this.mode,
    required this.selected,
    required this.height,
  });

  final SplitMode mode;
  final bool selected;
  final double height;

  String get _title =>
      mode == SplitMode.men ? "Men's Fitness" : "Women's Fitness";
  String get _palette => mode == SplitMode.men ? 'Carbon Volt' : 'Coral Bloom';

  Future<void> _select(BuildContext context, WidgetRef ref) async {
    if (selected) return;
    Haptics.toggle();
    final controller = ref.read(themeControllerProvider.notifier);
    final host = ThemeRevealHost.maybeOf(context);
    final box = context.findRenderObject() as RenderBox?;
    if (host == null || box == null || !box.hasSize) {
      await controller.setSplit(mode);
      return;
    }
    await host.reveal(
      globalCenter: box.localToGlobal(box.size.center(Offset.zero)),
      reduceMotion: context.reduceMotion,
      change: () => controller.setSplit(mode),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = context.spacing;
    final radius = BorderRadius.circular(AppRadius.card);
    final duration = context.reduceMotion ? Duration.zero : Motion.quick;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '$_title, $_palette theme',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => _select(context, ref),
        child: AnimatedContainer(
          duration: duration,
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? c.primary : c.border,
              width: selected ? 3 : 1,
            ),
            boxShadow: c.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  AppImages.card(mode),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                ),
                DecoratedBox(decoration: BoxDecoration(gradient: c.imageScrim)),
                Positioned(
                  left: s.md,
                  right: s.md,
                  bottom: s.md,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style: context.type.title.copyWith(color: c.onImage),
                      ),
                      Text(
                        _palette,
                        style: context.type.caption.copyWith(color: c.onImage),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: s.sm,
                  right: s.sm,
                  child: AnimatedOpacity(
                    duration: duration,
                    opacity: selected ? 1 : 0,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.check,
                        size: 18,
                        color: c.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
