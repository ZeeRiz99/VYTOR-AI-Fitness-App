import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_number_field.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';

/// Bottom sheet to log today's tape measurements. Every field is optional;
/// inches when the user's length unit is feet/inches.
Future<void> showLogTapeSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  builder: (_) => const _LogTapeSheet(),
);

class _LogTapeSheet extends ConsumerStatefulWidget {
  const _LogTapeSheet();

  @override
  ConsumerState<_LogTapeSheet> createState() => _LogTapeSheetState();
}

class _LogTapeSheetState extends ConsumerState<_LogTapeSheet> {
  final _values = <Tape, double>{};
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final inches =
        (ref.watch(unitsProvider).value?.$2 ?? LengthUnit.cm) ==
        LengthUnit.ftIn;
    double toCm(double v) => inches ? v * Units.cmPerInch : v;
    String? errorFor(Tape t) {
      final v = _values[t];
      if (v == null) return null;
      final (lo, hi) = t.range;
      final cm = toCm(v);
      if (cm >= lo && cm <= hi) return null;
      return inches
          ? 'Between ${(lo / Units.cmPerInch).round()} and '
                '${(hi / Units.cmPerInch).round()} in'
          : 'Between ${lo.round()} and ${hi.round()} cm';
    }

    final hasError = Tape.values.any((t) => errorFor(t) != null);
    final s = context.spacing;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        s.md,
        0,
        s.md,
        s.md + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Log today's measurements", style: context.type.h2),
            SizedBox(height: s.xs),
            Text(
              'Fill in any you measured. Measure at the same spot, relaxed, '
              'tape snug but not tight.',
              style: context.type.caption,
            ),
            SizedBox(height: s.md),
            for (final t in Tape.values) ...[
              VNumberField(
                label: t.label,
                suffix: inches ? 'in' : 'cm',
                errorText: errorFor(t),
                textInputAction: t == Tape.values.last
                    ? TextInputAction.done
                    : TextInputAction.next,
                onChanged: (v) => setState(() {
                  if (v == null) {
                    _values.remove(t);
                  } else {
                    _values[t] = v;
                  }
                }),
              ),
              SizedBox(height: s.sm),
            ],
            SizedBox(height: s.sm),
            VButton(
              label: 'Save',
              loading: _saving,
              onPressed: _values.isEmpty || hasError
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      await ref.read(trackingRepositoryProvider).logTape({
                        for (final e in _values.entries)
                          e.key: double.parse(toCm(e.value).toStringAsFixed(1)),
                      });
                      if (context.mounted) Navigator.of(context).pop();
                    },
            ),
          ],
        ),
      ),
    );
  }
}
