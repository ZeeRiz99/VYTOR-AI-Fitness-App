// Long interpolated UI strings read better unsplit.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_progress_ring.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/domain/workout_models.dart';
import 'package:vytor_ai/features/workout/presentation/widgets/workout_widgets.dart';

String formatClock(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}

/// Active workout (WK-6, WK-10). Everything that matters is in Drift, so the
/// session survives the app being killed and resumes where it stopped.
class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({required this.sessionId, super.key});

  final String sessionId;

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  Timer? _tick;
  Timer? _restTimer;
  int _restLeft = 0;
  int _restTotal = 0;

  /// Inputs for the current exercise (display units).
  String? _inputsFor;
  double _weight = 0;
  double _reps = 10;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }

  WorkoutRepository get _repo => ref.read(workoutRepositoryProvider);

  void _startRest(int seconds) {
    _restTimer?.cancel();
    setState(() {
      _restLeft = seconds;
      _restTotal = seconds;
    });
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _restLeft--);
      if (_restLeft <= 0) {
        t.cancel();
        Haptics.setDone();
      }
    });
  }

  void _skipRest() {
    _restTimer?.cancel();
    setState(() => _restLeft = 0);
  }

  /// Prefill from the last logged set, else the plan target.
  void _prefill(
    WorkoutExerciseRow we,
    Exercise e,
    List<SetLogRow> logs,
    WeightUnit unit,
  ) {
    if (_inputsFor == we.id) return;
    _inputsFor = we.id;
    final last = logs.where((l) => !l.painFlag).lastOrNull;
    final kg = last?.weightKg ?? we.targetWeightKg ?? 0;
    _weight = unit == WeightUnit.kg ? kg : Units.kgToLb(kg).roundToDouble();
    _reps = (last?.reps ?? (e.isTimed ? we.repsMin : we.repsMax)).toDouble();
  }

  Future<void> _completeSet(
    SessionView v,
    WorkoutExerciseRow we,
    Exercise e,
    WeightUnit unit,
  ) async {
    final done = v.logsFor(we.id).where((l) => !l.painFlag).length;
    final kg = e.isBodyweight || e.isTimed
        ? null
        : (unit == WeightUnit.kg ? _weight : Units.lbToKg(_weight));
    Haptics.setDone();
    await _repo.logSet(
      sessionId: widget.sessionId,
      exerciseId: e.id,
      workoutExerciseId: we.id,
      setIndex: done,
      reps: _reps.round(),
      weightKg: kg == null || kg <= 0
          ? null
          : double.parse(kg.toStringAsFixed(2)),
    );
    final exercises = v.day?.exercises ?? const [];
    final index = v.session.currentIndex;
    if (done + 1 >= we.sets && index + 1 < exercises.length) {
      await _repo.setCurrentIndex(widget.sessionId, index + 1);
    }
    if (done + 1 < we.sets || index + 1 < exercises.length) {
      _startRest(we.restS);
    }
  }

  Future<void> _pain(SessionView v, WorkoutExerciseRow we, Exercise e) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(LucideIcons.circleAlert, color: context.colors.error),
        title: const Text('Stop this exercise'),
        content: const Text(
          'Stop this exercise and seek medical advice if pain persists. '
          'VYTOR AI cannot diagnose pain. You can try an alternative that '
          'avoids the area, or skip it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('skip'),
            child: const Text('Skip exercise'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('swap'),
            child: const Text('Try alternative'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    // Recorded so overload never increases this exercise next week.
    await _repo.logSet(
      sessionId: widget.sessionId,
      exerciseId: e.id,
      workoutExerciseId: we.id,
      setIndex: v.logsFor(we.id).length,
      reps: 0,
      pain: true,
    );
    _skipRest();
    if (choice == 'swap' && mounted) {
      final id = await showAlternativesSheet(
        context,
        ref,
        e,
        title: 'Try an alternative',
        limitationFriendlyFirst: true,
      );
      if (id != null) {
        await _repo.swapExercise(we.id, id);
        _inputsFor = null;
        return;
      }
    }
    final count = v.day?.exercises.length ?? 0;
    if (v.session.currentIndex + 1 < count) {
      await _repo.setCurrentIndex(widget.sessionId, v.session.currentIndex + 1);
    }
  }

  Future<void> _finish(SessionView v) async {
    final logged = v.logs.where((l) => !l.painFlag).length;
    if (logged == 0) {
      await _confirmDiscard();
      return;
    }
    await _repo.finishSession(widget.sessionId);
    if (mounted) {
      context.pushReplacement(Routes.workoutSummary(widget.sessionId));
    }
  }

  Future<void> _confirmDiscard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard this workout?'),
        content: const Text('Nothing has been logged yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep going'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _repo.discardSession(widget.sessionId);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(sessionViewProvider(widget.sessionId));
    final unit = ref.watch(unitsProvider).value?.$1 ?? WeightUnit.kg;
    final view = async.value;
    final s = context.spacing;
    final c = context.colors;

    if (view == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final exercises = view.day?.exercises ?? const <WorkoutExerciseRow>[];
    if (exercises.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            'This workout has no exercises.',
            style: context.type.body,
          ),
        ),
      );
    }
    final index = view.session.currentIndex.clamp(0, exercises.length - 1);
    final we = exercises[index];
    final e = exerciseById[we.exerciseId]!;
    final logs = view.logsFor(we.id);
    final done = logs.where((l) => !l.painFlag).length;
    final stopped = logs.any((l) => l.painFlag);
    _prefill(we, e, logs, unit);
    final allDone = exercises.every((x) {
      final l = view.logsFor(x.id);
      return l.any((y) => y.painFlag) ||
          l.where((y) => !y.painFlag).length >= x.sets;
    });
    final next = index + 1 < exercises.length
        ? exerciseById[exercises[index + 1].exerciseId]
        : null;
    final elapsed = view.elapsedSeconds(DateTime.now());

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Minimise',
            icon: const Icon(LucideIcons.chevronDown),
            onPressed: () => context.pop(),
          ),
          title: Text(view.session.title),
          actions: [
            IconButton(
              tooltip: view.isPaused ? 'Resume' : 'Pause',
              icon: Icon(view.isPaused ? LucideIcons.play : LucideIcons.pause),
              onPressed: () => unawaited(
                view.isPaused
                    ? _repo.resume(widget.sessionId)
                    : _repo.pause(widget.sessionId),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: s.md, vertical: s.sm),
                children: [
                  Center(
                    child: Semantics(
                      label:
                          'Workout time ${formatClock(elapsed)}${view.isPaused ? ', paused' : ''}',
                      excludeSemantics: true,
                      child: Text(
                        formatClock(elapsed),
                        style: context.type.metric.copyWith(
                          fontSize: 56,
                          color: view.isPaused ? c.muted : c.text,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      view.isPaused
                          ? 'Paused'
                          : 'Exercise ${index + 1} of ${exercises.length}',
                      style: context.type.caption,
                    ),
                  ),
                  SizedBox(height: s.md),
                  if (_restLeft > 0) ...[
                    VCard(
                      color: c.primaryContainer,
                      child: Row(
                        children: [
                          VProgressRing(
                            value:
                                _restLeft / (_restTotal == 0 ? 1 : _restTotal),
                            size: 64,
                            stroke: 7,
                            semanticLabel: 'Rest $_restLeft seconds left',
                            child: Text(
                              '$_restLeft',
                              style: context.type.title,
                            ),
                          ),
                          SizedBox(width: s.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Rest', style: context.type.title),
                                if (next != null && done >= we.sets)
                                  Text(
                                    'Next: ${next.name}',
                                    style: context.type.caption,
                                  ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _skipRest,
                            child: const Text('Skip'),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: s.md),
                  ],
                  VCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            PatternBadge(e.pattern, size: 52),
                            SizedBox(width: s.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(e.name, style: context.type.h2),
                                  Text(
                                    stopped
                                        ? 'Stopped (pain reported)'
                                        : 'Set ${(done + 1).clamp(1, we.sets)} of ${we.sets} · '
                                              '${repsLabel(we.repsMin, we.repsMax, timed: e.isTimed)}',
                                    style: context.type.caption,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'How to do ${e.name}',
                              icon: const Icon(LucideIcons.info),
                              onPressed: () => unawaited(
                                context.push<void>(Routes.exerciseDetail(e.id)),
                              ),
                            ),
                          ],
                        ),
                        if (logs.isNotEmpty) ...[
                          SizedBox(height: s.sm),
                          Wrap(
                            spacing: s.xs,
                            runSpacing: s.xs,
                            children: [
                              for (final l in logs)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: s.sm,
                                    vertical: s.xxs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: l.painFlag
                                        ? c.error.withValues(alpha: 0.12)
                                        : c.primaryContainer,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.chip,
                                    ),
                                  ),
                                  child: Text(
                                    l.painFlag
                                        ? 'Pain'
                                        : l.weightKg == null
                                        ? '${l.reps}${e.isTimed ? ' s' : ''}'
                                        : '${l.reps} × ${Units.formatWeight(l.weightKg!, unit)}',
                                    style: context.type.caption.copyWith(
                                      color: c.text,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (!stopped && done < we.sets) ...[
                          SizedBox(height: s.md),
                          Row(
                            children: [
                              if (!e.isBodyweight && !e.isTimed) ...[
                                Expanded(
                                  child: ValueStepper(
                                    label: 'Weight',
                                    value: _weight,
                                    step: unit == WeightUnit.kg ? 2.5 : 5,
                                    decimals: unit == WeightUnit.kg ? 1 : 0,
                                    suffix: unit.name,
                                    onChanged: (v) =>
                                        setState(() => _weight = v),
                                  ),
                                ),
                                SizedBox(width: s.sm),
                              ],
                              Expanded(
                                child: ValueStepper(
                                  label: e.isTimed ? 'Seconds' : 'Reps',
                                  value: _reps,
                                  step: e.isTimed ? 5 : 1,
                                  min: 1,
                                  onChanged: (v) => setState(() => _reps = v),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: s.md),
                          VButton(
                            label: 'Complete set',
                            icon: LucideIcons.check,
                            onPressed: view.isPaused
                                ? null
                                : () => unawaited(
                                    _completeSet(view, we, e, unit),
                                  ),
                          ),
                          SizedBox(height: s.xs),
                          VButton.ghost(
                            label: 'Report pain',
                            icon: LucideIcons.circleAlert,
                            onPressed: () => unawaited(_pain(view, we, e)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: s.md),
                  Row(
                    children: [
                      Expanded(
                        child: VButton.secondary(
                          label: 'Previous',
                          icon: LucideIcons.chevronLeft,
                          onPressed: index == 0
                              ? null
                              : () {
                                  _skipRest();
                                  unawaited(
                                    _repo.setCurrentIndex(
                                      widget.sessionId,
                                      index - 1,
                                    ),
                                  );
                                },
                        ),
                      ),
                      SizedBox(width: s.sm),
                      Expanded(
                        child: VButton.secondary(
                          label: 'Next',
                          icon: LucideIcons.chevronRight,
                          onPressed: next == null
                              ? null
                              : () {
                                  _skipRest();
                                  unawaited(
                                    _repo.setCurrentIndex(
                                      widget.sessionId,
                                      index + 1,
                                    ),
                                  );
                                },
                        ),
                      ),
                    ],
                  ),
                  if (next != null) ...[
                    SizedBox(height: s.xs),
                    Center(
                      child: Text(
                        'Up next: ${next.name}',
                        style: context.type.caption,
                      ),
                    ),
                  ],
                  SizedBox(height: s.lg),
                  VButton(
                    label: allDone ? 'Finish workout' : 'Finish early',
                    icon: LucideIcons.flag,
                    onPressed: () => unawaited(_finish(view)),
                  ),
                  SizedBox(height: s.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
