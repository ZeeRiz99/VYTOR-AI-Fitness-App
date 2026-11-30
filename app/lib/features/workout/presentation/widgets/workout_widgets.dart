import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/storage/app_database.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/utils/haptics.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/workout/data/workout_repository.dart';
import 'package:vytor_ai/features/workout/domain/workout_engine.dart';
import 'package:vytor_ai/features/workout/domain/workout_models.dart';

/// Icon per movement pattern. Stands in for demo media until illustrations
/// are added (docs/BACKLOG.md #4); it is never presented as a demo.
IconData patternIcon(MovementPattern p) => switch (p) {
  MovementPattern.squat => LucideIcons.arrowDownToLine,
  MovementPattern.hinge => LucideIcons.chevronsDown,
  MovementPattern.lunge => LucideIcons.footprints,
  MovementPattern.horizontalPush => LucideIcons.arrowRightFromLine,
  MovementPattern.verticalPush => LucideIcons.arrowUpFromLine,
  MovementPattern.horizontalPull => LucideIcons.arrowLeftToLine,
  MovementPattern.verticalPull => LucideIcons.arrowDownFromLine,
  MovementPattern.isolation => LucideIcons.dumbbell,
  MovementPattern.core => LucideIcons.shield,
  MovementPattern.carry => LucideIcons.briefcase,
  MovementPattern.conditioning => LucideIcons.heartPulse,
  MovementPattern.mobility => LucideIcons.personStanding,
};

class PatternBadge extends StatelessWidget {
  const PatternBadge(this.pattern, {super.key, this.size = 44});

  final MovementPattern pattern;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(patternIcon(pattern), size: size * 0.5, color: c.text),
    );
  }
}

/// "8–12 reps" or "30–45 s" (timed).
String repsLabel(int min, int max, {required bool timed}) {
  final range = min == max ? '$min' : '$min–$max';
  return timed ? '$range s' : '$range reps';
}

/// "3 × 8–12 reps · 20 kg · rest 90 s".
String prescriptionLine(
  WorkoutExerciseRow we,
  Exercise e, {
  WeightUnit unit = WeightUnit.kg,
}) {
  final parts = [
    '${we.sets} × ${repsLabel(we.repsMin, we.repsMax, timed: e.isTimed)}',
    if (we.targetWeightKg case final w?) Units.formatWeight(w, unit),
    'rest ${we.restS} s',
  ];
  return parts.join(' · ');
}

/// Bottom sheet with alternatives that fit the user's equipment and
/// limitations. Returns the chosen exercise id.
Future<String?> showAlternativesSheet(
  BuildContext context,
  WidgetRef ref,
  Exercise current, {
  String title = 'Swap exercise',
  bool limitationFriendlyFirst = false,
}) async {
  final draft = await ref.read(profileRepositoryProvider).loadDraft();
  if (!context.mounted) return null;
  final alts = alternativesFor(
    current,
    equipment: draft?.equipment,
    limitations: draft?.limitations ?? const {},
  );
  if (limitationFriendlyFirst) {
    alts.sort(
      (a, b) => (a.$2 == AlternativeReason.limitationFriendly ? 0 : 1)
          .compareTo(b.$2 == AlternativeReason.limitationFriendly ? 0 : 1),
    );
  }
  return await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final s = context.spacing;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(s.md, 0, s.md, s.lg),
          children: [
            Text(title, style: context.type.h2),
            SizedBox(height: s.xxs),
            Text(
              'Same movement, using equipment you have.',
              style: context.type.caption,
            ),
            SizedBox(height: s.md),
            if (alts.isEmpty)
              Text(
                'No alternative fits your equipment and limitations.',
                style: context.type.body,
              ),
            for (final (e, reason) in alts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PatternBadge(e.pattern, size: 40),
                title: Text(e.name, style: context.type.bodyStrong),
                subtitle: Text(
                  '${reason.label} · ${e.difficulty.label}',
                  style: context.type.caption,
                ),
                trailing: Icon(
                  LucideIcons.chevronRight,
                  color: context.colors.muted,
                ),
                onTap: () {
                  Haptics.toggle();
                  Navigator.of(context).pop(e.id);
                },
              ),
          ],
        ),
      );
    },
  );
}

/// − value + control for fast logging with sweaty hands (48 dp targets).
class ValueStepper extends StatelessWidget {
  const ValueStepper({
    required this.label,
    required this.value,
    required this.step,
    required this.onChanged,
    super.key,
    this.min = 0,
    this.decimals = 0,
    this.suffix = '',
  });

  final String label;
  final double value;
  final double step;
  final double min;
  final int decimals;
  final String suffix;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = value.toStringAsFixed(decimals);
    return Semantics(
      label: label,
      value: suffix.isEmpty ? text : '$text $suffix',
      increasedValue: (value + step).toStringAsFixed(decimals),
      decreasedValue: (value - step).toStringAsFixed(decimals),
      onIncrease: () => onChanged(value + step),
      onDecrease: () => onChanged((value - step).clamp(min, 9999)),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadius.button),
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(label, style: context.type.caption),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: 'Less $label',
                  icon: const Icon(LucideIcons.minus),
                  onPressed: value - step < min
                      ? null
                      : () {
                          Haptics.toggle();
                          onChanged(value - step);
                        },
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      suffix.isEmpty ? text : '$text $suffix',
                      style: context.type.metric,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'More $label',
                  icon: const Icon(LucideIcons.plus),
                  onPressed: () {
                    Haptics.toggle();
                    onChanged(value + step);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Weekday short names, ISO order.
const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const weekdayLong = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Today's plan day, or null on a rest day / without a plan.
PlanDayView? todayOf(PlanView? plan, DateTime now) {
  if (plan == null) return null;
  final d = plan.day(now.weekday);
  return d.isTraining ? d : null;
}

/// The unfinished session, live (for "Resume workout" banners).
final StreamProvider<WorkoutSessionRow?> activeSessionProvider =
    StreamProvider.autoDispose<WorkoutSessionRow?>(
      (ref) => ref.watch(workoutRepositoryProvider).watchActiveSession(),
    );

final StreamProvider<List<WorkoutSessionRow>> historyProvider =
    StreamProvider.autoDispose<List<WorkoutSessionRow>>(
      (ref) => ref.watch(workoutRepositoryProvider).watchHistory(),
    );

final StreamProvider<List<PersonalRecordRow>> bestRecordsProvider =
    StreamProvider.autoDispose<List<PersonalRecordRow>>(
      (ref) => ref.watch(workoutRepositoryProvider).watchBestRecords(),
    );
