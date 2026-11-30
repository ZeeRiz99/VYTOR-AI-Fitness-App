import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/core/widgets/v_option_tile.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/widgets/onboarding_scaffold.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Step 2 (ONB-3): primary goal + optional secondary goal.
class GoalStep extends ConsumerWidget {
  const GoalStep({super.key});

  static const step = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final s = context.spacing;

    return OnboardingScaffold(
      step: step,
      title: "What's your main goal?",
      subtitle: 'Your plan, calories and training split are built around it.',
      onContinue: OnboardingValidation.goalStep(d)
          ? () => goToNextStep(context, step)
          : null,
      children: [
        VOptionGrid(
          children: [
            for (final g in Goal.values)
              VOptionTile(
                title: g.label,
                subtitle: g.blurb,
                icon: g.icon,
                stacked: true,
                selected: d.primaryGoal == g,
                onTap: () => ctrl.update(
                  (d) => d.copyWith(
                    primaryGoal: g,
                    // A goal can't be both primary and secondary.
                    secondaryGoal: d.secondaryGoal == g
                        ? null
                        : d.secondaryGoal,
                  ),
                ),
              ),
          ],
        ),
        const StepSection(
          'Secondary goal',
          caption: 'Optional. Adds extras like mobility or conditioning.',
        ),
        Wrap(
          spacing: s.xs,
          runSpacing: s.xs,
          children: [
            for (final g in Goal.values)
              if (g != d.primaryGoal)
                VChip(
                  label: g.label,
                  selected: d.secondaryGoal == g,
                  onSelected: (on) => ctrl.update(
                    (d) => d.copyWith(secondaryGoal: on ? g : null),
                  ),
                ),
          ],
        ),
      ],
    );
  }
}
