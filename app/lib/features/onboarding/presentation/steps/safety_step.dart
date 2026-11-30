import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Step 7 (ONB-8): safety screen + disclaimer. Any "yes" switches the plan
/// to conservative mode. Only that flag is stored, never the answers.
class SafetyStep extends ConsumerWidget {
  const SafetyStep({super.key});

  static const step = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final s = context.spacing;

    final questions =
        <(String, bool?, OnboardingDraft Function(OnboardingDraft, bool))>[
          (
            'Are you pregnant, or did you give birth in the last 6 months?',
            d.pregnant,
            (d, v) => d.copyWith(pregnant: v),
          ),
          (
            'Do you have a heart condition, high blood pressure, diabetes or '
                'another condition that affects exercise or diet?',
            d.medicalCondition,
            (d, v) => d.copyWith(medicalCondition: v),
          ),
          (
            'Have you ever had an eating disorder?',
            d.eatingDisorderHistory,
            (d, v) => d.copyWith(eatingDisorderHistory: v),
          ),
        ];

    return OnboardingScaffold(
      step: step,
      title: 'A quick safety check',
      subtitle:
          'Your answers stay private on this device. Only the effect on '
          'your plan is saved.',
      continueLabel: 'Create my plan',
      onContinue: OnboardingValidation.safetyStep(d)
          ? () => goToNextStep(context, step)
          : null,
      children: [
        for (final (q, value, apply) in questions) ...[
          _YesNoQuestion(
            question: q,
            value: value,
            onChanged: (v) => ctrl.update((d) => apply(d, v)),
          ),
          SizedBox(height: s.sm),
        ],
        AnimatedSize(
          duration: context.reduceMotion ? Duration.zero : Motion.entrance,
          curve: Motion.enter,
          alignment: Alignment.topCenter,
          child: d.conservativeMode
              ? const Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 12),
                  child: _ReferralCard(),
                )
              : const SizedBox(width: double.infinity),
        ),
        SizedBox(height: s.xs),
        _Disclaimer(
          accepted: d.disclaimerAccepted,
          onChanged: (v) =>
              ctrl.update((d) => d.copyWith(disclaimerAccepted: v)),
        ),
      ],
    );
  }
}

class _YesNoQuestion extends StatelessWidget {
  const _YesNoQuestion({
    required this.question,
    required this.value,
    required this.onChanged,
  });

  final String question;
  final bool? value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question, style: context.type.bodyStrong),
          SizedBox(height: s.sm),
          Semantics(
            label: question,
            child: Wrap(
              spacing: s.xs,
              children: [
                VChip(
                  label: 'No',
                  selected: value == false,
                  onSelected: (_) => onChanged(false),
                ),
                VChip(
                  label: 'Yes',
                  selected: value ?? false,
                  onSelected: (_) => onChanged(true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferralCard extends StatelessWidget {
  const _ReferralCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    return Semantics(
      liveRegion: true,
      child: VCard(
        color: c.primaryContainer,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(LucideIcons.heartHandshake, color: c.text),
            SizedBox(width: s.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Thanks for telling us', style: context.type.bodyStrong),
                  SizedBox(height: s.xxs),
                  Text(
                    'Your plan will stay gentle: maintenance calories with '
                    'no deficit. Please check it with your doctor or a '
                    'registered dietitian before you start.',
                    style: context.type.body,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer({required this.accepted, required this.onChanged});

  final bool accepted;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    return Semantics(
      checked: accepted,
      label:
          'I understand VYTOR AI gives general fitness and nutrition '
          'guidance, not medical advice',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.button),
        onTap: () {
          Haptics.toggle();
          onChanged(!accepted);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTap),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: s.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: context.reduceMotion ? Duration.zero : Motion.quick,
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: accepted ? c.primary : const Color(0x00000000),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: accepted ? c.primary : c.muted,
                      width: 2,
                    ),
                  ),
                  child: accepted
                      ? Icon(LucideIcons.check, size: 16, color: c.onPrimary)
                      : null,
                ),
                SizedBox(width: s.sm),
                Expanded(
                  child: Text(
                    'I understand VYTOR AI gives general fitness and '
                    'nutrition guidance, not medical advice, and that I '
                    'should stop exercising if I feel pain.',
                    style: context.type.body,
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
