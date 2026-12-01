import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/theme/theme_controller.dart';
import 'package:vytor_ai/core/theme/theme_settings.dart';
import 'package:vytor_ai/core/utils/units.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/core/widgets/v_split_toggle.dart';
import 'package:vytor_ai/core/widgets/v_theme_toggle.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_controller.dart';
import 'package:vytor_ai/features/onboarding/application/onboarding_status.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/domain/profile_options.dart';
import 'package:vytor_ai/features/progress/data/photo_repository.dart';
import 'package:vytor_ai/features/reminders/data/reminder_repository.dart';
import 'package:vytor_ai/features/settings/data/data_repository.dart';
import 'package:vytor_ai/features/settings/data/settings_repository.dart';

/// Profile & settings (SET-1, 2, 4–7).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.spacing;
    final c = context.colors;
    final isDev = ref.watch(envProvider).isDev;
    final profile = ref.watch(profileProvider).value;
    final plan = ref.watch(savedPlanProvider).value;
    final units = ref.watch(unitsProvider).value;
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final profileRepo = ref.read(profileRepositoryProvider);
    final name = profile?.displayName?.trim();
    var i = 0;

    return VScreen(
      children: [
        Semantics(
          header: true,
          child: Text('Profile', style: context.type.h1),
        ).entrance(context, i++),
        SizedBox(height: s.lg),
        VCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: c.primary,
                child: name == null || name.isEmpty
                    ? Icon(LucideIcons.user, color: c.onPrimary)
                    : Text(
                        name[0].toUpperCase(),
                        style: context.type.h2.copyWith(color: c.onPrimary),
                      ),
              ),
              SizedBox(width: s.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name ?? 'Add your name', style: context.type.title),
                    if (plan != null)
                      Text(
                        '${plan.draft.primaryGoal?.label} · ${plan.split.name}',
                        style: context.type.caption,
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit name',
                icon: const Icon(LucideIcons.pencil),
                onPressed: () =>
                    unawaited(_editName(context, profileRepo, name)),
              ),
            ],
          ),
        ).entrance(context, i++),
        SizedBox(height: s.sm),
        _Tile(
          icon: LucideIcons.slidersHorizontal,
          title: 'Edit goals and plan',
          subtitle: 'Change your answers and recalculate targets',
          onTap: () => unawaited(_editPlan(context, ref)),
        ).entrance(context, i++),
        const VSectionHeader('Appearance'),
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
                          'Changes colours and featured content. All '
                          'content stays available.',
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
        ),
        const VSectionHeader('Units and calculations'),
        VCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Weight', style: context.type.bodyStrong),
              SizedBox(height: s.xs),
              VSegmented<WeightUnit>(
                semanticLabel: 'Weight unit',
                segments: const [
                  VSegment(value: WeightUnit.kg, label: 'kg'),
                  VSegment(value: WeightUnit.lb, label: 'lb'),
                ],
                selected: units?.$1 ?? WeightUnit.kg,
                onChanged: (u) => unawaited(settingsRepo.setUnits(weight: u)),
              ),
              SizedBox(height: s.md),
              Text('Height', style: context.type.bodyStrong),
              SizedBox(height: s.xs),
              VSegmented<LengthUnit>(
                semanticLabel: 'Height unit',
                segments: const [
                  VSegment(value: LengthUnit.cm, label: 'cm'),
                  VSegment(value: LengthUnit.ftIn, label: 'ft/in'),
                ],
                selected: units?.$2 ?? LengthUnit.cm,
                onChanged: (u) => unawaited(settingsRepo.setUnits(length: u)),
              ),
              if (profile != null) ...[
                SizedBox(height: s.md),
                Text('Calorie formula', style: context.type.bodyStrong),
                Text(
                  'Mifflin-St Jeor. Only affects the calorie estimate.',
                  style: context.type.caption,
                ),
                SizedBox(height: s.xs),
                VSegmented<BmrFormula>(
                  semanticLabel: 'Calorie formula',
                  segments: [
                    for (final f in BmrFormula.values)
                      VSegment(value: f, label: f.label),
                  ],
                  selected: fromDb(BmrFormula.values, profile.bmrFormula),
                  onChanged: (f) => unawaited(profileRepo.setBmrFormula(f)),
                ),
              ],
            ],
          ),
        ),
        _Tile(
          icon: LucideIcons.bell,
          title: 'Reminders',
          subtitle: 'Workout, water and meals',
          onTap: () => unawaited(context.push<void>(Routes.reminders)),
        ),
        const VSectionHeader('Privacy and data'),
        _Tile(
          icon: LucideIcons.cloud,
          title: 'Account and sync',
          subtitle:
              ref.watch(accountControllerProvider).email ??
              'Optional backup across your phones',
          onTap: () => unawaited(context.push<void>(Routes.account)),
        ),
        SizedBox(height: s.sm),
        _Tile(
          icon: LucideIcons.shieldCheck,
          title: 'Consents',
          subtitle: 'Photos, health data, AI use of your profile',
          onTap: () => unawaited(context.push<void>(Routes.consents)),
        ),
        SizedBox(height: s.sm),
        _Tile(
          icon: LucideIcons.download,
          title: 'Export my data',
          subtitle: 'Everything on this device, as a JSON file',
          onTap: () => unawaited(_export(context, ref)),
        ),
        SizedBox(height: s.sm),
        _Tile(
          icon: LucideIcons.trash2,
          title: 'Delete my data',
          subtitle: 'Erase your profile, plan and logs from this device',
          destructive: true,
          onTap: () => unawaited(_confirmDelete(context, ref)),
        ),
        const VSectionHeader('About'),
        _Tile(
          icon: LucideIcons.info,
          title: 'Health disclaimer',
          onTap: () => unawaited(context.push<void>(Routes.disclaimer)),
        ),
        SizedBox(height: s.sm),
        _Tile(
          icon: LucideIcons.image,
          title: 'Image credits',
          onTap: () => unawaited(context.push<void>(Routes.credits)),
        ),
        SizedBox(height: s.sm),
        _Tile(
          icon: LucideIcons.fileText,
          title: 'Open-source licences',
          onTap: () => showLicensePage(
            context: context,
            applicationName: 'VYTOR AI',
            applicationVersion: '1.0.0',
          ),
        ),
        SizedBox(height: s.sm),
        _Tile(
          icon: LucideIcons.sparkles,
          title: 'About VYTOR AI',
          onTap: () => unawaited(context.push<void>(Routes.about)),
        ),
        if (isDev) ...[
          SizedBox(height: s.sm),
          _Tile(
            icon: LucideIcons.palette,
            title: 'Design gallery (dev)',
            onTap: () => unawaited(context.push<void>(Routes.gallery)),
          ),
        ],
        SizedBox(height: s.xl),
      ],
    );
  }

  Future<void> _editName(
    BuildContext context,
    ProfileRepository repo,
    String? current,
  ) async {
    final controller = TextEditingController(text: current ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'First name'),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) await repo.setDisplayName(value);
  }

  /// SET-1: re-runs steps 2–7 pre-filled, after confirmation.
  Future<void> _editPlan(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit your plan?'),
        content: const Text(
          'Your answers are pre-filled. When you finish, your targets and '
          'training split are recalculated. The safety questions are asked '
          'again because they are never stored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Edit plan'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final draft = await ref.read(profileRepositoryProvider).loadDraft();
    if (draft == null || !context.mounted) return;
    ref.read(onboardingControllerProvider.notifier).update((_) => draft);
    ref.read(planEditingProvider.notifier).start();
    unawaited(context.push<void>(Routes.onboardingStep(2)));
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(dataRepositoryProvider).shareExport();
    } on Exception {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create the export file')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final c = context.colors;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete all your data?'),
        content: const Text(
          'This permanently erases your profile, plan, water and weight logs '
          'from this device. It cannot be undone. Export first if you want '
          'a copy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: c.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await wipeAndReset(ref);
  }
}

/// SET-6: erase everything, then return to a first-run state. The guard
/// sends the user to Welcome.
Future<void> wipeAndReset(WidgetRef ref) async {
  await ref.read(dataRepositoryProvider).wipeAll();
  // Photo files live outside the database.
  try {
    await ref.read(photoRepositoryProvider).deleteAll();
    await ref.read(reminderRepositoryProvider).reschedule();
  } on Object catch (_) {
    // No file system or plugin (tests): rows are already gone.
  }
  await ref.read(settingsRepositoryProvider).loadThemeSettings();
  final theme = ref.read(themeControllerProvider.notifier);
  await theme.setSplit(ThemeSettings.defaults.split);
  await theme.setPref(ThemeSettings.defaults.pref);
  ref.read(onboardingControllerProvider.notifier).reset();
  ref.read(onboardingStatusProvider.notifier).reset();
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    return VCard(
      onTap: onTap,
      semanticLabel: subtitle == null ? title : '$title. $subtitle',
      padding: EdgeInsets.symmetric(horizontal: s.md, vertical: s.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTap),
        child: Row(
          children: [
            Icon(icon, color: destructive ? c.error : c.primary),
            SizedBox(width: s.md),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: context.type.bodyStrong.copyWith(
                      color: destructive ? c.error : c.text,
                    ),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: context.type.caption),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, color: c.muted, size: 20),
          ],
        ),
      ),
    );
  }
}
