// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether a signed-in app syncs once at start-up (off in screenshots).

@ProviderFor(syncOnStart)
final syncOnStartProvider = SyncOnStartProvider._();

/// Whether a signed-in app syncs once at start-up (off in screenshots).

final class SyncOnStartProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether a signed-in app syncs once at start-up (off in screenshots).
  SyncOnStartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncOnStartProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncOnStartHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return syncOnStart(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$syncOnStartHash() => r'b763d617077f2915c6dafee18c420ce24d836dd5';

/// Optional account + sync. Signing in never blocks the offline app.

@ProviderFor(AccountController)
final accountControllerProvider = AccountControllerProvider._();

/// Optional account + sync. Signing in never blocks the offline app.
final class AccountControllerProvider
    extends $NotifierProvider<AccountController, AccountState> {
  /// Optional account + sync. Signing in never blocks the offline app.
  AccountControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountControllerHash();

  @$internal
  @override
  AccountController create() => AccountController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountState>(value),
    );
  }
}

String _$accountControllerHash() => r'd2706a5b94b745fca99335948c3b344c8c360ed2';

/// Optional account + sync. Signing in never blocks the offline app.

abstract class _$AccountController extends $Notifier<AccountState> {
  AccountState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AccountState, AccountState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AccountState, AccountState>,
              AccountState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
