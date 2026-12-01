import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/features/reminders/data/reminder_repository.dart';

/// Local reminders (no server, no account). All off by default.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  static IconData _icon(ReminderKind k) => switch (k) {
    ReminderKind.workout => LucideIcons.dumbbell,
    ReminderKind.water => LucideIcons.glassWater,
    _ => LucideIcons.utensils,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(remindersProvider).value ?? const [];
    final repo = ref.read(reminderRepositoryProvider);
    final s = context.spacing;
    final c = context.colors;

    Future<void> save(ReminderKind k, {bool? enabled, int? minute}) async {
      final ok = await repo.save(k, enabled: enabled, minute: minute);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notifications are off for VYTOR AI. Turn them on in your '
              "phone's settings to get reminders.",
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: VScreen(
        children: [
          Text(
            'Off by default. Reminders are set on this phone and work '
            'offline.',
            style: context.type.body.copyWith(color: c.muted),
          ),
          SizedBox(height: s.lg),
          for (final r in reminders) ...[
            VCard(
              padding: EdgeInsets.symmetric(horizontal: s.md, vertical: s.xs),
              child: Row(
                children: [
                  Icon(_icon(r.kind), color: c.primary),
                  SizedBox(width: s.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.kind.label, style: context.type.bodyStrong),
                        Text(r.kind.detail, style: context.type.caption),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: r.minuteOfDay ~/ 60,
                          minute: r.minuteOfDay % 60,
                        ),
                      );
                      if (picked != null) {
                        await save(
                          r.kind,
                          minute: picked.hour * 60 + picked.minute,
                        );
                      }
                    },
                    child: Text(
                      TimeOfDay(
                        hour: r.minuteOfDay ~/ 60,
                        minute: r.minuteOfDay % 60,
                      ).format(context),
                      semanticsLabel: '${r.kind.label} time',
                    ),
                  ),
                  Switch(
                    value: r.enabled,
                    activeThumbColor: c.onPrimary,
                    activeTrackColor: c.primary,
                    onChanged: (on) => unawaited(save(r.kind, enabled: on)),
                  ),
                ],
              ),
            ),
            SizedBox(height: s.sm),
          ],
        ],
      ),
    );
  }
}
