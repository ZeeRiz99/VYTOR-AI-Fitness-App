import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';

/// Honest holding screen for a tab whose feature lands in a later phase.
/// It has no buttons, so nothing pretends to work.
class UpcomingTabScreen extends StatelessWidget {
  const UpcomingTabScreen({
    required this.title,
    required this.icon,
    required this.message,
    super.key,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return VScreen(
      children: [
        Semantics(
          header: true,
          child: Text(title, style: context.type.h1),
        ).entrance(context, 0),
        SizedBox(height: context.spacing.lg),
        VCard(
          child: VEmptyState(
            icon: icon,
            title: 'Coming in the next builds',
            message: message,
          ),
        ).entrance(context, 1),
      ],
    );
  }
}
