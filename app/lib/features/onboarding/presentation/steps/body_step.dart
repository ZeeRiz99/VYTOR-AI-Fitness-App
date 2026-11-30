import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_number_field.dart';
import 'package:vytor_ai/core/widgets/v_option_tile.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/widgets/onboarding_scaffold.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Step 3 (ONB-4): age, height, weight, target, activity, experience, units.
/// Values are stored metric; the fields show the chosen units.
class BodyStep extends ConsumerStatefulWidget {
  const BodyStep({super.key});

  static const step = 3;

  @override
  ConsumerState<BodyStep> createState() => _BodyStepState();
}

class _BodyStepState extends ConsumerState<BodyStep> {
  /// Errors for empty required fields appear after the first Continue tap.
  bool _showErrors = false;

  // Partial ft/in input, combined into cm when the feet value is present.
  int? _feet;
  double? _inches;

  @override
  void initState() {
    super.initState();
    final cm = ref.read(onboardingControllerProvider).heightCm;
    if (cm != null) {
      final (ft, inch) = Units.cmToFtIn(cm);
      _feet = ft;
      _inches = inch.toDouble();
    }
  }

  String? _err(String? message, {required bool hasValue}) =>
      (hasValue || _showErrors) ? message : null;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final s = context.spacing;
    final wu = d.weightUnit;
    final lu = d.lengthUnit;

    double? toKg(double? v) =>
        v == null ? null : (wu == WeightUnit.kg ? v : Units.lbToKg(v));
    double? fromKg(double? kg) =>
        kg == null ? null : (wu == WeightUnit.kg ? kg : Units.kgToLb(kg));

    void setFtIn({int? feet, double? inches}) {
      _feet = feet;
      _inches = inches;
      ctrl.update(
        (d) => d.copyWith(
          heightCm: feet == null ? null : Units.ftInToCm(feet, inches ?? 0),
        ),
      );
    }

    final heightError = _err(
      OnboardingValidation.heightCm(d.heightCm, lu),
      hasValue: d.heightCm != null,
    );

    return OnboardingScaffold(
      step: BodyStep.step,
      title: 'About you',
      subtitle: 'Used to estimate your calories and set safe targets.',
      onContinue: () {
        if (OnboardingValidation.bodyStep(d)) {
          goToNextStep(context, BodyStep.step);
        } else {
          setState(() => _showErrors = true);
        }
      },
      children: [
        Row(
          children: [
            Expanded(
              child: VSegmented<WeightUnit>(
                semanticLabel: 'Weight unit',
                segments: const [
                  VSegment(value: WeightUnit.kg, label: 'kg'),
                  VSegment(value: WeightUnit.lb, label: 'lb'),
                ],
                selected: wu,
                onChanged: (u) => ctrl.update((d) => d.copyWith(weightUnit: u)),
              ),
            ),
            SizedBox(width: s.sm),
            Expanded(
              child: VSegmented<LengthUnit>(
                semanticLabel: 'Height unit',
                segments: const [
                  VSegment(value: LengthUnit.cm, label: 'cm'),
                  VSegment(value: LengthUnit.ftIn, label: 'ft/in'),
                ],
                selected: lu,
                onChanged: (u) {
                  if (u == LengthUnit.ftIn && d.heightCm != null) {
                    final (ft, inch) = Units.cmToFtIn(d.heightCm!);
                    _feet = ft;
                    _inches = inch.toDouble();
                  }
                  ctrl.update((d) => d.copyWith(lengthUnit: u));
                },
              ),
            ),
          ],
        ),
        SizedBox(height: s.lg),
        VNumberField(
          label: 'Age',
          suffix: 'years',
          decimals: false,
          initial: d.age,
          errorText: _err(
            OnboardingValidation.age(d.age),
            hasValue: d.age != null,
          ),
          onChanged: (v) => ctrl.update((d) => d.copyWith(age: v?.round())),
        ),
        SizedBox(height: s.md),
        if (lu == LengthUnit.cm)
          VNumberField(
            key: const ValueKey('height-cm'),
            label: 'Height',
            suffix: 'cm',
            initial: d.heightCm,
            errorText: heightError,
            onChanged: (v) => ctrl.update((d) => d.copyWith(heightCm: v)),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: VNumberField(
                  key: const ValueKey('height-ft'),
                  label: 'Height',
                  suffix: 'ft',
                  decimals: false,
                  initial: _feet,
                  errorText: heightError,
                  onChanged: (v) => setFtIn(feet: v?.round(), inches: _inches),
                ),
              ),
              SizedBox(width: s.sm),
              Expanded(
                child: VNumberField(
                  key: const ValueKey('height-in'),
                  label: 'Inches',
                  suffix: 'in',
                  initial: _inches,
                  onChanged: (v) => setFtIn(feet: _feet, inches: v),
                ),
              ),
            ],
          ),
        SizedBox(height: s.md),
        VNumberField(
          key: ValueKey('weight-${wu.name}'),
          label: 'Current weight',
          suffix: wu.name,
          initial: fromKg(d.weightKg),
          errorText: _err(
            OnboardingValidation.weightKg(d.weightKg, wu),
            hasValue: d.weightKg != null,
          ),
          onChanged: (v) => ctrl.update((d) => d.copyWith(weightKg: toKg(v))),
        ),
        SizedBox(height: s.md),
        VNumberField(
          key: ValueKey('target-${wu.name}'),
          label: 'Target weight (optional)',
          suffix: wu.name,
          initial: fromKg(d.targetWeightKg),
          errorText: OnboardingValidation.targetWeightKg(
            d.targetWeightKg,
            heightCm: d.heightCm,
            unit: wu,
          ),
          textInputAction: TextInputAction.done,
          onChanged: (v) =>
              ctrl.update((d) => d.copyWith(targetWeightKg: toKg(v))),
        ),
        const StepSection(
          'Calorie formula',
          caption: 'Only used to estimate your calorie needs.',
        ),
        VSegmented<BmrFormula>(
          semanticLabel: 'Calorie formula',
          segments: [
            for (final f in BmrFormula.values)
              VSegment(value: f, label: f.label),
          ],
          selected: d.bmrFormula ?? BmrFormula.male,
          onChanged: (f) => ctrl.update((d) => d.copyWith(bmrFormula: f)),
        ),
        StepSection(
          'Activity level',
          caption: _showErrors && d.activity == null
              ? 'Choose your activity level'
              : 'Outside of planned workouts.',
        ),
        for (final a in ActivityLevel.values) ...[
          VOptionTile(
            title: a.label,
            subtitle: a.blurb,
            selected: d.activity == a,
            onTap: () => ctrl.update((d) => d.copyWith(activity: a)),
          ),
          SizedBox(height: s.xs),
        ],
        StepSection(
          'Training experience',
          caption: _showErrors && d.experience == null
              ? 'Choose your experience'
              : null,
        ),
        for (final e in Experience.values) ...[
          VOptionTile(
            title: e.label,
            subtitle: e.blurb,
            selected: d.experience == e,
            onTap: () => ctrl.update((d) => d.copyWith(experience: e)),
          ),
          SizedBox(height: s.xs),
        ],
      ],
    );
  }
}
