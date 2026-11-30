import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';

/// APP-6 placeholder: an honest screen, no fake chat. The real assistant
/// runs through the backend in Phase 9.
class AssistantScreen extends StatelessWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return Scaffold(
      appBar: AppBar(title: const Text('AI assistant')),
      body: VScreen(
        children: [
          const VCard(
            child: VEmptyState(
              icon: LucideIcons.sparkles,
              title: 'Arrives with online mode',
              message:
                  'The assistant will answer training and nutrition '
                  'questions using your plan. It needs an internet '
                  'connection and is coming in a later version.',
            ),
          ),
          SizedBox(height: s.lg),
          Text('What it will help with', style: context.type.title),
          SizedBox(height: s.sm),
          for (final line in const [
            'Swap an exercise that bothers a joint',
            'Find a meal that fits your remaining calories',
            'Explain why your targets are what they are',
          ])
            Padding(
              padding: EdgeInsets.only(bottom: s.xs),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.check,
                    size: 18,
                    color: context.colors.primary,
                  ),
                  SizedBox(width: s.xs),
                  Expanded(child: Text(line, style: context.type.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
