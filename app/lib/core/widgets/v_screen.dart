import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';

/// Standard scrolling screen body: safe area, responsive gutter, max width
/// on tablets so lines stay readable.
class VScreen extends StatelessWidget {
  const VScreen({required this.children, super.key, this.maxWidth = 720});

  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = context.spacing.gutter(width);
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              gutter,
              context.spacing.md,
              gutter,
              context.spacing.xl,
            ),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Section title with optional trailing action.
class VSectionHeader extends StatelessWidget {
  const VSectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: context.spacing.lg,
        bottom: context.spacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.type.h2),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
