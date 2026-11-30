// Long interpolated UI strings read better unsplit.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/domain/workout_engine.dart';
import 'package:vytor_ai/features/workout/presentation/widgets/workout_widgets.dart';

/// Workout tab: this week's plan (WK-3/4).
class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key, this.now});

  final DateTime? now;

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  late int _selected = (widget.now ?? DateTime.now()).weekday;

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(currentPlanProvider);
    final active = ref.watch(activeSessionProvider).value;
    final s = context.spacing;

    return VScreen(
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text('Workout', style: context.type.h1),
              ),
            ),
            IconButton(
              tooltip: 'Exercise library',
              icon: const Icon(LucideIcons.libraryBig),
              onPressed: () =>
                  unawaited(context.push<void>(Routes.exerciseLibrary)),
            ),
            IconButton(
              tooltip: 'History and records',
              icon: const Icon(LucideIcons.history),
              onPressed: () =>
                  unawaited(context.push<void>(Routes.workoutHistory)),
            ),
          ],
        ).entrance(context, 0),
        SizedBox(height: s.md),
        if (active != null) ...[
          VCard(
            color: context.colors.primaryContainer,
            onTap: () =>
                unawaited(context.push<void>(Routes.workoutSession(active.id))),
            child: Row(
              children: [
                Icon(LucideIcons.timer, color: context.colors.text),
                SizedBox(width: s.sm),
                Expanded(
                  child: Text(
                    'Workout in progress: ${active.title}',
                    style: context.type.bodyStrong,
                  ),
                ),
                Text('Resume', style: context.type.bodyStrong),
              ],
            ),
          ),
          SizedBox(height: s.md),
        ],
        ...switch (plan) {
          AsyncData(value: final p?) => _planContent(context, p),
          AsyncError() => [
            VCard(
              child: VErrorState(
                message: 'Could not build your plan.',
                onRetry: () => ref.invalidate(currentPlanProvider),
              ),
            ),
          ],
          AsyncData() => [
            const VCard(
              child: VEmptyState(
                icon: LucideIcons.dumbbell,
                title: 'No plan yet',
                message: 'Finish onboarding to get your weekly program.',
              ),
            ),
          ],
          _ => [const SizedBox(height: 300)],
        },
        SizedBox(height: s.xxl),
      ],
    );
  }

  List<Widget> _planContent(BuildContext context, PlanView plan) {
    final s = context.spacing;
    final c = context.colors;
    final day = plan.day(_selected);
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final today = (widget.now ?? DateTime.now()).weekday;

    return [
      VCard(
        gradient: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(plan.template.name, style: context.type.h2),
                ),
                TextButton(
                  onPressed: () => unawaited(_changeProgram(context, plan)),
                  style: TextButton.styleFrom(foregroundColor: c.text),
                  child: const Text('Change'),
                ),
              ],
            ),
            SizedBox(height: s.xxs),
            Text(plan.template.description, style: context.type.body),
            SizedBox(height: s.sm),
            Text(
              'Week ${plan.plan.weekIndex + 1} · '
              '${plan.days.where((d) => d.isTraining).length} sessions',
              style: context.type.caption,
            ),
          ],
        ),
      ).entrance(context, 1),
      SizedBox(height: s.md),
      // Mon–Sun selector.
      Row(
        children: [
          for (final d in plan.days)
            Expanded(
              child: _DayChip(
                day: d,
                selected: d.row.weekday == _selected,
                isToday: d.row.weekday == today,
                onTap: () => setState(() => _selected = d.row.weekday),
              ),
            ),
        ],
      ).entrance(context, 2),
      SizedBox(height: s.md),
      AnimatedSwitcher(
        duration: context.reduceMotion ? Duration.zero : Motion.quick,
        child: KeyedSubtree(
          key: ValueKey(day.row.id),
          child: day.isTraining
              ? _TrainingDayCard(day: day, unit: unit)
              : const _RestDayCard(),
        ),
      ),
      SizedBox(height: s.md),
      VButton.secondary(
        label: 'Rearrange week',
        icon: LucideIcons.arrowUpDown,
        onPressed: () => unawaited(_rearrange(context, plan)),
      ),
      if (plan.plan.notes.isNotEmpty) ...[
        SizedBox(height: s.md),
        VCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Plan notes', style: context.type.bodyStrong),
              for (final n in plan.plan.notes.toSet())
                Padding(
                  padding: EdgeInsets.only(top: s.xxs),
                  child: Text(n, style: context.type.caption),
                ),
            ],
          ),
        ),
      ],
    ];
  }

  Future<void> _changeProgram(BuildContext context, PlanView plan) async {
    final draft = await ref.read(profileRepositoryProvider).loadDraft();
    if (draft == null || !context.mounted) return;
    final split = ref.read(themeControllerProvider).split;
    final ranked = rankTemplates(
      EngineInputs(
        primaryGoal: draft.primaryGoal!,
        secondaryGoal: draft.secondaryGoal,
        experience: draft.experience!,
        daysPerWeek: draft.daysPerWeek,
        sessionMinutes: draft.sessionMinutes,
        equipment: draft.equipment,
        limitations: draft.limitations,
        seed: '',
      ),
      split: split == SplitMode.men ? 'men' : 'women',
    );
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final s = context.spacing;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.fromLTRB(s.md, 0, s.md, s.lg),
            children: [
              Text('Choose a program', style: context.type.h2),
              SizedBox(height: s.xxs),
              Text(
                'Programs that fit ${draft.daysPerWeek} days a week. Your '
                'current week is rebuilt; finished workouts stay in history.',
                style: context.type.caption,
              ),
              SizedBox(height: s.md),
              for (final (i, t) in ranked.indexed)
                Padding(
                  padding: EdgeInsets.only(bottom: s.sm),
                  child: VCard(
                    onTap: () => Navigator.of(context).pop(t.id),
                    color: t.id == plan.template.id
                        ? context.colors.primaryContainer
                        : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.name,
                                style: context.type.bodyStrong,
                              ),
                            ),
                            if (i == 0)
                              Text('Recommended', style: context.type.caption),
                          ],
                        ),
                        SizedBox(height: s.xxs),
                        Text(t.description, style: context.type.caption),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null || picked == plan.template.id) return;
    await ref
        .read(workoutRepositoryProvider)
        .regenerateCurrent(templateId: picked);
    ref.invalidate(currentPlanProvider);
  }

  Future<void> _rearrange(BuildContext context, PlanView plan) async {
    final order = [...plan.days];
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) {
          final s = context.spacing;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(s.md, 0, s.md, s.md),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rearrange your week', style: context.type.h2),
                  SizedBox(height: s.xxs),
                  Text(
                    'Drag sessions to the days that suit you.',
                    style: context.type.caption,
                  ),
                  SizedBox(height: s.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                    ),
                    child: ReorderableListView(
                      shrinkWrap: true,
                      buildDefaultDragHandles: false,
                      onReorderItem: (from, to) => setSheet(() {
                        final item = order.removeAt(from);
                        order.insert(to, item);
                      }),
                      children: [
                        for (final (i, d) in order.indexed)
                          ListTile(
                            key: ValueKey(d.row.id),
                            contentPadding: EdgeInsets.zero,
                            leading: SizedBox(
                              width: 44,
                              child: Text(
                                weekdayShort[i],
                                style: context.type.bodyStrong,
                              ),
                            ),
                            title: Text(
                              d.row.focus,
                              style: context.type.body.copyWith(
                                color: d.isTraining
                                    ? context.colors.text
                                    : context.colors.muted,
                              ),
                            ),
                            trailing: ReorderableDragStartListener(
                              index: i,
                              child: const Padding(
                                padding: EdgeInsets.all(12),
                                child: Icon(LucideIcons.gripVertical),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: s.sm),
                  VButton(
                    label: 'Save',
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (saved != true) return;
    await ref.read(workoutRepositoryProvider).reorderDays([
      for (final d in order) d.row.id,
    ]);
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  final PlanDayView day;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final name = weekdayShort[day.row.weekday - 1];
    final status = day.isDone
        ? 'done'
        : day.isTraining
        ? 'training'
        : 'rest';
    return Semantics(
      button: true,
      selected: selected,
      label: '${weekdayLong[day.row.weekday - 1]}, $status',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () {
          Haptics.toggle();
          onTap();
        },
        child: AnimatedContainer(
          duration: context.reduceMotion ? Duration.zero : Motion.quick,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.primary : c.surface,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            border: Border.all(
              color: isToday && !selected ? c.primary : c.border,
              width: isToday && !selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                name,
                style: context.type.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? c.onPrimary
                      : day.isTraining
                      ? c.text
                      : c.muted,
                ),
              ),
              const SizedBox(height: 6),
              Icon(
                day.isDone
                    ? LucideIcons.circleCheck
                    : day.isTraining
                    ? LucideIcons.dumbbell
                    : LucideIcons.moon,
                size: 16,
                color: selected
                    ? c.onPrimary
                    : (day.isTraining ? c.primary : c.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainingDayCard extends ConsumerWidget {
  const _TrainingDayCard({required this.day, required this.unit});

  final PlanDayView day;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.spacing;
    final c = context.colors;
    final repo = ref.read(workoutRepositoryProvider);
    return VCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(day.row.focus, style: context.type.title)),
              Icon(LucideIcons.clock, size: 16, color: c.muted),
              SizedBox(width: s.xxs),
              Text('~${day.row.estMinutes} min', style: context.type.caption),
            ],
          ),
          SizedBox(height: s.sm),
          for (final we in day.exercises.take(8))
            Padding(
              padding: EdgeInsets.symmetric(vertical: s.xxs),
              child: Row(
                children: [
                  PatternBadge(exerciseById[we.exerciseId]!.pattern, size: 32),
                  SizedBox(width: s.sm),
                  Expanded(
                    child: Text(
                      exerciseById[we.exerciseId]!.name,
                      style: context.type.body,
                    ),
                  ),
                  Text(
                    '${we.sets} × ${repsLabel(we.repsMin, we.repsMax, timed: exerciseById[we.exerciseId]!.isTimed).replaceAll(' reps', '')}',
                    style: context.type.caption,
                  ),
                ],
              ),
            ),
          SizedBox(height: s.md),
          if (day.isDone) ...[
            Row(
              children: [
                Icon(LucideIcons.circleCheck, color: c.success),
                SizedBox(width: s.xs),
                Expanded(
                  child: Text('Completed', style: context.type.bodyStrong),
                ),
                TextButton(
                  onPressed: () =>
                      unawaited(repo.setDayComplete(day.row.id, done: false)),
                  child: const Text('Undo'),
                ),
              ],
            ),
          ] else ...[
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
            SizedBox(height: s.xs),
            Row(
              children: [
                Expanded(
                  child: VButton.ghost(
                    label: 'Details',
                    onPressed: () => unawaited(
                      context.push<void>(Routes.workoutDay(day.row.id)),
                    ),
                  ),
                ),
                Expanded(
                  child: VButton.ghost(
                    label: 'Mark done',
                    onPressed: () =>
                        unawaited(repo.setDayComplete(day.row.id, done: true)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RestDayCard extends StatelessWidget {
  const _RestDayCard();

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final c = context.colors;
    return VCard(
      color: c.surfaceElevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.moon, color: c.primary),
              SizedBox(width: s.xs),
              Text('Rest and recovery', style: context.type.title),
            ],
          ),
          SizedBox(height: s.sm),
          for (final tip in const [
            'An easy 20–30 minute walk helps recovery.',
            'Light stretching or mobility if you feel stiff.',
            'Sleep and protein do the rebuilding.',
          ])
            Padding(
              padding: EdgeInsets.only(bottom: s.xxs),
              child: Text('• $tip', style: context.type.body),
            ),
        ],
      ),
    );
  }
}
