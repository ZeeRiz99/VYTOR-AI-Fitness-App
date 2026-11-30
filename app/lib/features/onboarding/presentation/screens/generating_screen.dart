import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/nutrition/domain/energy_targets.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_validation.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';

/// Step 8 (ONB-9): builds the plan in real steps (targets → split → meals →
/// safety checks + save). Each step does its actual work; the short pause
/// between steps only paces the reveal so people can read it.
class GeneratingScreen extends ConsumerStatefulWidget {
  const GeneratingScreen({super.key});

  static const stepLabels = [
    'Calculating your daily targets',
    'Choosing your training split',
    'Balancing your meals',
    'Running safety checks',
  ];

  @override
  ConsumerState<GeneratingScreen> createState() => _GeneratingScreenState();
}

class _GeneratingScreenState extends ConsumerState<GeneratingScreen> {
  final _results = List<String?>.filled(
    GeneratingScreen.stepLabels.length,
    null,
  );
  int _active = 0;
  Object? _error;
  @override
  void initState() {
    super.initState();
    // After the first frame: _run calls setState and reads MediaQuery.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
  }

  Future<void> _run() async {
    final pace = context.reduceMotion
        ? const Duration(milliseconds: 120)
        : const Duration(milliseconds: 650);
    setState(() {
      _error = null;
      _active = 0;
      _results.fillRange(0, _results.length, null);
    });

    final d = ref.read(onboardingControllerProvider);
    if (!OnboardingValidation.complete(d)) {
      // Deep link or lost state: start the questions again.
      context.go(Routes.onboardingStep(1));
      return;
    }
    final n = NumberFormat.decimalPattern();

    try {
      // 1. Targets.
      final plan = buildPlanPreview(d);
      final t = plan.targets;
      await _complete(
        0,
        '≈ ${n.format(t.calories)} kcal · ${t.proteinG} g protein · '
        '${(t.waterMl / 1000).toStringAsFixed(1)} L water',
        pace,
      );

      // 2. Training split.
      await _complete(1, plan.split.title, pace);

      // 3. Meals.
      final perMeal = (t.calories / d.mealsPerDay / 10).round() * 10;
      await _complete(
        2,
        '${d.mealsPerDay} meals of about ${n.format(perMeal)} kcal',
        pace,
      );

      // 4. Safety checks, then save.
      final checks = safetyChecks(t, weightKg: d.weightKg!);
      final failed = checks.where((c) => !c.passed).toList();
      if (failed.isNotEmpty) {
        throw StateError('Safety check failed: ${failed.first.label}');
      }
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(
            d,
            deficitPct: d.primaryGoal!.isLoss ? t.deficitPct.round() : null,
          );
      // Build (or, after "Edit plan", rebuild) this week's workouts.
      await ref.read(workoutRepositoryProvider).regenerateCurrent();
      await ref.read(nutritionRepositoryProvider).regenerateCurrent();
      await _complete(
        3,
        '${checks.length} of ${checks.length} checks passed',
        pace,
      );

      if (mounted) context.go(Routes.summary);
    } on Object catch (e, s) {
      developer.log('Plan generation failed', error: e, stackTrace: s);
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _complete(int i, String result, Duration pace) async {
    await Future<void>.delayed(pace);
    if (!mounted) return;
    setState(() {
      _results[i] = result;
      _active = i + 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final gutter = s.gutter(MediaQuery.sizeOf(context).width);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: gutter),
              child: _error != null
                  ? VErrorState(
                      message:
                          'We could not save your plan. Your answers are '
                          'still here, so you can try again.',
                      onRetry: () => unawaited(_run()),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Building your plan',
                            style: context.type.h1,
                          ),
                        ),
                        SizedBox(height: s.xs),
                        Text(
                          'Every number is an estimate, based on your '
                          'answers.',
                          style: context.type.body.copyWith(
                            color: context.colors.muted,
                          ),
                        ),
                        SizedBox(height: s.xl),
                        for (var i = 0; i < _results.length; i++)
                          _StepRow(
                            label: GeneratingScreen.stepLabels[i],
                            result: _results[i],
                            state: i < _active
                                ? _RowState.done
                                : i == _active
                                ? _RowState.active
                                : _RowState.pending,
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _RowState { pending, active, done }

class _StepRow extends StatelessWidget {
  const _StepRow({required this.label, required this.state, this.result});

  final String label;
  final String? result;
  final _RowState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    final reduce = context.reduceMotion;

    final indicator = switch (state) {
      _RowState.done => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
        child: Icon(LucideIcons.check, size: 16, color: c.onPrimary),
      ),
      _RowState.active => SizedBox(
        width: 28,
        height: 28,
        child: reduce
            ? Icon(LucideIcons.loader, color: c.primary)
            : CircularProgressIndicator(strokeWidth: 3, color: c.primary),
      ),
      _RowState.pending => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c.muted, width: 2),
        ),
      ),
    };

    return Semantics(
      liveRegion: state == _RowState.done,
      label:
          '$label, ${switch (state) {
            _RowState.done => 'done. ${result ?? ''}',
            _RowState.active => 'in progress',
            _RowState.pending => 'waiting',
          }}',
      excludeSemantics: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: s.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSwitcher(
              duration: reduce ? Duration.zero : Motion.quick,
              child: KeyedSubtree(key: ValueKey(state), child: indicator),
            ),
            SizedBox(width: s.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: context.type.bodyStrong.copyWith(
                      color: state == _RowState.pending ? c.muted : c.text,
                    ),
                  ),
                  AnimatedSize(
                    duration: reduce ? Duration.zero : Motion.quick,
                    alignment: Alignment.topLeft,
                    child: result == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: EdgeInsets.only(top: s.xxs),
                            child: Text(result!, style: context.type.caption),
                          ),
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
