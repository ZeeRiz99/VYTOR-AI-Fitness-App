import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/router/routes.dart';
import 'package:vytor_ai/core/theme/app_spacing.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_chip.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_states.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';
import 'package:vytor_ai/features/assistant/application/coach_controller.dart';
import 'package:vytor_ai/features/profile/data/profile_repository.dart';
import 'package:vytor_ai/features/profile/presentation/screens/consents_screen.dart';

/// APP-6: the AI coach. Needs an account (online) and the "AI uses my
/// profile" consent. Every answer is checked by the server and labelled.
class AssistantScreen extends ConsumerWidget {
  const AssistantScreen({super.key});

  static const starters = [
    'Why is my calorie target what it is?',
    'My knee feels sore on squats. What can I swap?',
    'Give me a quick high-protein breakfast idea',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(
      accountControllerProvider.select((s) => s.signedIn),
    );
    final consented =
        ref.watch(activeConsentsProvider).value?.contains('ai_profile_use') ??
        false;
    return Scaffold(
      appBar: AppBar(title: const Text('AI coach')),
      body: !signedIn
          ? const _Gate(
              icon: LucideIcons.cloud,
              title: 'Sign in to use the coach',
              message:
                  'The coach runs online. Your plan, tracking and meals keep '
                  'working offline without an account.',
              action: 'Sign in or create account',
              route: Routes.account,
            )
          : !consented
          ? const _ConsentGate()
          : const _Chat(),
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String message;
  final String action;
  final String route;

  @override
  Widget build(BuildContext context) => VScreen(
    children: [
      VCard(
        child: VEmptyState(
          icon: icon,
          title: title,
          message: message,
          actionLabel: action,
          onAction: () => unawaited(context.push<void>(route)),
        ),
      ),
    ],
  );
}

class _ConsentGate extends ConsumerWidget {
  const _ConsentGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.spacing;
    final c = context.colors;
    return VScreen(
      children: [
        VCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.shieldCheck, color: c.primary, size: 32),
              SizedBox(height: s.sm),
              Text(
                'Allow the coach to use your profile?',
                style: context.type.title,
              ),
              SizedBox(height: s.xs),
              Text(
                'The coach sees your goal, estimated targets, diet, allergies, '
                'equipment and limitations so its answers fit you. It never '
                'sees your name, email or safety-check answers. You can turn '
                'this off anytime in Consents.',
                style: context.type.body.copyWith(color: c.muted),
              ),
              SizedBox(height: s.lg),
              VButton(
                label: 'Allow and continue',
                icon: LucideIcons.check,
                onPressed: () => unawaited(_allow(ref)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _allow(WidgetRef ref) async {
    await ref
        .read(profileRepositoryProvider)
        .setConsent('ai_profile_use', granted: true);
    // The server checks consent from synced data.
    await ref.read(accountControllerProvider.notifier).syncNow();
  }
}

class _Chat extends ConsumerStatefulWidget {
  const _Chat();

  @override
  ConsumerState<_Chat> createState() => _ChatState();
}

class _ChatState extends ConsumerState<_Chat> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _input.clear();
    await ref.read(coachControllerProvider.notifier).send(text);
    if (mounted && _scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(coachControllerProvider);
    final s = context.spacing;
    final c = context.colors;
    final gutter = s.gutter(MediaQuery.sizeOf(context).width);
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(gutter, s.md, gutter, s.md),
              children: [
                const _Notice(),
                SizedBox(height: s.md),
                if (state.messages.isEmpty) ...[
                  Text('Try asking', style: context.type.title),
                  SizedBox(height: s.sm),
                  for (final q in AssistantScreen.starters)
                    Padding(
                      padding: EdgeInsets.only(bottom: s.xs),
                      child: _StarterTile(
                        text: q,
                        onTap: state.sending ? null : () => unawaited(_send(q)),
                      ),
                    ),
                ],
                for (final m in state.messages) _Bubble(message: m),
                if (state.sending) const _Typing(),
                if (state.error != null)
                  Padding(
                    padding: EdgeInsets.only(top: s.sm),
                    child: _ErrorBanner(message: state.error!),
                  ),
                if (state.suggestions.isNotEmpty && !state.sending)
                  Wrap(
                    spacing: s.xs,
                    children: [
                      for (final q in state.suggestions)
                        VChip(
                          label: q,
                          selected: false,
                          icon: LucideIcons.messageCircle,
                          onSelected: (_) => unawaited(_send(q)),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(gutter, s.sm, gutter / 2, s.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (t) => unawaited(_send(t)),
                      decoration: const InputDecoration(
                        hintText: 'Ask about training or food',
                        counterText: '',
                      ),
                    ),
                  ),
                  SizedBox(width: s.xs),
                  IconButton.filled(
                    tooltip: 'Send',
                    onPressed: state.sending
                        ? null
                        : () => unawaited(_send(_input.text)),
                    icon: const Icon(LucideIcons.send),
                    style: IconButton.styleFrom(
                      backgroundColor: c.primary,
                      foregroundColor: c.onPrimary,
                      minimumSize: const Size.square(AppSizes.minTap),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(LucideIcons.info, size: 16, color: c.muted),
        SizedBox(width: context.spacing.xs),
        Expanded(
          child: Text(
            'General fitness information, not medical advice. Numbers are '
            'estimates.',
            style: context.type.caption.copyWith(color: c.muted),
          ),
        ),
      ],
    );
  }
}

class _StarterTile extends StatelessWidget {
  const _StarterTile({required this.text, required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(context.spacing.md),
          child: Row(
            children: [
              Icon(LucideIcons.sparkles, size: 18, color: c.primary),
              SizedBox(width: context.spacing.sm),
              Expanded(child: Text(text, style: context.type.body)),
              Icon(LucideIcons.chevronRight, size: 18, color: c.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final CoachMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.spacing;
    final mine = message.fromUser;
    final maxW = MediaQuery.sizeOf(context).width * 0.82;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: Container(
          margin: EdgeInsets.only(bottom: s.sm),
          padding: EdgeInsets.all(s.md),
          decoration: BoxDecoration(
            color: mine ? c.primary : c.surface,
            border: mine ? null : Border.all(color: c.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.card),
              topRight: const Radius.circular(AppRadius.card),
              bottomLeft: Radius.circular(mine ? AppRadius.card : 4),
              bottomRight: Radius.circular(mine ? 4 : AppRadius.card),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!mine) ...[
                _Badge(
                  label: message.fallback
                      ? 'Built-in answer'
                      : message.demo
                      ? 'Demo AI · estimates'
                      : 'AI-generated · estimates',
                ),
                SizedBox(height: s.xs),
              ],
              SelectableText(
                message.text,
                style: context.type.body.copyWith(
                  color: mine ? c.onPrimary : c.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.spacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: c.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.sparkles, size: 12, color: c.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: context.type.caption.copyWith(
              color: c.primary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Semantics(
      label: 'Coach is answering',
      child: Padding(
        padding: EdgeInsets.only(bottom: context.spacing.sm),
        child: const SizedBox(
          width: 140,
          child: VSkeleton(height: 44, radius: AppRadius.card),
        ),
      ),
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.all(context.spacing.md),
      decoration: BoxDecoration(
        color: c.error.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.wifiOff, size: 18, color: c.error),
          SizedBox(width: context.spacing.sm),
          Expanded(child: Text(message, style: context.type.body)),
        ],
      ),
    );
  }
}
