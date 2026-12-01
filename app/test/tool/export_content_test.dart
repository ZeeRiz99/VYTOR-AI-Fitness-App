// Exports the app's training and food content to JSON for the backend, so
// both sides use one source of truth.
//
// Off by default. To regenerate:
//   $env:VYTOR_EXPORT_CONTENT = '1'; flutter test test/tool
// Output: ../backend/app/content/{exercises,programs,foods,recipes}.json
@Tags(['tool'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vytor_ai/features/nutrition/data/food_seed.dart';
import 'package:vytor_ai/features/nutrition/data/recipe_seed.dart';
import 'package:vytor_ai/features/nutrition/domain/meal_engine.dart';
import 'package:vytor_ai/features/workout/data/exercise_seed.dart';
import 'package:vytor_ai/features/workout/data/program_seed.dart';

void main() {
  final enabled = Platform.environment['VYTOR_EXPORT_CONTENT'] == '1';

  test('export content JSON', skip: !enabled, () {
    final dir = Directory('../backend/app/content')
      ..createSync(recursive: true);
    void write(String name, Object data) =>
        File('${dir.path}/$name.json')
            .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(data));

    write('exercises', {
      'content_version': exerciseContentVersion,
      'items': [
        for (final e in exerciseSeed)
          {
            'id': e.id,
            'name': e.name,
            'pattern': e.pattern.name,
            'primary_muscles': [for (final m in e.primary) m.name],
            'secondary_muscles': [for (final m in e.secondary) m.name],
            'equipment': [for (final q in e.equipment) q.db],
            'difficulty': e.difficulty.db,
            'is_lower_body': e.isLowerBody,
            'instructions': e.instructions,
            'common_mistakes': e.mistakes,
            'safety_notes': e.safety,
            'contraindications': e.contraindications.toList(),
            'default_sets': e.defaultSets,
            'default_reps_min': e.repsMin,
            'default_reps_max': e.repsMax,
            'default_rest_s': e.restS,
            'is_timed': e.isTimed,
          },
      ],
    });
    write('programs', {
      'content_version': 1,
      'items': [
        for (final t in programTemplates)
          {
            'id': t.id,
            'name': t.name,
            'description': t.description,
            'goals': [for (final g in t.goals) g.db],
            'min_days': t.minDays,
            'max_days': t.maxDays,
            'experience_min': t.experienceMin.db,
            'experience_max': t.experienceMax.db,
            'featured_for': t.featuredFor.toList(),
            'day_types': [
              for (final d in t.rotation)
                {
                  'key': d.key,
                  'focus': d.focus,
                  'heavy': [for (final m in d.heavy) m.name],
                  'slots': [
                    for (final s in d.slots)
                      {
                        'id': s.id,
                        'pattern': s.pattern.name,
                        'muscles': [for (final m in s.muscles) m.name],
                        'priority': s.priority,
                      },
                  ],
                },
            ],
          },
      ],
    });
    write('foods', {
      'content_version': 1,
      'source': foodSeedSource,
      'items': [
        for (final f in foodSeed)
          {
            'id': f.id,
            'name': f.name,
            'category': f.category.name,
            'kcal': f.kcal,
            'protein_g': f.proteinG,
            'carbs_g': f.carbsG,
            'fat_g': f.fatG,
            'fibre_g': f.fibreG,
            'serving_g': f.servingG,
            'serving_label': f.servingLabel,
            'allergens': [for (final a in f.allergens) a.db],
            'intolerances': [for (final i in f.intolerances) i.db],
            'kind': f.kind.name,
            'cost_tier': f.cost.db,
            'source': f.source,
            'source_id': f.sourceId,
          },
      ],
    });
    write('recipes', {
      'content_version': 1,
      'items': [
        for (final r in recipeSeed)
          {
            'id': r.id,
            'name': r.name,
            'slots': [for (final s in r.slots) s.db],
            'cuisine': r.cuisine?.db,
            'prep_minutes': r.prepMinutes,
            'cost_tier': recipeCost(r).db,
            'items': [
              for (final it in r.items)
                {
                  'food_id': it.foodId,
                  'grams': it.grams,
                  'unit_grams': it.unitGrams,
                },
            ],
            'steps': r.steps,
          },
      ],
    });
  });
}
