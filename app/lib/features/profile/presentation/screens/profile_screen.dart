import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_split_toggle.dart';
import 'package:vytor_ai/core/widgets/v_theme_toggle.dart';

/// Profile & settings. Phase 3 ships the appearance settings (Split Mode and
/// theme, both persisted); profile, goals and privacy arrive in Phase 5.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.spacing;
    final c = context.colors;
    final isDev = ref.watch(envProvider).isDev;
    return VScreen(
      children: [
        Semantics(
          header: true,
          child: Text('Profile', style: context.type.h1),
        ).entrance(context, 0),
        const VSectionHeader('Appearance').entrance(context, 1),
        VCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Experience', style: context.type.bodyStrong),
                        SizedBox(height: s.xxs),
                        Text(
                          'Changes colours, featured programs and coaching '
                          'tone. All content stays available.',
                          style: context.type.caption,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: s.sm),
                  const VSplitToggle(),
                ],
              ),
              SizedBox(height: s.lg),
              Text('Theme', style: context.type.bodyStrong),
              SizedBox(height: s.xs),
              const VThemeSelector(),
            ],
          ),
        ).entrance(context, 2),
        if (isDev) ...[
          const VSectionHeader('Developer').entrance(context, 3),
          VCard(
            semanticLabel: 'Open design gallery',
            onTap: () => context.push(Routes.gallery),
            child: Row(
              children: [
                Icon(LucideIcons.palette, color: c.primary),
                SizedBox(width: s.sm),
                Expanded(
                  child: Text('Design gallery', style: context.type.bodyStrong),
                ),
                Icon(LucideIcons.chevronRight, color: c.muted),
              ],
            ),
          ).entrance(context, 4),
        ],
      ],
    );
  }
}
