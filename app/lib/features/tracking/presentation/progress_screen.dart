import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';
import 'package:vytor_ai/features/tracking/presentation/log_weight_sheet.dart';

/// Progress tab: weight trend + history (measured data). Strength and
/// consistency charts join with workout logging (Phase 6).
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weighIns = ref.watch(weighInsProvider);
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final s = context.spacing;

    return VScreen(
      children: [
        Semantics(
          header: true,
          child: Text('Progress', style: context.type.h1),
        ),
        SizedBox(height: s.lg),
        switch (weighIns) {
          AsyncData(:final value) when value.isEmpty => VCard(
            child: VEmptyState(
              icon: LucideIcons.scale,
              title: 'No weigh-ins yet',
              message:
                  'Log your weight to see your trend here. Your calorie '
                  'targets update with it.',
              actionLabel: 'Log weight',
              onAction: () => unawaited(showLogWeightSheet(context)),
            ),
          ),
          AsyncData(:final value) => _WeightContent(
            weighIns: value,
            unit: unit,
          ),
          AsyncError() => VCard(
            child: VErrorState(
              message: 'Could not load your weigh-ins.',
              onRetry: () => ref.invalidate(weighInsProvider),
            ),
          ),
          // Local reads take milliseconds: a static gap, not a shimmer.
          _ => const SizedBox(height: 220),
        },
      ],
    );
  }
}

class _WeightContent extends StatelessWidget {
  const _WeightContent({required this.weighIns, required this.unit});

  final List<WeighIn> weighIns;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final c = context.colors;
    final latest = weighIns.last;
    final first = weighIns.first;
    final change = latest.kg - first.kg;
    final fmt = DateFormat('d MMM yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Latest', style: context.type.caption),
                        Text(
                          Units.formatWeight(latest.kg, unit),
                          style: context.type.metric,
                        ),
                      ],
                    ),
                  ),
                  if (weighIns.length > 1)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Since start', style: context.type.caption),
                        Text(
                          '${change > 0
                              ? '+'
                              : change < 0
                              ? '−'
                              : ''}'
                          '${Units.formatWeight(change.abs(), unit)}',
                          style: context.type.bodyStrong,
                        ),
                      ],
                    ),
                ],
              ),
              SizedBox(height: s.md),
              if (weighIns.length > 1)
                Semantics(
                  label:
                      'Weight chart, ${weighIns.length} weigh-ins from '
                      '${fmt.format(first.date)} to ${fmt.format(latest.date)}',
                  excludeSemantics: true,
                  child: SizedBox(
                    height: 140,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WeightChartPainter(
                        weighIns: weighIns,
                        line: c.primary,
                        grid: c.border,
                      ),
                    ),
                  ),
                )
              else
                Text(
                  'Log a few more weigh-ins to see your trend line.',
                  style: context.type.caption,
                ),
              SizedBox(height: s.sm),
              Text('Measured data', style: context.type.caption),
            ],
          ),
        ),
        SizedBox(height: s.md),
        VButton.secondary(
          label: 'Log weight',
          icon: LucideIcons.plus,
          onPressed: () => unawaited(showLogWeightSheet(context)),
        ),
        SizedBox(height: s.lg),
        Text('History', style: context.type.title),
        SizedBox(height: s.xs),
        for (final w in weighIns.reversed.take(30))
          Padding(
            padding: EdgeInsets.symmetric(vertical: s.xs),
            child: Row(
              children: [
                Expanded(
                  child: Text(fmt.format(w.date), style: context.type.body),
                ),
                Text(
                  Units.formatWeight(w.kg, unit),
                  style: context.type.bodyStrong,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  _WeightChartPainter({
    required this.weighIns,
    required this.line,
    required this.grid,
  });

  final List<WeighIn> weighIns;
  final Color line;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final minKg = weighIns.map((w) => w.kg).reduce(math.min) - 0.5;
    final maxKg = weighIns.map((w) => w.kg).reduce(math.max) + 0.5;
    final t0 = weighIns.first.date.millisecondsSinceEpoch.toDouble();
    final span = math
        .max(1, weighIns.last.date.millisecondsSinceEpoch - t0)
        .toDouble();

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = size.height * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    Offset at(WeighIn w) => Offset(
      (w.date.millisecondsSinceEpoch - t0) / span * size.width,
      size.height - (w.kg - minKg) / (maxKg - minKg) * size.height,
    );

    final path = Path()..moveTo(at(weighIns.first).dx, at(weighIns.first).dy);
    for (final w in weighIns.skip(1)) {
      final p = at(w);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final dot = Paint()..color = line;
    for (final w in weighIns) {
      canvas.drawCircle(at(w), 4, dot);
    }
  }

  @override
  bool shouldRepaint(_WeightChartPainter old) =>
      old.weighIns != weighIns || old.line != line || old.grid != grid;
}
