import 'dart:async';
import 'dart:developer' as developer;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vytor_ai/core/network/dio_client.dart';
import 'package:vytor_ai/core/storage/database_provider.dart';
import 'package:vytor_ai/features/account/data/account_store.dart';
import 'package:vytor_ai/features/account/data/api_client.dart';
import 'package:vytor_ai/features/account/data/sync_service.dart';

part 'account_controller.g.dart';

class AccountState {
  const AccountState({
    this.email,
    this.lastSync,
    this.busy = false,
    this.message,
    this.error,
    this.serverUrl,
    this.switchingFrom,
  });

  /// Set when the signed-in account differs from the one this phone's data
  /// belongs to; sync waits until the user chooses keep or replace.
  final String? switchingFrom;

  /// Signed-in email, or null when signed out (the app works offline).
  final String? email;
  final DateTime? lastSync;
  final bool busy;
  final String? message;
  final String? error;

  /// Dev override of the API address.
  final String? serverUrl;

  bool get signedIn => email != null;

  AccountState copyWith({
    String? email,
    DateTime? lastSync,
    bool? busy,
    String? message,
    String? error,
    String? serverUrl,
    String? switchingFrom,
    bool clearEmail = false,
    bool clearMessages = false,
    bool clearSwitch = false,
  }) => AccountState(
    email: clearEmail ? null : (email ?? this.email),
    lastSync: clearEmail ? null : (lastSync ?? this.lastSync),
    busy: busy ?? this.busy,
    message: clearMessages ? null : (message ?? this.message),
    error: clearMessages ? null : (error ?? this.error),
    serverUrl: serverUrl ?? this.serverUrl,
    switchingFrom: clearSwitch || clearEmail
        ? null
        : (switchingFrom ?? this.switchingFrom),
  );
}

/// Whether a signed-in app syncs once at start-up (off in screenshots).
@Riverpod(keepAlive: true)
bool syncOnStart(Ref ref) => true;

/// Optional account + sync. Signing in never blocks the offline app.
@Riverpod(keepAlive: true)
class AccountController extends _$AccountController {
  AccountStore get _store => ref.read(accountStoreProvider);

  @override
  AccountState build() {
    unawaited(_load());
    return const AccountState();
  }

  Future<void> _load() async {
    try {
      final session = await _store.session();
      final owner = await _store.dataOwner();
      state = state.copyWith(
        email: session?.email,
        lastSync: await _store.lastSync(),
        serverUrl: await _store.serverUrl(),
        switchingFrom:
            session != null && owner != null && owner != session.email
            ? owner
            : null,
      );
      // Signed in: sync once at start-up, quietly in the background.
      if (session != null && ref.read(syncOnStartProvider)) {
        unawaited(syncNow());
      }
    } on Object catch (e) {
      // No keystore (tests, unsupported platform): stay signed out.
      developer.log('account store unavailable', name: 'sync', error: e);
    }
  }

  /// An API client for other features (the coach).
  Future<ApiClient> apiClient() => _client();

  Future<ApiClient> _client() async {
    final override = await _store.serverUrl();
    final base = (override?.isNotEmpty ?? false)
        ? override!
        : ref.read(envProvider).apiBaseUrl;
    return ApiClient(baseUrl: base, store: _store);
  }

  Future<bool> signIn(
    String email,
    String password, {
    required bool create,
  }) async {
    state = state.copyWith(busy: true, clearMessages: true);
    try {
      final client = await _client();
      final s = await client.authenticate(email, password, create: create);
      final owner = await _store.dataOwner();
      if (owner != null && owner != s.email) {
        // Data on this phone belongs to another account: ask first.
        state = state.copyWith(
          email: s.email,
          busy: false,
          switchingFrom: owner,
        );
        return true;
      }
      state = state.copyWith(email: s.email, busy: false);
      // First sign-in on this device uploads everything saved so far.
      await syncNow();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return false;
    }
  }

  /// The user's answer when switching accounts: keep this phone's data
  /// (and add it to the new account) or replace it with the new account's.
  Future<void> resolveSwitch({required bool keepLocal}) async {
    if (state.switchingFrom == null) return;
    state = state.copyWith(busy: true, clearMessages: true);
    try {
      await SyncService(
        ref.read(appDatabaseProvider),
        await _client(),
        _store,
      ).prepareForNewAccount(keepLocal: keepLocal);
      state = state.copyWith(busy: false, clearSwitch: true);
      await syncNow();
    } on Object catch (e, s) {
      developer.log(
        'account switch failed',
        name: 'sync',
        error: e,
        stackTrace: s,
      );
      state = state.copyWith(
        busy: false,
        error: 'Something went wrong. Try again.',
      );
    }
  }

  Future<void> syncNow() async {
    if (!state.signedIn || state.switchingFrom != null) return;
    state = state.copyWith(busy: true, clearMessages: true);
    try {
      final client = await _client();
      final report = await SyncService(
        ref.read(appDatabaseProvider),
        client,
        _store,
      ).run();
      final session = await _store.session();
      if (session == null) {
        state = state.copyWith(
          busy: false,
          clearEmail: true,
          error: 'Sign in again to keep syncing.',
        );
        return;
      }
      await _store.setDataOwner(session.email);
      state = state.copyWith(
        busy: false,
        lastSync: report.at,
        message: report.rejected == 0
            ? 'Synced: ${report.pushed} sent, ${report.pulled} received.'
            : 'Synced, but ${report.rejected} items were refused by the '
                  'server and stay on this phone.',
      );
    } on ApiException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
    } on Object catch (e, s) {
      developer.log('sync failed', name: 'sync', error: e, stackTrace: s);
      state = state.copyWith(
        busy: false,
        error: 'Sync failed. Try again later.',
      );
    }
  }

  /// Signs out on this device; local data stays.
  Future<void> signOut() async {
    state = state.copyWith(busy: true, clearMessages: true);
    await (await _client()).logout();
    await _store.clear();
    state = state.copyWith(busy: false, clearEmail: true);
  }

  /// Deletes the online account (hard delete within 24 h); local data stays.
  Future<bool> deleteOnlineAccount() async {
    state = state.copyWith(busy: true, clearMessages: true);
    try {
      await (await _client()).deleteAccount();
      await _store.clear();
      state = state.copyWith(
        busy: false,
        clearEmail: true,
        message: 'Online account deleted. Data on this phone is unchanged.',
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(busy: false, error: e.message);
      return false;
    }
  }

  Future<void> setServerUrl(String? url) async {
    final v = url?.trim();
    await _store.setServerUrl(v == null || v.isEmpty ? null : v);
    state = state.copyWith(serverUrl: v ?? '');
  }
}
