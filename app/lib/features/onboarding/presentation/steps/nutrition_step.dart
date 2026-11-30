import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/widgets/onboarding_scaffold.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Step 6 (ONB-7): diet type, allergies, intolerances, meals, budget,
/// cooking time, cuisines. Every field has a safe default, so it can be
/// skipped. Allergies and intolerances become hard filters (safety rule 5).
class NutritionStep extends ConsumerWidget {
  const NutritionStep({super.key});

  static const step = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final s = context.spacing;

    Widget chips<T extends DbEnum>(
      List<T> values,
      bool Function(T) isOn,
      void Function(T, {required bool on}) set,
      String Function(T) label,
    ) => Wrap(
      spacing: s.xs,
      runSpacing: s.xs,
      children: [
        for (final v in values)
          VChip(
            label: label(v),
            selected: isOn(v),
            onSelected: (on) => set(v, on: on),
          ),
      ],
    );

    Set<T> toggled<T>(Set<T> set, T v, {required bool on}) =>
        on ? {...set, v} : ({...set}..remove(v));

    return OnboardingScaffold(
      step: step,
      title: 'How do you eat?',
      subtitle:
          'Meals never include anything you mark as an allergy or '
          'intolerance.',
      onSkip: () => goToNextStep(context, step),
      onContinue: () => goToNextStep(context, step),
      children: [
        const StepSection('Diet type', top: false),
        chips<DietType>(
          DietType.values,
          (v) => d.dietType == v,
          (v, {required on}) => ctrl.update((d) => d.copyWith(dietType: v)),
          (v) => v.label,
        ),
        const StepSection('Allergies', caption: 'Strictly excluded.'),
        chips<Allergen>(
          Allergen.values,
          d.allergies.contains,
          (v, {required on}) => ctrl.update(
            (d) => d.copyWith(allergies: toggled(d.allergies, v, on: on)),
          ),
          (v) => v.label,
        ),
        const StepSection('Intolerances', caption: 'Also excluded.'),
        chips<Intolerance>(
          Intolerance.values,
          d.intolerances.contains,
          (v, {required on}) => ctrl.update(
            (d) => d.copyWith(intolerances: toggled(d.intolerances, v, on: on)),
          ),
          (v) => v.label,
        ),
        const StepSection('Meals per day'),
        VSegmented<int>(
          semanticLabel: 'Meals per day',
          segments: [
            for (final n in PlanLimits.mealsPerDay)
              VSegment(value: n, label: '$n'),
          ],
          selected: d.mealsPerDay,
          onChanged: (n) => ctrl.update((d) => d.copyWith(mealsPerDay: n)),
        ),
        const StepSection('Food budget'),
        VSegmented<Budget>(
          semanticLabel: 'Food budget',
          segments: [
            for (final b in Budget.values) VSegment(value: b, label: b.label),
          ],
          selected: d.budget,
          onChanged: (b) => ctrl.update((d) => d.copyWith(budget: b)),
        ),
        const StepSection('Max cooking time'),
        VSegmented<int>(
          semanticLabel: 'Maximum cooking time in minutes',
          segments: [
            for (final m in PlanLimits.cookMinutes)
              VSegment(value: m, label: '$m'),
          ],
          selected: d.maxCookMinutes,
          onChanged: (m) => ctrl.update((d) => d.copyWith(maxCookMinutes: m)),
        ),
        const StepSection(
          'Favourite cuisines',
          caption: 'Optional. Leave empty for a mix.',
        ),
        chips<Cuisine>(
          Cuisine.values,
          d.cuisines.contains,
          (v, {required on}) => ctrl.update(
            (d) => d.copyWith(cuisines: toggled(d.cuisines, v, on: on)),
          ),
          (v) => v.label,
        ),
      ],
    );
  }
}
