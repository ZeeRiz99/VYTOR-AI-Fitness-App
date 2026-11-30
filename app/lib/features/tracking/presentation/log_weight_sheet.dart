import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_number_field.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

/// Bottom sheet to log today's weight. Updates the profile weight, so the
/// calorie targets follow.
Future<void> showLogWeightSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  builder: (_) => const _LogWeightSheet(),
);

class _LogWeightSheet extends ConsumerStatefulWidget {
  const _LogWeightSheet();

  @override
  ConsumerState<_LogWeightSheet> createState() => _LogWeightSheetState();
}

class _LogWeightSheetState extends ConsumerState<_LogWeightSheet> {
  double? _value;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final kg = _value == null
        ? null
        : (unit == WeightUnit.kg ? _value : Units.lbToKg(_value!));
    final error = kg == null ? null : OnboardingValidation.weightKg(kg, unit);
    final s = context.spacing;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        s.md,
        0,
        s.md,
        s.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Log today's weight", style: context.type.h2),
          SizedBox(height: s.xs),
          Text(
            'Weigh in the morning, before eating, for the most consistent '
            'trend.',
            style: context.type.caption,
          ),
          SizedBox(height: s.lg),
          VNumberField(
            label: 'Weight',
            suffix: unit.name,
            errorText: error,
            textInputAction: TextInputAction.done,
            onChanged: (v) => setState(() => _value = v),
          ),
          SizedBox(height: s.lg),
          VButton(
            label: 'Save',
            loading: _saving,
            onPressed: kg == null || error != null
                ? null
                : () async {
                    setState(() => _saving = true);
                    await ref.read(trackingRepositoryProvider).logWeight(kg);
                    if (context.mounted) Navigator.of(context).pop();
                  },
          ),
        ],
      ),
    );
  }
}
