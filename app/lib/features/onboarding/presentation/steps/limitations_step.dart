import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_option_tile.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/presentation/screens/onboarding_step_screen.dart';
import 'package:vytor_ai/features/onboarding/presentation/widgets/onboarding_scaffold.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';

/// Step 5 (ONB-6, optional): areas to protect. Only the area is stored,
/// never free-text medical notes.
class LimitationsStep extends ConsumerWidget {
  const LimitationsStep({super.key});

  static const step = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final s = context.spacing;
    final c = context.colors;

    return OnboardingScaffold(
      step: step,
      title: 'Anything to protect?',
      subtitle: 'Optional. We avoid or swap exercises that load these areas.',
      onSkip: () {
        ctrl.update((d) => d.copyWith(limitations: const {}));
        goToNextStep(context, step);
      },
      continueLabel: d.limitations.isEmpty ? 'No limitations' : 'Continue',
      onContinue: () => goToNextStep(context, step),
      children: [
        VOptionGrid(
          children: [
            for (final area in LimitationArea.values)
              VOptionTile(
                title: area.label,
                multi: true,
                selected: d.limitations.contains(area),
                onTap: () {
                  final next = {...d.limitations};
                  if (!next.remove(area)) next.add(area);
                  ctrl.update((d) => d.copyWith(limitations: next));
                },
              ),
          ],
        ),
        SizedBox(height: s.lg),
        VCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.info, color: c.primary),
              SizedBox(width: s.sm),
              Expanded(
                child: Text(
                  'If any exercise causes pain, stop and seek medical '
                  'advice. VYTOR AI does not diagnose or treat injuries.',
                  style: context.type.body,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
