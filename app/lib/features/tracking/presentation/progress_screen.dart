import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/progress/data/progress_repository.dart';
import 'package:vytor_ai/features/progress/domain/analytics.dart';
import 'package:vytor_ai/features/progress/domain/milestones.dart';
import 'package:vytor_ai/features/progress/presentation/photos_section.dart';
import 'package:vytor_ai/features/progress/presentation/progress_charts.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/tracking/data/tracking_repository.dart';
import 'package:vytor_ai/features/tracking/presentation/log_tape_sheet.dart';
import 'package:vytor_ai/features/tracking/presentation/log_weight_sheet.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';

/// Progress tab: weight trend, measurements, training, strength,
/// adherence and milestones. Measured data only; estimates are labelled.
class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weighIns = ref.watch(weighInsProvider);
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final data = ref.watch(progressDataProvider).value;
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
          AsyncData(:final value) => _WeightCard(weighIns: value, unit: unit),
          AsyncError() => VCard(
            child: VErrorState(
              message: 'Could not load your weigh-ins.',
              onRetry: () => ref.invalidate(weighInsProvider),
            ),
          ),
          // Local reads take milliseconds: a static gap, not a shimmer.
          _ => const SizedBox(height: 220),
        },
        SizedBox(height: s.md),
        const _TapeCard(),
        const PhotosSection(),
        if (data != null) ...[
          _TrainingCard(data: data),
          _StrengthCard(data: data),
          _AdherenceCard(data: data),
          _MilestonesCard(
            facts: ProgressFacts(
              sessions: data.sessions,
              weighIns: weighIns.value ?? const [],
              prCount: data.prCount,
              now: DateTime.now(),
              goalIsLoss: const {'weight_loss', 'fat_loss'}.contains(data.goal),
              goalIsGain: data.goal == 'muscle_building',
            ),
          ),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      VSectionHeader(title, trailing: trailing),
      child,
    ],
  );
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.weighIns, required this.unit});

  final List<WeighIn> weighIns;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final latest = weighIns.last;
    final first = weighIns.first;
    final change = latest.kg - first.kg;
    final fmt = DateFormat('d MMM yyyy');
    double show(double kg) => unit == WeightUnit.kg ? kg : Units.kgToLb(kg);
    final trend = weightTrend(weighIns);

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
                VLineChart(
                  line: [
                    for (final w in trend) (date: w.date, value: show(w.kg)),
                  ],
                  dots: [
                    for (final w in weighIns) (date: w.date, value: show(w.kg)),
                  ],
                  semanticLabel:
                      'Weight chart, ${weighIns.length} weigh-ins from '
                      '${fmt.format(first.date)} to '
                      '${fmt.format(latest.date)}. '
                      'Latest 7-day average '
                      '${Units.formatWeight(trend.last.kg, unit)}',
                )
              else
                Text(
                  'Log a few more weigh-ins to see your trend line.',
                  style: context.type.caption,
                ),
              SizedBox(height: s.sm),
              Text(
                weighIns.length > 1
                    ? 'Line: 7-day average. Dots: each weigh-in. Measured data.'
                    : 'Measured data',
                style: context.type.caption,
              ),
            ],
          ),
        ),
        SizedBox(height: s.md),
        VButton.secondary(
          label: 'Log weight',
          icon: LucideIcons.plus,
          onPressed: () => unawaited(showLogWeightSheet(context)),
        ),
      ],
    );
  }
}

class _TapeCard extends ConsumerWidget {
  const _TapeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(tapeEntriesProvider).value ?? const [];
    final inches =
        (ref.watch(unitsProvider).value?.$2 ?? LengthUnit.cm) ==
        LengthUnit.ftIn;
    String fmt(double cm) => inches
        ? '${(cm / Units.cmPerInch).toStringAsFixed(1)} in'
        : '${cm.toStringAsFixed(1)} cm';
    final s = context.spacing;

    final latest = <Tape, double>{};
    final first = <Tape, double>{};
    for (final e in entries) {
      for (final v in e.values.entries) {
        first.putIfAbsent(v.key, () => v.value);
        latest[v.key] = v.value;
      }
    }

    return _Section(
      title: 'Measurements',
      trailing: TextButton.icon(
        onPressed: () => unawaited(showLogTapeSheet(context)),
        icon: const Icon(LucideIcons.ruler, size: 18),
        label: const Text('Log'),
      ),
      child: VCard(
        child: latest.isEmpty
            ? Text(
                'Waist and hips often show progress before the scale does. '
                'Log them every 2 to 4 weeks.',
                style: context.type.body.copyWith(color: context.colors.muted),
              )
            : Column(
                children: [
                  for (final t in Tape.values)
                    if (latest[t] != null)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: s.xxs),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(t.label, style: context.type.body),
                            ),
                            if (first[t] != null && first[t] != latest[t])
                              Padding(
                                padding: EdgeInsets.only(right: s.sm),
                                child: Text(
                                  '${latest[t]! > first[t]! ? '+' : '−'}'
                                  '${fmt((latest[t]! - first[t]!).abs())}',
                                  style: context.type.caption,
                                ),
                              ),
                            Text(
                              fmt(latest[t]!),
                              style: context.type.bodyStrong,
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

enum _TrainingView { sessions, minutes }

class _TrainingCard extends StatefulWidget {
  const _TrainingCard({required this.data});

  final ProgressData data;

  @override
  State<_TrainingCard> createState() => _TrainingCardState();
}

class _TrainingCardState extends State<_TrainingCard> {
  _TrainingView _view = _TrainingView.sessions;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weeks = weeklyTraining(widget.data.sessions, now: now);
    final streak = weekStreak(widget.data.sessions, now: now);
    final s = context.spacing;
    final total = widget.data.sessions.length;
    final what = _view == _TrainingView.sessions ? 'Workouts' : 'Minutes';
    final values = [
      for (final w in weeks)
        (_view == _TrainingView.sessions ? w.sessions : w.minutes).toDouble(),
    ];
    final labels = [
      for (final w in weeks) DateFormat('d/M').format(w.weekStart),
    ];

    return _Section(
      title: 'Training',
      child: VCard(
        child: total == 0
            ? Text(
                'Finish a workout to see your weekly training here.',
                style: context.type.body.copyWith(color: context.colors.muted),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _Stat(label: 'Workouts', value: '$total'),
                      _Stat(label: 'Week streak', value: '$streak'),
                      _Stat(
                        label: 'This week',
                        value: _view == _TrainingView.sessions
                            ? '${weeks.last.sessions}'
                            : '${weeks.last.minutes} min',
                      ),
                    ],
                  ),
                  SizedBox(height: s.md),
                  VSegmented<_TrainingView>(
                    segments: const [
                      VSegment(
                        value: _TrainingView.sessions,
                        label: 'Workouts',
                      ),
                      VSegment(value: _TrainingView.minutes, label: 'Minutes'),
                    ],
                    selected: _view,
                    onChanged: (v) => setState(() => _view = v),
                  ),
                  SizedBox(height: s.md),
                  VBarChart(
                    values: values,
                    labels: labels,
                    semanticLabel:
                        '$what per week for the last 8 weeks: '
                        '${values.map((v) => v.round()).join(', ')}',
                  ),
                  SizedBox(height: s.xs),
                  Text('Weeks start on Monday', style: context.type.caption),
                ],
              ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.type.caption),
        Text(value, style: context.type.title),
      ],
    ),
  );
}

class _StrengthCard extends StatefulWidget {
  const _StrengthCard({required this.data});

  final ProgressData data;

  @override
  State<_StrengthCard> createState() => _StrengthCardState();
}

class _StrengthCardState extends State<_StrengthCard> {
  String? _exerciseId;

  @override
  Widget build(BuildContext context) {
    final options = chartableExercises(widget.data.sets)
        .where(exerciseById.containsKey)
        .toList();
    if (options.isEmpty) {
      return _Section(
        title: 'Strength',
        child: VCard(
          child: Text(
            'Log a weighted exercise on two different days to see its '
            'strength trend.',
            style: context.type.body.copyWith(color: context.colors.muted),
          ),
        ),
      );
    }
    final id = options.contains(_exerciseId) ? _exerciseId! : options.first;
    final trend = strengthTrend(widget.data.sets, id);
    final s = context.spacing;

    return _Section(
      title: 'Strength',
      child: VCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButton<String>(
              value: id,
              isExpanded: true,
              icon: Icon(LucideIcons.chevronDown, color: context.colors.muted),
              underline: const SizedBox.shrink(),
              items: [
                for (final o in options.take(12))
                  DropdownMenuItem(
                    value: o,
                    child: Text(
                      exerciseById[o]!.name,
                      style: context.type.bodyStrong,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _exerciseId = v),
            ),
            SizedBox(height: s.sm),
            if (trend.length >= 2)
              VLineChart(
                line: [for (final p in trend) (date: p.date, value: p.e1rm)],
                curved: false,
                semanticLabel:
                    'Estimated one-rep max for ${exerciseById[id]!.name}: '
                    '${trend.first.e1rm} kg to ${trend.last.e1rm} kg',
              )
            else
              Text(
                'Needs sets of 1 to 10 reps on two days.',
                style: context.type.caption,
              ),
            SizedBox(height: s.xs),
            Text(
              'Estimated 1-rep max in kg (Epley, from sets of 1 to 10 reps). '
              'An estimate, not a test.',
              style: context.type.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _AdherenceCard extends StatelessWidget {
  const _AdherenceCard({required this.data});

  final ProgressData data;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final since = now.subtract(const Duration(days: 28));
    final workouts = workoutAdherence(
      data.plannedDays.where((d) => d.date.isAfter(since)).toList(),
      now: now,
    );
    final food = nutritionAdherence(data.intakeDays);
    String pct(double? v) => v == null ? '–' : '${(v * 100).round()}%';
    final s = context.spacing;

    return _Section(
      title: 'Consistency (4 weeks)',
      child: VCard(
        child: Column(
          children: [
            _Meter(
              icon: LucideIcons.dumbbell,
              label: 'Planned workouts done',
              value: workouts,
              text: pct(workouts),
              empty: 'No planned workouts yet',
            ),
            SizedBox(height: s.md),
            _Meter(
              icon: LucideIcons.utensils,
              label: 'Logged days within 10% of calories',
              value: food,
              text: pct(food),
              empty: 'Log food to see this',
            ),
          ],
        ),
      ),
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter({
    required this.icon,
    required this.label,
    required this.value,
    required this.text,
    required this.empty,
  });

  final IconData icon;
  final String label;
  final double? value;
  final String text;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: value == null ? '$label: $empty' : '$label: $text',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: c.primary),
              SizedBox(width: context.spacing.xs),
              Expanded(child: Text(label, style: context.type.body)),
              Text(text, style: context.type.bodyStrong),
            ],
          ),
          SizedBox(height: context.spacing.xs),
          if (value == null)
            Text(empty, style: context.type.caption)
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 8,
                color: c.primary,
                backgroundColor: c.track,
              ),
            ),
        ],
      ),
    );
  }
}

class _MilestonesCard extends StatelessWidget {
  const _MilestonesCard({required this.facts});

  final ProgressFacts facts;

  @override
  Widget build(BuildContext context) {
    final list = milestones(facts);
    final done = list.where((m) => m.achieved).length;
    final c = context.colors;
    final s = context.spacing;
    return _Section(
      title: 'Milestones',
      trailing: Text('$done of ${list.length}', style: context.type.caption),
      child: VCard(
        child: Column(
          children: [
            for (final m in list)
              Padding(
                padding: EdgeInsets.symmetric(vertical: s.xs),
                child: Semantics(
                  label:
                      '${m.title}, ${m.achieved ? 'achieved' : 'not yet'}, '
                      '${m.detail}',
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: m.achieved ? c.primary : c.track,
                        ),
                        child: Icon(
                          m.achieved ? LucideIcons.trophy : LucideIcons.lock,
                          size: 18,
                          color: m.achieved ? c.onPrimary : c.muted,
                        ),
                      ),
                      SizedBox(width: s.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.title, style: context.type.bodyStrong),
                            Text(m.detail, style: context.type.caption),
                          ],
                        ),
                      ),
                      if (!m.achieved)
                        SizedBox(
                          width: 48,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: m.progress,
                              minHeight: 6,
                              color: c.primary,
                              backgroundColor: c.track,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
