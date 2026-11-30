import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/theme/motion.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';

/// Shared frame for onboarding steps: back, progress, optional skip, a
/// scrolling body and a sticky primary button.
class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({
    required this.step,
    required this.title,
    required this.children,
    required this.onContinue,
    super.key,
    this.subtitle,
    this.onSkip,
    this.continueLabel = 'Continue',
  });

  final int step;
  final String title;
  final String? subtitle;
  final List<Widget> children;

  /// Null disables the button (step not valid yet).
  final VoidCallback? onContinue;
  final VoidCallback? onSkip;
  final String continueLabel;

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(step == 1 ? Routes.welcome : Routes.onboardingStep(step - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final c = context.colors;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = s.gutter(width);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(gutter - 8, s.xs, gutter, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => _back(context),
                        icon: const Icon(LucideIcons.arrowLeft),
                        tooltip: 'Back',
                      ),
                      SizedBox(width: s.xs),
                      Expanded(child: _Progress(step: step)),
                      SizedBox(width: s.sm),
                      if (onSkip != null)
                        TextButton(
                          onPressed: onSkip,
                          style: TextButton.styleFrom(
                            foregroundColor: c.text,
                            minimumSize: const Size(
                              AppSizes.minTap,
                              AppSizes.minTap,
                            ),
                          ),
                          child: Text('Skip', style: context.type.bodyStrong),
                        )
                      else
                        Text(
                          '$step/${Routes.onboardingSteps}',
                          style: context.type.caption,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(gutter, s.lg, gutter, s.lg),
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: context.type.h1),
                      ),
                      if (subtitle != null) ...[
                        SizedBox(height: s.xs),
                        Text(
                          subtitle!,
                          style: context.type.body.copyWith(color: c.muted),
                        ),
                      ],
                      SizedBox(height: s.lg),
                      ...children,
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.bg,
                    border: Border(top: BorderSide(color: c.border)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(gutter, s.sm, gutter, s.md),
                    child: VButton(label: continueLabel, onPressed: onContinue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const total = Routes.onboardingSteps;
    return Semantics(
      label: 'Step $step of $total',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: SizedBox(
          height: 8,
          child: ColoredBox(
            color: c.track,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: (step - 1) / total, end: step / total),
              duration: context.reduceMotion ? Duration.zero : Motion.entrance,
              curve: Motion.enter,
              builder: (context, v, _) => Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: v,
                  heightFactor: 1,
                  child: ColoredBox(color: c.primary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small section label inside a step.
class StepSection extends StatelessWidget {
  const StepSection(this.title, {super.key, this.caption, this.top = true});

  final String title;
  final String? caption;
  final bool top;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return Padding(
      padding: EdgeInsets.only(top: top ? s.lg : 0, bottom: s.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.type.title),
          if (caption != null) ...[
            SizedBox(height: s.xxs),
            Text(caption!, style: context.type.caption),
          ],
        ],
      ),
    );
  }
}
