import 'package:vytor_ai/features/home/domain/dashboard.dart';
import 'package:vytor_ai/features/progress/domain/analytics.dart';

/// A milestone earned from logged data. Never awarded for anything the
/// user didn't actually record.
class Milestone {
  const Milestone({
    required this.id,
    required this.title,
    required this.detail,
    required this.achieved,
    this.progress = 0,
  });

  final String id;
  final String title;
  final String detail;
  final bool achieved;

  /// 0..1 towards the milestone when not yet achieved.
  final double progress;
}

/// Facts the milestones are computed from.
class ProgressFacts {
  const ProgressFacts({
    required this.sessions,
    required this.weighIns,
    required this.prCount,
    required this.now,
    this.goalIsLoss = false,
    this.goalIsGain = false,
  });

  final List<SessionStat> sessions;
  final List<WeighIn> weighIns;
  final int prCount;
  final DateTime now;
  final bool goalIsLoss;
  final bool goalIsGain;
}

Milestone _count(String id, String title, int have, int need, String unit) =>
    Milestone(
      id: id,
      title: title,
      detail: have >= need ? 'Achieved' : '$have of $need $unit',
      achieved: have >= need,
      progress: (have / need).clamp(0, 1).toDouble(),
    );

List<Milestone> milestones(ProgressFacts f) {
  final n = f.sessions.length;
  final streak = weekStreak(f.sessions, now: f.now);
  final list = <Milestone>[
    _count('first_workout', 'First workout', n, 1, 'workout'),
    _count('workouts_10', '10 workouts', n, 10, 'workouts'),
    _count('workouts_25', '25 workouts', n, 25, 'workouts'),
    _count('streak_4', '4-week streak', streak, 4, 'weeks in a row'),
    _count('first_pr', 'First personal record', f.prCount, 1, 'record'),
    _count('weigh_ins_8', 'Tracking habit', f.weighIns.length, 8, 'weigh-ins'),
  ];
  if (f.weighIns.length >= 2 && (f.goalIsLoss || f.goalIsGain)) {
    final sorted = [...f.weighIns]..sort((a, b) => a.date.compareTo(b.date));
    final change = sorted.last.kg - sorted.first.kg;
    final moved = f.goalIsLoss ? -change : change;
    for (final kg in const [1.0, 2.5, 5.0]) {
      final label = kg == kg.roundToDouble() ? '${kg.round()}' : '$kg';
      list.add(
        Milestone(
          id: 'weight_${f.goalIsLoss ? 'lost' : 'gained'}_$label',
          title: f.goalIsLoss ? '$label kg lost' : '$label kg gained',
          detail: moved >= kg
              ? 'From your weigh-ins'
              : '${moved.clamp(0, kg).toStringAsFixed(1)} of $label kg',
          achieved: moved >= kg,
          progress: (moved / kg).clamp(0, 1).toDouble(),
        ),
      );
    }
  }
  return list;
}
