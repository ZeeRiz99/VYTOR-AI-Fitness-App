import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/core/widgets/v_progress_ring.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/core/widgets/v_split_toggle.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/core/widgets/v_theme_toggle.dart';

/// Dev-only design gallery: every token and core component in the current
/// theme. Values shown here are samples, not user data.
class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final Set<String> _chips = {'Dumbbells'};
  String _unit = 'kg';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    var i = 0;
    Widget e(Widget w) => w.entrance(context, i++);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gallery'),
        actions: const [VThemeButton(), VSplitToggle(), SizedBox(width: 8)],
      ),
      body: VScreen(
        children: [
          e(
            Text(
              'Sample values for design review only. '
              'Not user data.',
              style: context.type.caption,
            ),
          ),
          e(const VSectionHeader('Colour tokens')),
          e(
            Wrap(
              spacing: s.xs,
              runSpacing: s.xs,
              children: [
                _Swatch('bg', c.bg),
                _Swatch('surface', c.surface),
                _Swatch('primary', c.primary),
                _Swatch('secondary', c.secondary),
                _Swatch('text', c.text),
                _Swatch('muted', c.muted),
                _Swatch('success', c.success),
                _Swatch('warning', c.warning),
                _Swatch('error', c.error),
              ],
            ),
          ),
          e(const VSectionHeader('Typography')),
          e(
            VCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Display 34', style: context.type.display),
                  Text('Heading 1 · 28', style: context.type.h1),
                  Text('Heading 2 · 22', style: context.type.h2),
                  Text('Title · 18', style: context.type.title),
                  Text('Body · 16 Inter regular', style: context.type.body),
                  Text('Caption · 13', style: context.type.caption),
                  SizedBox(height: s.xs),
                  Text(
                    '1,650 kcal',
                    style: context.type.metric.copyWith(fontSize: 40),
                  ),
                ],
              ),
            ),
          ),
          e(const VSectionHeader('Buttons')),
          e(
            VButton(
              label: 'Start Workout',
              icon: LucideIcons.play,
              onPressed: () {},
            ),
          ),
          SizedBox(height: s.sm),
          e(VButton.secondary(label: 'Swap exercise', onPressed: () {})),
          SizedBox(height: s.sm),
          e(
            Row(
              children: [
                Expanded(
                  child: VButton(
                    label: 'Saving',
                    loading: true,
                    onPressed: () {},
                  ),
                ),
                SizedBox(width: s.sm),
                const Expanded(
                  child: VButton(label: 'Disabled', onPressed: null),
                ),
              ],
            ),
          ),
          SizedBox(height: s.sm),
          e(
            Row(
              children: [
                VButton.ghost(label: 'Skip', onPressed: () {}),
                const Spacer(),
                VButton(
                  label: 'Delete',
                  variant: VButtonVariant.destructive,
                  expand: false,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          e(const VSectionHeader('Chips & segmented')),
          e(
            Wrap(
              spacing: s.xs,
              children: [
                for (final label in ['Gym', 'Dumbbells', 'Bands', 'Bodyweight'])
                  VChip(
                    label: label,
                    selected: _chips.contains(label),
                    onSelected: (on) => setState(
                      () => on ? _chips.add(label) : _chips.remove(label),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: s.sm),
          e(
            VSegmented<String>(
              semanticLabel: 'Weight unit',
              selected: _unit,
              onChanged: (v) => setState(() => _unit = v),
              segments: const [
                VSegment(value: 'kg', label: 'kg'),
                VSegment(value: 'lb', label: 'lb'),
              ],
            ),
          ),
          SizedBox(height: s.sm),
          e(const VThemeSelector()),
          e(const VSectionHeader('Progress')),
          e(
            VCard(
              gradient: true,
              child: Row(
                children: [
                  VProgressRing(
                    value: 0.68,
                    size: 120,
                    stroke: 12,
                    semanticLabel: 'Sample daily progress',
                    child: Text(
                      '68%',
                      style: context.type.metric.copyWith(fontSize: 24),
                    ),
                  ),
                  SizedBox(width: s.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daily ring', style: context.type.title),
                        SizedBox(height: s.xxs),
                        Text(
                          'Animates from 0 on first view; static under '
                          'reduce motion.',
                          style: context.type.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          e(const VSectionHeader('States')),
          e(
            const VCard(
              child: VEmptyState(
                icon: LucideIcons.dumbbell,
                title: 'No workouts yet',
                message: 'Log your first session to see your history here.',
              ),
            ),
          ),
          SizedBox(height: s.sm),
          e(
            VCard(
              child: VErrorState(
                message: 'Check your connection and try again.',
                onRetry: () {},
              ),
            ),
          ),
          SizedBox(height: s.sm),
          e(
            VCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const VSkeleton(width: 160, height: 20),
                  SizedBox(height: s.sm),
                  const VSkeleton(),
                  SizedBox(height: s.xs),
                  const VSkeleton(width: 220),
                  SizedBox(height: s.md),
                  const VSkeleton(height: 56, radius: AppRadius.button),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: 96,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.chip),
              border: Border.all(color: c.border),
            ),
          ),
          SizedBox(height: context.spacing.xxs),
          Text(name, style: context.type.caption),
        ],
      ),
    );
  }
}
