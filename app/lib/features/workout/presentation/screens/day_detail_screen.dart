import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/presentation/widgets/workout_widgets.dart';

/// Workout detail (WK-5): exercises, sets × reps, rest, duration, swap.
class DayDetailScreen extends ConsumerWidget {
  const DayDetailScreen({required this.dayId, super.key});

  final String dayId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(currentPlanProvider).value;
    final day = plan?.dayById(dayId);
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final s = context.spacing;
    final repo = ref.read(workoutRepositoryProvider);

    if (day == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    return Scaffold(
      appBar: AppBar(title: Text(weekdayLong[day.row.weekday - 1])),
      body: VScreen(
        children: [
          Text(day.row.focus, style: context.type.h1),
          SizedBox(height: s.xxs),
          Text(
            '${day.exercises.length} exercises · about ${day.row.estMinutes} '
            'min including a 5-minute warm-up',
            style: context.type.caption,
          ),
          SizedBox(height: s.lg),
          for (final we in day.exercises) ...[
            VCard(
              onTap: () => unawaited(
                context.push<void>(Routes.exerciseDetail(we.exerciseId)),
              ),
              child: Row(
                children: [
                  PatternBadge(exerciseById[we.exerciseId]!.pattern),
                  SizedBox(width: s.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          exerciseById[we.exerciseId]!.name,
                          style: context.type.bodyStrong,
                        ),
                        Text(
                          prescriptionLine(
                            we,
                            exerciseById[we.exerciseId]!,
                            unit: unit,
                          ),
                          style: context.type.caption,
                        ),
                        if (we.swappedFromExerciseId case final from?)
                          Text(
                            'Swapped from ${exerciseById[from]?.name ?? from}',
                            style: context.type.caption,
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Swap ${exerciseById[we.exerciseId]!.name}',
                    icon: const Icon(LucideIcons.repeat),
                    onPressed: () async {
                      final id = await showAlternativesSheet(
                        context,
                        ref,
                        exerciseById[we.exerciseId]!,
                      );
                      if (id != null) await repo.swapExercise(we.id, id);
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: s.sm),
          ],
          SizedBox(height: s.md),
          if (!day.isDone)
            VButton(
              label: 'Start workout',
              icon: LucideIcons.play,
              onPressed: () async {
                final id = await repo.startSession(
                  dayId: day.row.id,
                  title: day.row.focus,
                );
                if (context.mounted) {
                  unawaited(context.push<void>(Routes.workoutSession(id)));
                }
              },
            ),
        ],
      ),
    );
  }
}
