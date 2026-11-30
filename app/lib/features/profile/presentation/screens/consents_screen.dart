import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';

part 'consents_screen.g.dart';

@riverpod
Stream<Set<String>> activeConsents(Ref ref) =>
    ref.watch(profileRepositoryProvider).watchConsents();

/// SET-4: optional consents, all off by default. The features that use them
/// arrive later; the choice is recorded now (with a timestamp and version).
class ConsentsScreen extends ConsumerWidget {
  const ConsentsScreen({super.key});

  static const items = [
    (
      'progress_photos',
      'Progress photos',
      'Store progress photos on this device.',
    ),
    (
      'health_connect',
      'Health connections',
      'Read steps and workouts from Health Connect or Apple Health.',
    ),
    (
      'ai_profile_use',
      'AI uses my profile',
      'Let the AI assistant see your goals and targets for better answers. '
          'Never your safety answers.',
    ),
    (
      'cycle_insights',
      'Cycle-aware insights',
      'Optional tips around your cycle. Never changes your plan on its own.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final granted = ref.watch(activeConsentsProvider).value ?? const {};
    final repo = ref.read(profileRepositoryProvider);
    final s = context.spacing;

    return Scaffold(
      appBar: AppBar(title: const Text('Consents')),
      body: VScreen(
        children: [
          Text(
            'All optional and off by default. Change them anytime.',
            style: context.type.body.copyWith(color: context.colors.muted),
          ),
          SizedBox(height: s.lg),
          for (final (type, title, body) in items) ...[
            VCard(
              padding: EdgeInsets.symmetric(horizontal: s.md, vertical: s.xs),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(title, style: context.type.bodyStrong),
                subtitle: Text(body, style: context.type.caption),
                value: granted.contains(type),
                activeThumbColor: context.colors.onPrimary,
                activeTrackColor: context.colors.primary,
                onChanged: (on) =>
                    unawaited(repo.setConsent(type, granted: on)),
              ),
            ),
            SizedBox(height: s.sm),
          ],
        ],
      ),
    );
  }
}
