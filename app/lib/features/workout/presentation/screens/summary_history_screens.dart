// Long interpolated UI strings read better unsplit.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/domain/progression.dart';
import 'package:vytor_ai/features/workout/presentation/screens/active_workout_screen.dart';
import 'package:vytor_ai/features/workout/presentation/widgets/workout_widgets.dart';

String _prValue(PrType type, double v, WeightUnit unit, {bool timed = false}) =>
    switch (type) {
      PrType.maxReps => timed ? '${v.round()} s' : '${v.round()} reps',
      PrType.maxVolume => Units.formatWeight(v, unit),
      PrType.est1rm => '${Units.formatWeight(v, unit)} (estimate)',
      PrType.maxWeight => Units.formatWeight(v, unit),
    };

/// Timed exercises (holds, carries, intervals) record seconds, not reps.
String _prLabel(PrType type, {bool timed = false}) =>
    type == PrType.maxReps && timed ? 'Longest hold' : type.label;

/// Summary (WK-7): duration, exercises, sets, volume, new PRs, rating.
class WorkoutSummaryScreen extends ConsumerStatefulWidget {
  const WorkoutSummaryScreen({required this.sessionId, super.key});

  final String sessionId;

  @override
  ConsumerState<WorkoutSummaryScreen> createState() =>
      _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends ConsumerState<WorkoutSummaryScreen> {
  SessionRating? _rating;

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(sessionViewProvider(widget.sessionId)).value;
    final records = ref.watch(bestRecordsProvider).value ?? const [];
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final s = context.spacing;
    final c = context.colors;
    if (view == null) return const Scaffold(body: SizedBox.shrink());

    final logs = view.logs.where((l) => !l.painFlag).toList();
    final volume = logs.fold<double>(
      0,
      (sum, l) => sum + (l.weightKg ?? 0) * l.reps,
    );
    final newPrs = records
        .where((r) => r.sessionId == widget.sessionId)
        .toList();
    _rating ??= switch (view.session.rating) {
      'easy' => SessionRating.easy,
      'hard' => SessionRating.hard,
      'right' => SessionRating.right,
      _ => null,
    };

    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          FittedBox(child: Text(value, style: context.type.metric)),
          Text(label, style: context.type.caption),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: VScreen(
          children: [
            SizedBox(height: s.lg),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: c.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(LucideIcons.trophy, color: c.onPrimary, size: 34),
              ).entrance(context, 0),
            ),
            SizedBox(height: s.md),
            Center(
              child: Semantics(
                header: true,
                child: Text('Workout complete', style: context.type.h1),
              ),
            ),
            Center(
              child: Text(view.session.title, style: context.type.caption),
            ),
            SizedBox(height: s.lg),
            VCard(
              child: Row(
                children: [
                  stat(
                    formatClock(view.elapsedSeconds(DateTime.now())),
                    'duration',
                  ),
                  stat(
                    '${logs.map((l) => l.exerciseId).toSet().length}',
                    'exercises',
                  ),
                  stat('${logs.length}', 'sets'),
                  stat(
                    volume > 0 ? Units.formatWeight(volume, unit) : '–',
                    'volume',
                  ),
                ],
              ),
            ).entrance(context, 1),
            SizedBox(height: s.md),
            if (newPrs.isNotEmpty)
              VCard(
                gradient: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.medal, color: c.primary),
                        SizedBox(width: s.xs),
                        Text(
                          '${newPrs.length} new personal record${newPrs.length == 1 ? '' : 's'}',
                          style: context.type.title,
                        ),
                      ],
                    ),
                    SizedBox(height: s.xs),
                    for (final r in newPrs)
                      Padding(
                        padding: EdgeInsets.only(top: s.xxs),
                        child: Text(
                          '${exerciseById[r.exerciseId]?.name ?? r.exerciseId}: '
                          '${_prLabel(PrType.values.firstWhere((t) => t.db == r.type), timed: exerciseById[r.exerciseId]?.isTimed ?? false).toLowerCase()} '
                          '${_prValue(PrType.values.firstWhere((t) => t.db == r.type), r.value, unit, timed: exerciseById[r.exerciseId]?.isTimed ?? false)}',
                          style: context.type.body,
                        ),
                      ),
                  ],
                ),
              ).entrance(context, 2),
            SizedBox(height: s.lg),
            Text('How did it feel?', style: context.type.title),
            SizedBox(height: s.xxs),
            Text(
              'Used to adjust next week’s weights and reps.',
              style: context.type.caption,
            ),
            SizedBox(height: s.sm),
            VSegmented<SessionRating?>(
              semanticLabel: 'Difficulty rating',
              segments: const [
                VSegment(value: SessionRating.easy, label: 'Easy'),
                VSegment(value: SessionRating.right, label: 'Just right'),
                VSegment(value: SessionRating.hard, label: 'Hard'),
              ],
              selected: _rating,
              onChanged: (r) {
                setState(() => _rating = r);
                if (r != null) {
                  unawaited(
                    ref
                        .read(workoutRepositoryProvider)
                        .rateSession(widget.sessionId, r),
                  );
                }
              },
            ),
            SizedBox(height: s.xl),
            VButton(label: 'Done', onPressed: () => context.go(Routes.workout)),
          ],
        ),
      ),
    );
  }
}

/// History and personal records (WK-9).
class WorkoutHistoryScreen extends ConsumerWidget {
  const WorkoutHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider).value;
    final records = ref.watch(bestRecordsProvider).value ?? const [];
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final s = context.spacing;
    final fmt = DateFormat('EEE d MMM');

    return Scaffold(
      appBar: AppBar(title: const Text('History and records')),
      body: VScreen(
        children: [
          Text('Personal records', style: context.type.title),
          SizedBox(height: s.xs),
          if (records.isEmpty)
            Text(
              'Records appear after your first logged workouts.',
              style: context.type.caption,
            )
          else
            VCard(
              child: Column(
                children: [
                  for (final r in records.take(20))
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: s.xxs),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  exerciseById[r.exerciseId]?.name ??
                                      r.exerciseId,
                                  style: context.type.bodyStrong,
                                ),
                                Text(
                                  _prLabel(
                                    PrType.values.firstWhere(
                                      (t) => t.db == r.type,
                                    ),
                                    timed:
                                        exerciseById[r.exerciseId]?.isTimed ??
                                        false,
                                  ),
                                  style: context.type.caption,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _prValue(
                              PrType.values.firstWhere((t) => t.db == r.type),
                              r.value,
                              unit,
                              timed:
                                  exerciseById[r.exerciseId]?.isTimed ?? false,
                            ),
                            style: context.type.bodyStrong,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          SizedBox(height: s.lg),
          Text('Sessions', style: context.type.title),
          SizedBox(height: s.xs),
          if (history == null)
            const SizedBox(height: 120)
          else if (history.isEmpty)
            const VCard(
              child: VEmptyState(
                icon: LucideIcons.history,
                title: 'No workouts yet',
                message: 'Finished workouts show up here with time, sets and volume.',
              ),
            )
          else
            for (final w in history)
              Padding(
                padding: EdgeInsets.only(bottom: s.xs),
                child: VCard(
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.circleCheck,
                        color: context.colors.success,
                      ),
                      SizedBox(width: s.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(w.title, style: context.type.bodyStrong),
                            Text(
                              '${fmt.format(w.startedAt)} · '
                              '${formatClock(w.endedAt!.difference(w.startedAt).inSeconds - w.pausedSeconds)} · '
                              '${w.totalSets} sets'
                              '${w.totalVolumeKg > 0 ? ' · ${Units.formatWeight(w.totalVolumeKg, unit)}' : ''}',
                              style: context.type.caption,
                            ),
                          ],
                        ),
                      ),
                      if (w.rating case final r?)
                        Text(switch (r) {
                          'easy' => 'Easy',
                          'hard' => 'Hard',
                          _ => 'Right',
                        }, style: context.type.caption),
                    ],
                  ),
                ),
              ),
          SizedBox(height: s.xl),
        ],
      ),
    );
  }
}
