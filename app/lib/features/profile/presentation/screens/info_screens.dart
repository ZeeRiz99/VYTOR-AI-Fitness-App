import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';

/// A simple titled page of text cards.
class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: VScreen(children: children),
  );
}

class _Para extends StatelessWidget {
  const _Para(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: context.spacing.md),
    child: Text(text, style: context.type.body),
  );
}

/// SET-7: health disclaimer (same text the user accepted at onboarding).
class DisclaimerScreen extends StatelessWidget {
  const DisclaimerScreen({super.key});

  @override
  Widget build(BuildContext context) => const _InfoPage(
    title: 'Health disclaimer',
    children: [
      _Para(
        'VYTOR AI gives general fitness and nutrition guidance. It is not '
        'medical advice and does not diagnose or treat any condition.',
      ),
      _Para(
        'All calories, protein and water targets are estimates based on '
        'standard equations. Your real needs can differ.',
      ),
      _Para(
        'Stop exercising if you feel pain, dizziness or shortness of breath, '
        'and seek medical advice.',
      ),
      _Para(
        'If you are pregnant, have a medical condition or a history of '
        'eating disorders, check your plan with a doctor or registered '
        'dietitian. VYTOR AI keeps such plans at maintenance calories.',
      ),
    ],
  );
}

/// SET-7: about the app.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => const _InfoPage(
    title: 'About VYTOR AI',
    children: [
      _Para(
        'VYTOR AI builds workouts and meal targets around your body, goals '
        'and schedule, with two experiences (Men and Women) in light and '
        'dark.',
      ),
      _Para(
        'Works offline first: your data lives on this device. Online sync '
        'and the AI assistant are optional and arrive in later versions.',
      ),
      _Para('Version 0.5.0 (development build).'),
    ],
  );
}

/// SET-7: image credits (mirrors docs/CREDITS.md).
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  static const photos = [
    ('Man Workout', 'Bruce Mars', 'Home photo, Men'),
    ('Girl Woman (gym portrait)', 'Scott Webb', 'Home photo, Women'),
    ('Man Fitness', 'Direct Media', 'Welcome and experience card, Men'),
    ('Female Fitness', 'Matt Moloney', 'Welcome and experience card, Women'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return _InfoPage(
      title: 'Image credits',
      children: [
        const _Para(
          'Photos from StockSnap.io, dedicated to the public domain under '
          'CC0 1.0. Credit is not required, but we credit the photographers '
          'anyway.',
        ),
        for (final (title, author, use) in photos) ...[
          VCard(
            child: Row(
              children: [
                Icon(LucideIcons.image, color: context.colors.primary),
                SizedBox(width: s.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.type.bodyStrong),
                      Text('$author · CC0 1.0', style: context.type.caption),
                      Text(use, style: context.type.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: s.sm),
        ],
        const _Para(
          'Icons: Lucide (ISC licence). Fonts: Sora and Inter (SIL OFL 1.1).',
        ),
      ],
    );
  }
}
