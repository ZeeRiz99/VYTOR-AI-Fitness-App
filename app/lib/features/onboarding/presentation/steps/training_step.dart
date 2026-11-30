import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/core/widgets/v_option_tile.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/widgets/onboarding_scaffold.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Step 4 (ONB-5): where you train, equipment, days/week, session length.
class TrainingStep extends ConsumerWidget {
  const TrainingStep({super.key});

  static const step = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final s = context.spacing;

    void toggleEquipment(Equipment e, {required bool on}) {
      final next = {...d.equipment};
      if (on) {
        // "No equipment" and real equipment exclude each other.
        if (e == Equipment.none) {
          next.clear();
        } else {
          next.remove(Equipment.none);
        }
        next.add(e);
      } else {
        next.remove(e);
      }
      ctrl.update((d) => d.copyWith(equipment: next));
    }

    return OnboardingScaffold(
      step: step,
      title: 'How do you train?',
      subtitle: 'Workouts only use the equipment you have.',
      onContinue: OnboardingValidation.trainingStep(d)
          ? () => goToNextStep(context, step)
          : null,
      children: [
        VOptionGrid(
          children: [
            for (final env in TrainingEnvironment.values)
              VOptionTile(
                title: env.label,
                icon: env.icon,
                stacked: true,
                selected: d.environment == env,
                onTap: () => ctrl.setEnvironment(env),
              ),
          ],
        ),
        if (d.environment != null) ...[
          const StepSection(
            'Equipment',
            caption: 'Pre-filled from your choice. Adjust as needed.',
          ),
          Wrap(
            spacing: s.xs,
            runSpacing: s.xs,
            children: [
              for (final e in Equipment.values)
                VChip(
                  label: e.label,
                  selected: d.equipment.contains(e),
                  onSelected: (on) => toggleEquipment(e, on: on),
                ),
            ],
          ),
        ],
        const StepSection('Days per week'),
        VSegmented<int>(
          semanticLabel: 'Training days per week',
          segments: [
            for (final n in PlanLimits.daysPerWeek)
              VSegment(value: n, label: '$n'),
          ],
          selected: d.daysPerWeek,
          onChanged: (n) => ctrl.update((d) => d.copyWith(daysPerWeek: n)),
        ),
        const StepSection('Session length'),
        VSegmented<int>(
          semanticLabel: 'Session length in minutes',
          segments: [
            for (final m in PlanLimits.sessionMinutes)
              VSegment(value: m, label: '$m min'),
          ],
          selected: d.sessionMinutes,
          onChanged: (m) => ctrl.update((d) => d.copyWith(sessionMinutes: m)),
        ),
      ],
    );
  }
}
