import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_number_field.dart';
import 'package:vytor_ai/features/nutrition/data/food_seed.dart';
import 'package:vytor_ai/features/nutrition/data/nutrition_repository.dart';
import 'package:vytor_ai/features/nutrition/domain/food_models.dart';

/// Diary: search the food database (+ custom foods), pick an amount, log.
Future<void> showFoodSearchSheet(
  BuildContext context, {
  required String dayKey,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _FoodSearchSheet(dayKey: dayKey),
);

class _FoodSearchSheet extends ConsumerStatefulWidget {
  const _FoodSearchSheet({required this.dayKey});

  final String dayKey;

  @override
  ConsumerState<_FoodSearchSheet> createState() => _FoodSearchSheetState();
}

class _FoodSearchSheetState extends ConsumerState<_FoodSearchSheet> {
  String _query = '';
  Food? _picked;
  double? _grams;

  @override
  Widget build(BuildContext context) {
    final custom = ref.watch(customFoodsProvider).value ?? const [];
    final s = context.spacing;
    final q = _query.trim().toLowerCase();
    final results = [
      ...custom,
      ...foodSeed,
    ].where((f) => q.isEmpty || f.name.toLowerCase().contains(q)).take(40);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) {
          if (_picked case final f?) return _amount(context, f, scroll);
          return ListView(
            controller: scroll,
            padding: EdgeInsets.fromLTRB(s.md, 0, s.md, s.lg),
            children: [
              Text('Add food', style: context.type.h2),
              SizedBox(height: s.sm),
              TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search foods',
                  prefixIcon: Icon(LucideIcons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              SizedBox(height: s.xs),
              TextButton.icon(
                onPressed: () => unawaited(_createCustom(context)),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: const Text('Create a custom food'),
              ),
              for (final f in results)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(f.name, style: context.type.body),
                  subtitle: Text(
                    '${f.kcal.round()} kcal · ${f.proteinG.round()} g protein '
                    'per 100 g${f.source == 'user' ? ' · custom' : ''}',
                    style: context.type.caption,
                  ),
                  onTap: () => setState(() {
                    _picked = f;
                    _grams = f.servingG;
                  }),
                ),
              SizedBox(height: s.sm),
              Text(
                'Food values: $foodSeedSource. Estimates.',
                style: context.type.caption,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _amount(BuildContext context, Food f, ScrollController scroll) {
    final s = context.spacing;
    final g = _grams ?? f.servingG;
    final m = f.forGrams(g);
    return ListView(
      controller: scroll,
      padding: EdgeInsets.fromLTRB(s.md, 0, s.md, s.lg),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back to search',
              icon: const Icon(LucideIcons.arrowLeft),
              onPressed: () => setState(() => _picked = null),
            ),
            Expanded(child: Text(f.name, style: context.type.h2)),
          ],
        ),
        SizedBox(height: s.md),
        VNumberField(
          label: 'Amount',
          suffix: 'g',
          initial: g,
          textInputAction: TextInputAction.done,
          onChanged: (v) => setState(() => _grams = v),
        ),
        SizedBox(height: s.xs),
        Text(
          'Typical serving: ${f.servingLabel} (${f.servingG.round()} g)',
          style: context.type.caption,
        ),
        SizedBox(height: s.md),
        Text(
          '${m.kcal.round()} kcal · ${m.proteinG.round()} g protein · '
          '${m.carbsG.round()} g carbs · ${m.fatG.round()} g fat (estimate)',
          style: context.type.bodyStrong,
        ),
        SizedBox(height: s.lg),
        VButton(
          label: 'Add to diary',
          onPressed: g <= 0 || g > 3000
              ? null
              : () async {
                  await ref
                      .read(nutritionRepositoryProvider)
                      .logFood(f, g, dayKey: widget.dayKey);
                  if (context.mounted) Navigator.of(context).pop();
                },
        ),
      ],
    );
  }

  Future<void> _createCustom(BuildContext context) async {
    final food = await showDialog<Food>(
      context: context,
      builder: (_) => const _CustomFoodDialog(),
    );
    if (food != null && mounted) {
      setState(() {
        _picked = food;
        _grams = food.servingG;
      });
    }
  }
}

class _CustomFoodDialog extends ConsumerStatefulWidget {
  const _CustomFoodDialog();

  @override
  ConsumerState<_CustomFoodDialog> createState() => _CustomFoodDialogState();
}

class _CustomFoodDialogState extends ConsumerState<_CustomFoodDialog> {
  final _name = TextEditingController();
  double? _kcal;
  double? _protein;
  double? _carbs;
  double? _fat;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid =>
      _name.text.trim().isNotEmpty &&
      (_kcal ?? -1) >= 0 &&
      (_kcal ?? 0) <= 900 &&
      [_protein, _carbs, _fat].every((v) => v != null && v >= 0 && v <= 100);

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return AlertDialog(
      title: const Text('Custom food'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Name'),
              onChanged: (_) => setState(() {}),
            ),
            Text('Per 100 g', style: context.type.caption),
            SizedBox(height: s.xs),
            VNumberField(
              label: 'Calories',
              suffix: 'kcal',
              onChanged: (v) => setState(() => _kcal = v),
            ),
            SizedBox(height: s.xs),
            VNumberField(
              label: 'Protein',
              suffix: 'g',
              onChanged: (v) => setState(() => _protein = v),
            ),
            SizedBox(height: s.xs),
            VNumberField(
              label: 'Carbs',
              suffix: 'g',
              onChanged: (v) => setState(() => _carbs = v),
            ),
            SizedBox(height: s.xs),
            VNumberField(
              label: 'Fat',
              suffix: 'g',
              textInputAction: TextInputAction.done,
              onChanged: (v) => setState(() => _fat = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: !_valid
              ? null
              : () async {
                  final food = await ref
                      .read(nutritionRepositoryProvider)
                      .addCustomFood(
                        name: _name.text,
                        kcal: _kcal!,
                        proteinG: _protein!,
                        carbsG: _carbs!,
                        fatG: _fat!,
                      );
                  if (context.mounted) Navigator.of(context).pop(food);
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
