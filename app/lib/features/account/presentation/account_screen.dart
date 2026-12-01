import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/theme/build_theme.dart';
import 'package:vytor_ai/core/widgets/v_button.dart';
import 'package:vytor_ai/core/widgets/v_card.dart';
import 'package:vytor_ai/core/widgets/v_screen.dart';
import 'package:vytor_ai/core/widgets/v_segmented.dart';
import 'package:vytor_ai/features/account/application/account_controller.dart';

/// Account and sync (optional). The app keeps working fully offline.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _create = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountControllerProvider);
    final ctrl = ref.read(accountControllerProvider.notifier);
    final isDev = ref.watch(envProvider).isDev;
    final s = context.spacing;
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Account and sync')),
      body: VScreen(
        children: [
          Text(
            'Optional. VYTOR AI works fully offline. An account backs up '
            'your data and keeps it in sync across your phones.',
            style: context.type.body.copyWith(color: c.muted),
          ),
          SizedBox(height: s.lg),
          if (state.signedIn && state.switchingFrom != null) ...[
            VCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(LucideIcons.users, color: c.primary, size: 28),
                  SizedBox(height: s.sm),
                  Text(
                    'This phone has data from another account',
                    style: context.type.title,
                  ),
                  SizedBox(height: s.xs),
                  Text(
                    'The data here was synced with ${state.switchingFrom}. '
                    'Choose what happens before syncing with ${state.email}.',
                    style: context.type.body.copyWith(color: c.muted),
                  ),
                  SizedBox(height: s.md),
                  VButton(
                    label: 'Use the new account’s data',
                    icon: LucideIcons.cloudDownload,
                    loading: state.busy,
                    onPressed: state.busy
                        ? null
                        : () => unawaited(ctrl.resolveSwitch(keepLocal: false)),
                  ),
                  SizedBox(height: s.xs),
                  Text(
                    "Replaces this phone's profile, plans and logs with the "
                    "new account's. The other account's data stays safe on "
                    'the server.',
                    style: context.type.caption,
                  ),
                  SizedBox(height: s.md),
                  VButton.secondary(
                    label: 'Keep this phone’s data',
                    icon: LucideIcons.cloudUpload,
                    onPressed: state.busy
                        ? null
                        : () => unawaited(ctrl.resolveSwitch(keepLocal: true)),
                  ),
                  SizedBox(height: s.xs),
                  Text(
                    "Copies this phone's data into ${state.email}.",
                    style: context.type.caption,
                  ),
                ],
              ),
            ),
            SizedBox(height: s.md),
          ],
          if (state.signedIn) ...[
            VCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.cloudCheck, color: c.primary),
                      SizedBox(width: s.sm),
                      Expanded(
                        child: Text(
                          state.email!,
                          style: context.type.bodyStrong,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: s.xs),
                  Text(
                    state.lastSync == null
                        ? 'Not synced yet'
                        : 'Last synced ${_when(state.lastSync!)}',
                    style: context.type.caption,
                  ),
                  SizedBox(height: s.md),
                  VButton(
                    label: 'Sync now',
                    icon: LucideIcons.refreshCw,
                    loading: state.busy,
                    onPressed: state.busy
                        ? null
                        : () => unawaited(ctrl.syncNow()),
                  ),
                  SizedBox(height: s.xs),
                  VButton.secondary(
                    label: 'Sign out on this phone',
                    onPressed: state.busy
                        ? null
                        : () => unawaited(ctrl.signOut()),
                  ),
                ],
              ),
            ),
            SizedBox(height: s.md),
            VButton.ghost(
              label: 'Delete online account',
              icon: LucideIcons.trash2,
              onPressed: state.busy
                  ? null
                  : () => unawaited(_confirmDelete(context)),
            ),
          ] else ...[
            VSegmented<bool>(
              semanticLabel: 'Create account or sign in',
              segments: const [
                VSegment(value: true, label: 'Create account'),
                VSegment(value: false, label: 'Sign in'),
              ],
              selected: _create,
              onChanged: (v) => setState(() => _create = v),
            ),
            SizedBox(height: s.md),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            SizedBox(height: s.sm),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: [
                if (_create)
                  AutofillHints.newPassword
                else
                  AutofillHints.password,
              ],
              decoration: InputDecoration(
                labelText: 'Password',
                helperText: _create ? 'At least 10 characters' : null,
              ),
            ),
            SizedBox(height: s.lg),
            VButton(
              label: _create ? 'Create account and sync' : 'Sign in and sync',
              loading: state.busy,
              onPressed: state.busy
                  ? null
                  : () => unawaited(
                      ctrl.signIn(_email.text, _password.text, create: _create),
                    ),
            ),
            SizedBox(height: s.sm),
            Text(
              'Your safety-screen answers are never uploaded. Passwords are '
              'stored only as a secure hash on the server.',
              style: context.type.caption,
            ),
          ],
          if (state.message != null) ...[
            SizedBox(height: s.md),
            Text(state.message!, style: context.type.body),
          ],
          if (state.error != null) ...[
            SizedBox(height: s.md),
            Semantics(
              liveRegion: true,
              child: Text(
                state.error!,
                style: context.type.body.copyWith(color: c.error),
              ),
            ),
          ],
          if (isDev) ...[
            SizedBox(height: s.xl),
            Text('Server (dev)', style: context.type.title),
            SizedBox(height: s.xs),
            TextFormField(
              initialValue: state.serverUrl ?? '',
              decoration: InputDecoration(
                labelText: 'API address',
                hintText: ref.watch(envProvider).apiBaseUrl,
                helperText: "For a phone: http://<laptop's Wi-Fi IP>:8000",
              ),
              keyboardType: TextInputType.url,
              onFieldSubmitted: (v) => unawaited(ctrl.setServerUrl(v)),
            ),
          ],
          SizedBox(height: s.xl),
        ],
      ),
    );
  }

  static String _when(DateTime t) =>
      DateFormat('d MMM, HH:mm').format(t.toLocal());

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your online account?'),
        content: const Text(
          'Your account and all synced data are erased from the server '
          'within 24 hours. Data on this phone stays.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: context.colors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete online account'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(accountControllerProvider.notifier).deleteOnlineAccount();
    }
  }
}
