import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/onboarding/domain/onboarding_draft.dart';

/// Plan summary after generation (ONB-9). "Go to Home" ends onboarding.
class PlanSummaryScreen extends ConsumerWidget {
  const PlanSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(planPreviewProvider);
    final d = ref.watch(onboardingControllerProvider);
    final s = context.spacing;
    final c = context.colors;
    final gutter = s.gutter(MediaQuery.sizeOf(context).width);

    if (plan == null) {
      // Lost state (e.g. process restart): the profile is already saved.
      return Scaffold(
        body: Center(
          child: VButton(
            label: 'Go to Home',
            expand: false,
            onPressed: () => _finish(context, ref),
          ),
        ),
      );
    }
    final t = plan.targets;
    final n = NumberFormat.decimalPattern();
    final weekly = t.weeklyChangeKg;
    final pace = Units.formatWeight(-weekly, d.weightUnit);
    final sessions =
        '${plan.split.daysPerWeek} sessions a week, '
        '${plan.split.sessionMinutes} min each';
    final limits = d.limitations.map((l) => l.label.toLowerCase()).join(', ');
    final cooking =
        'Up to ${d.maxCookMinutes} min cooking, '
        '${d.budget.label.toLowerCase()} budget';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(gutter, s.xl, gutter, s.lg),
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: c.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          LucideIcons.sparkles,
                          color: c.onPrimary,
                          size: 26,
                        ),
                      ).entrance(context, 0),
                      SizedBox(height: s.md),
                      Semantics(
                        header: true,
                        child: Text(
                          'Your plan is ready',
                          style: context.type.h1,
                        ),
                      ).entrance(context, 0),
                      SizedBox(height: s.xs),
                      Text(
                        'Built from your answers. You can change any of '
                        'them later in your profile.',
                        style: context.type.body.copyWith(color: c.muted),
                      ).entrance(context, 1),
                      if (t.notes.isNotEmpty) ...[
                        SizedBox(height: s.lg),
                        _NotesCard(
                          notes: t.notes,
                          conservative: t.conservative,
                        ).entrance(context, 1),
                      ],
                      SizedBox(height: s.lg),
                      VCard(
                        gradient: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Daily targets', style: context.type.title),
                            SizedBox(height: s.md),
                            Row(
                              children: [
                                _Metric(
                                  value: n.format(t.calories),
                                  unit: 'kcal',
                                ),
                                _Metric(
                                  value: '${t.proteinG}',
                                  unit: 'g protein',
                                ),
                                _Metric(
                                  value: (t.waterMl / 1000).toStringAsFixed(1),
                                  unit: 'L water',
                                ),
                              ],
                            ),
                            SizedBox(height: s.md),
                            Text(
                              weekly < -0.01
                                  ? 'Estimates. Planned pace: about '
                                        '$pace a week.'
                                  : 'Estimates. They update as you log '
                                        'weigh-ins.',
                              style: context.type.caption,
                            ),
                          ],
                        ),
                      ).entrance(context, 2),
                      SizedBox(height: s.md),
                      _InfoCard(
                        icon: LucideIcons.dumbbell,
                        title: 'Training',
                        headline: plan.split.title,
                        lines: [
                          sessions,
                          ...plan.split.extras,
                          if (d.limitations.isNotEmpty) 'Protecting: $limits',
                        ],
                      ).entrance(context, 3),
                      SizedBox(height: s.md),
                      _InfoCard(
                        icon: LucideIcons.salad,
                        title: 'Nutrition',
                        headline:
                            '${d.dietType.label} · '
                            '${d.mealsPerDay} meals a day',
                        lines: [
                          cooking,
                          if (_excluded(d).isNotEmpty)
                            'Never includes: ${_excluded(d)}',
                        ],
                      ).entrance(context, 4),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(gutter, s.sm, gutter, s.md),
                  child: VButton(
                    label: 'Go to Home',
                    icon: LucideIcons.arrowRight,
                    onPressed: () => _finish(context, ref),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _excluded(OnboardingDraft d) => [
    ...d.allergies.map((a) => a.label),
    ...d.intolerances.map((i) => i.label),
  ].map((l) => l.toLowerCase()).toSet().join(', ');

  void _finish(BuildContext context, WidgetRef ref) {
    ref.read(onboardingStatusProvider.notifier).markComplete();
    ref.read(planEditingProvider.notifier).finish();
    context.go(Routes.home);
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.unit});

  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: context.type.metric),
          ),
          Text(unit, style: context.type.caption),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.headline,
    required this.lines,
  });

  final IconData icon;
  final String title;
  final String headline;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    return VCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Icon(icon, size: 20, color: c.text),
          ),
          SizedBox(width: s.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.type.caption),
                SizedBox(height: s.xxs),
                Text(headline, style: context.type.bodyStrong),
                for (final l in lines) ...[
                  SizedBox(height: s.xxs),
                  Text(l, style: context.type.body.copyWith(color: c.muted)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.notes, required this.conservative});

  final List<String> notes;
  final bool conservative;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    return VCard(
      color: c.primaryContainer,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            conservative ? LucideIcons.heartHandshake : LucideIcons.shieldCheck,
            color: c.text,
          ),
          SizedBox(width: s.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final note in notes) ...[
                  Text(note, style: context.type.body),
                  if (note != notes.last) SizedBox(height: s.xs),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
