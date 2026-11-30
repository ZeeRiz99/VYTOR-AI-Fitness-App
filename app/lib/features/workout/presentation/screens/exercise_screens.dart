// Long interpolated UI strings read better unsplit.
// ignore_for_file: lines_longer_than_80_chars

import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/domain/workout_engine.dart';
import 'package:vytor_ai/features/workout/domain/workout_models.dart';
import 'package:vytor_ai/features/workout/presentation/widgets/workout_widgets.dart';

/// Exercise library (WK-1): search + muscle / equipment / difficulty.
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key});

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  String _query = '';
  Muscle? _muscle;
  Equipment? _equipment;
  Experience? _difficulty;

  static const List<Muscle> _muscles = [
    Muscle.chest,
    Muscle.back,
    Muscle.lats,
    Muscle.shoulders,
    Muscle.biceps,
    Muscle.triceps,
    Muscle.quads,
    Muscle.hamstrings,
    Muscle.glutes,
    Muscle.calves,
    Muscle.core,
    Muscle.fullBody,
  ];

  List<Exercise> get _results {
    final q = _query.trim().toLowerCase();
    return exerciseSeed.where((e) {
      if (q.isNotEmpty &&
          !e.name.toLowerCase().contains(q) &&
          !e.primary.any((m) => m.label.toLowerCase().contains(q))) {
        return false;
      }
      if (_muscle case final m? when !e.primary.contains(m)) return false;
      if (_equipment case final eq?) {
        if (eq == Equipment.none
            ? !e.isBodyweight
            : !e.equipment.contains(eq)) {
          return false;
        }
      }
      if (_difficulty case final d? when e.difficulty != d) return false;
      return true;
    }).toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final results = _results;

    Widget chipRow<T>(
      List<T> values,
      T? selected,
      String Function(T) label,
      ValueChanged<T?> onChanged,
    ) => SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final v in values)
            Padding(
              padding: EdgeInsets.only(right: s.xs),
              child: VChip(
                label: label(v),
                selected: selected == v,
                onSelected: (on) => setState(() => onChanged(on ? v : null)),
              ),
            ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Exercise library')),
      body: VScreen(
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search exercises or muscles',
              prefixIcon: Icon(LucideIcons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          SizedBox(height: s.sm),
          chipRow<Muscle>(
            _muscles,
            _muscle,
            (m) => m.label,
            (v) => _muscle = v,
          ),
          chipRow<Equipment>(
            Equipment.values,
            _equipment,
            (e) => e == Equipment.none ? 'Bodyweight' : e.label,
            (v) => _equipment = v,
          ),
          chipRow<Experience>(
            Experience.values,
            _difficulty,
            (e) => e.label,
            (v) => _difficulty = v,
          ),
          SizedBox(height: s.sm),
          Text('${results.length} exercises', style: context.type.caption),
          SizedBox(height: s.xs),
          if (results.isEmpty)
            const VCard(
              child: VEmptyState(
                icon: LucideIcons.searchX,
                title: 'No matches',
                message: 'Try fewer filters or a different word.',
              ),
            ),
          for (final e in results)
            Padding(
              padding: EdgeInsets.only(bottom: s.xs),
              child: VCard(
                onTap: () =>
                    unawaited(context.push<void>(Routes.exerciseDetail(e.id))),
                child: Row(
                  children: [
                    PatternBadge(e.pattern, size: 40),
                    SizedBox(width: s.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.name, style: context.type.bodyStrong),
                          Text(
                            '${e.primary.map((m) => m.label).join(', ')} · '
                            '${e.isBodyweight ? 'Bodyweight' : e.equipment.map((q) => q.label).join(', ')}',
                            style: context.type.caption,
                          ),
                        ],
                      ),
                    ),
                    Text(e.difficulty.label, style: context.type.caption),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Exercise detail (WK-2).
class ExerciseDetailScreen extends StatelessWidget {
  const ExerciseDetailScreen({required this.exerciseId, super.key});

  final String exerciseId;

  @override
  Widget build(BuildContext context) {
    final e = exerciseById[exerciseId];
    final s = context.spacing;
    final c = context.colors;
    if (e == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Exercise not found')),
      );
    }
    final alts = alternativesFor(e);

    Widget section(String title, List<String> lines, {bool numbered = false}) =>
        Padding(
          padding: EdgeInsets.only(top: s.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.type.title),
              SizedBox(height: s.xs),
              for (final (i, l) in lines.indexed)
                Padding(
                  padding: EdgeInsets.only(bottom: s.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          numbered ? '${i + 1}.' : '•',
                          style: context.type.bodyStrong,
                        ),
                      ),
                      Expanded(child: Text(l, style: context.type.body)),
                    ],
                  ),
                ),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(e.name)),
      body: VScreen(
        children: [
          VCard(
            gradient: true,
            child: Row(
              children: [
                PatternBadge(e.pattern, size: 64),
                SizedBox(width: s.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name, style: context.type.h2),
                      SizedBox(height: s.xxs),
                      Text(
                        '${e.pattern.label} · ${e.difficulty.label}',
                        style: context.type.caption,
                      ),
                      Text(
                        e.isBodyweight
                            ? 'No equipment'
                            : e.equipment.map((q) => q.label).join(', '),
                        style: context.type.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: s.md),
          Row(
            children: [
              Expanded(
                child: _Fact(
                  'Muscles',
                  e.primary.map((m) => m.label).join(', '),
                ),
              ),
              Expanded(
                child: _Fact(
                  'Default',
                  '${e.defaultSets} × '
                      '${repsLabel(e.repsMin, e.repsMax, timed: e.isTimed)}',
                ),
              ),
              Expanded(child: _Fact('Rest', '${e.restS} s')),
            ],
          ),
          if (e.secondary.isNotEmpty) ...[
            SizedBox(height: s.sm),
            Text(
              'Also works: ${e.secondary.map((m) => m.label).join(', ')}',
              style: context.type.caption,
            ),
          ],
          section('How to do it', e.instructions, numbered: true),
          section('Common mistakes', e.mistakes),
          section('Safety', [
            ...e.safety,
            'Stop if you feel pain, and seek medical advice if it persists.',
          ]),
          if (e.limitedAreas.isNotEmpty) ...[
            SizedBox(height: s.sm),
            Row(
              children: [
                Icon(LucideIcons.info, size: 16, color: c.muted),
                SizedBox(width: s.xs),
                Expanded(
                  child: Text(
                    'Left out of plans for people protecting: '
                    '${e.limitedAreas.map((a) => fromDb(LimitationArea.values, a).label.toLowerCase()).join(', ')}.',
                    style: context.type.caption,
                  ),
                ),
              ],
            ),
          ],
          if (alts.isNotEmpty) ...[
            SizedBox(height: s.lg),
            Text('Alternatives', style: context.type.title),
            SizedBox(height: s.xs),
            for (final (a, reason) in alts.take(6))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PatternBadge(a.pattern, size: 36),
                title: Text(a.name, style: context.type.body),
                subtitle: Text(reason.label, style: context.type.caption),
                trailing: Icon(LucideIcons.chevronRight, color: c.muted),
                onTap: () =>
                    unawaited(context.push<void>(Routes.exerciseDetail(a.id))),
              ),
          ],
          SizedBox(height: s.xl),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: context.type.caption),
      Text(value, style: context.type.bodyStrong),
    ],
  );
}
